# Cloud Setup (Nautilus)

The Missouri COVID-19 vaccination project's R pipeline runs as Kubernetes Jobs on the NRP Nautilus cluster. Every resource created for this project starts with `cm98m`.

## 1. Namespace and kubectl access

- **Namespace:** `gp-engine-mizzou-dsa-cloud`
- **Where to run commands:** the terminal in the GP-Engine JupyterHub (`gp-engine.nrp-nautilus.io`), which already has `kubectl` set up for the namespace.

All commands below are run from `~/project1` (the cloned repository) and use `-n gp-engine-mizzou-dsa-cloud`. To check that access works:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud get pods | grep cm98m
```

## 2. Persistent storage (PVC)

All Jobs share one PersistentVolumeClaim, `cm98m-pv` (50Gi, `rook-cephfs`, ReadWriteMany), mounted at `/data`. It holds the input CSV and every output (`clean_mo.csv`, `results/`, `plots/`), so results remain after a Job's Pod ends. The R scripts are not stored on the PVC; they are built into the Docker image at `/app/scripts/`.

Check that the PVC exists and is `Bound`:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud get pvc | grep cm98m
```

If the PVC does not exist yet (for example, in a new namespace), create it from `k8s/pvc.yaml`, which was adapted from the GP-Engine tutorials file `pvc_create.yml`:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud apply -f k8s/pvc.yaml
```

Do not re-apply it if `cm98m-pv` already exists, because it holds the project data.

## 3. Copying the data to the PVC

A helper Pod (`pod-cm98m-rtest`) mounts the PVC at `/data` so files can be copied in and scripts can be tested. It is defined in `k8s/pod-test-pvc.yml` and uses the project image with 1 CPU and 4Gi of memory.

```bash
# Start the helper Pod
kubectl -n gp-engine-mizzou-dsa-cloud create -f k8s/pod-test-pvc.yml
kubectl -n gp-engine-mizzou-dsa-cloud get pods | grep cm98m   # wait for Running

# Copy the input data onto the PVC
kubectl -n gp-engine-mizzou-dsa-cloud cp MO_County_Data.csv pod-cm98m-rtest:/data/MO_County_Data.csv

# Smoke test: run one script inside the Pod
kubectl -n gp-engine-mizzou-dsa-cloud exec -it pod-cm98m-rtest -- Rscript /app/scripts/01_clean.R
```

## 4. Running the pipeline Jobs

Each pipeline step has its own Job manifest in `k8s/`. Every Job uses the image `gitlab-registry.nrp-nautilus.io/chinonsombama/missouri-covid-vaccination:1e89eaa3` (built by GitLab CI; see `SETUP.md`), requests 1 CPU and 2Gi of memory, mounts `cm98m-pv` at `/data`, and runs one script with `Rscript /app/scripts/<script>.R`. Jobs use `backoffLimit: 0` and `restartPolicy: Never`, so a failed step stops instead of retrying.

Run the stages in order, and wait for every Job in a stage to show `Complete` before starting the next stage.

| Stage | Job(s) | Manifest(s) | Script(s) |
|---|---|---|---|
| 1. Clean | `job-cm98m-clean` | `job-clean.yaml` | `01_clean.R` |
| 2. EDA + features (parallel) | `job-cm98m-eda`, `job-cm98m-features` | `job-eda.yaml`, `job-features.yaml` | `02_eda.R`, `03_features.R` |
| 3. Models (parallel) | `job-cm98m-lm`, `-tree`, `-rf`, `-enet` | `job-lm.yaml`, `job-tree.yaml`, `job-rf.yaml`, `job-enet.yaml` | `04`–`07` |
| 4. Compare | `job-cm98m-compare` | `job-compare.yaml` | `08_compare.R` |

```bash
cd ~/project1/k8s
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-clean.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-eda.yaml -f job-features.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-lm.yaml -f job-tree.yaml -f job-rf.yaml -f job-enet.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-compare.yaml
```

Observed durations on Dec 14, 2026: clean 2m35s, eda 65s, features 65s, lm 13s, tree 15s, rf 58s, enet 108s, compare 41s.

## 5. Checking status and saving logs

```bash
# Status (COMPLETIONS should read 1/1)
kubectl -n gp-engine-mizzou-dsa-cloud get jobs | grep cm98m

# Save the log of each Job to evidence/
for j in clean eda features lm tree rf enet compare; do
  kubectl -n gp-engine-mizzou-dsa-cloud logs job/job-cm98m-$j > ~/project1/evidence/$j.log
done

# Save a snapshot of the final Job status
kubectl -n gp-engine-mizzou-dsa-cloud get jobs | grep cm98m > ~/project1/evidence/jobs_status.txt
```

## 6. Copying results back

Outputs are written to `/data/results` and `/data/plots` on the PVC, so copy them back through the helper Pod. If the Pod was deleted, recreate it first (see section 3).

```bash
kubectl -n gp-engine-mizzou-dsa-cloud cp pod-cm98m-rtest:/data/results ~/project1/results
kubectl -n gp-engine-mizzou-dsa-cloud cp pod-cm98m-rtest:/data/plots ~/project1/plots
ls ~/project1/results ~/project1/plots   # check that files did not land in a nested folder
```

## 7. Cleanup

Delete the finished Jobs and the helper Pod so they don't use shared cluster resources:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud delete job job-cm98m-clean job-cm98m-eda job-cm98m-features \
  job-cm98m-lm job-cm98m-tree job-cm98m-rf job-cm98m-enet job-cm98m-compare
kubectl -n gp-engine-mizzou-dsa-cloud delete pod pod-cm98m-rtest
```

The PVC is kept so the pipeline can be rerun. Delete it only after the project is graded:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud delete pvc cm98m-pv
```

## 8. Troubleshooting

- **A Pod is stuck in `Pending` or `ContainerCreating`:** run `kubectl -n gp-engine-mizzou-dsa-cloud describe pod <pod> | tail -20` and read the Events. The usual causes are a PVC that isn't `Bound`, resource requests that are too large, or an image that is still being pulled.
- **The first Job takes longer:** `job-cm98m-clean` took 2m35s because the node had to pull the image first. Later Jobs started faster.
- **The helper Pod goes to `Error` after several hours:** the idle helper Pod stopped after about 6 hours. Delete it and recreate it. The data on the PVC is not affected.
  `kubectl -n gp-engine-mizzou-dsa-cloud delete pod pod-cm98m-rtest`, then `kubectl -n gp-engine-mizzou-dsa-cloud create -f k8s/pod-test-pvc.yml`.
- **`kubectl logs` times out (`dial tcp ... i/o timeout`):** This happened when saving the enet log, even though the Job showed `Complete`. The cluster could not reach the node temporarily. Running the same `logs` command again a few minutes later worked. If it keeps failing, delete the Job, apply it again, and save the new log.
- **A Job fails (`0/1` or `Error`):** check its log with `kubectl -n gp-engine-mizzou-dsa-cloud logs job/job-cm98m-<step>`. Common causes are a wrong file path under `/data` or a missing R package. Fix the problem, delete the Job (a Job's spec can't be edited in place), then `apply` it again.
- **Testing a script before turning it into a Job:** run it in the helper Pod with `exec ... Rscript /app/scripts/<script>.R`, as in section 3.
- **Commands that return nothing or fail:** when running two commands on one line, put `;` or a line break between them; otherwise the second command gets attached to the first one's `grep` pattern.leanup

## 8. Troubleshooting