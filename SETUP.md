# Setup: Building the Project Image

This guide explains how the Docker image used by the pipeline is built. To run the pipeline on Nautilus, see `CLOUDSETUP.md`.

## 1. Prerequisites

- An NRP Nautilus account with access to the namespace `gp-engine-mizzou-dsa-cloud`
- Access to the GP-Engine JupyterHub (`gp-engine.nrp-nautilus.io`), which provides a terminal with `git` and `kubectl`
- An NRP GitLab account (`gitlab.nrp-nautilus.io`) and a personal access token with the `write_repository` scope, used as the password when pushing over HTTPS
- Optional: Docker and R (4.4) on a local machine, only for local testing

## 2. Cloning the repository

The project is kept in two remotes with the same content:

- NRP GitLab (builds the image): `https://gitlab.nrp-nautilus.io/ChinonsoMbama/missouri-covid-vaccination`
- GitHub (public copy): `https://github.com/chinonso128/missouri-covid-vaccination`

```bash
git clone https://gitlab.nrp-nautilus.io/ChinonsoMbama/missouri-covid-vaccination.git project1
cd project1
```

To push to both remotes from one clone:

```bash
git remote rename origin nautilus
git remote add origin https://github.com/chinonso128/missouri-covid-vaccination.git
git push nautilus main
git push origin main
```

When GitLab asks for a password, enter the personal access token (never your account password, and never commit the token).

## 3. The Docker image

The `Dockerfile` builds an R environment with every package the scripts need:

```dockerfile
FROM rocker/tidyverse:4.4.1
WORKDIR /app
COPY requirements.txt .
RUN xargs install2.r --error --skipinstalled < requirements.txt
COPY . .
CMD ["bash"]
```

- **Base image:** `rocker/tidyverse:4.4.1` provides R 4.4.1 with the tidyverse already installed, so the build is faster and the R version is fixed.
- **Packages:** `requirements.txt` lists the R packages, one per line (Metrics, caret, corrplot, dplyr, maps, randomForest, stringr, tidyverse, tree, viridis, glmnet). `install2.r` installs each one; `--error` makes the build fail if a package cannot be installed, and `--skipinstalled` skips packages already in the base image.
- **Layer caching:** `requirements.txt` is copied and installed before the rest of the code, so a change to the scripts reuses the cached package layer. Adding a package (glmnet) took about 4 min 20 s to build; a script-only change took about 1 min 49 s.
- **Code:** `COPY . .` puts the repository into `/app`, so the scripts are at `/app/scripts/` inside the image.
- **`.dockerignore`** keeps `.git`, notebook checkpoints, `.Rhistory`, `results/` and `plots/` out of the image. Outputs are written to the PVC, not the image.

## 4. Building the image with GitLab CI

The image is built automatically by the GitLab CI pipeline in `.gitlab-ci.yml` every time a commit is pushed to the NRP GitLab repository. The pipeline uses **Kaniko**, which builds images inside a container without needing a Docker daemon.

```yaml
image: ghcr.io/kaniko-build/dist/osscontainertools-kaniko/executor:latest-debug

stages:
- build-and-push

build-and-push-job:
  stage: build-and-push
  variables:
    GODEBUG: "http2client=0"
  script:
  - echo "{\"auths\":{\"$CI_REGISTRY\":{\"username\":\"$CI_REGISTRY_USER\",\"password\":\"$CI_REGISTRY_PASSWORD\"}}}" > /kaniko/.docker/config.json
  - /kaniko/executor --cache=true --push-retry=10 --context $CI_PROJECT_DIR --dockerfile $CI_PROJECT_DIR/Dockerfile --destination $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA --destination $CI_REGISTRY_IMAGE:latest
```

- The first `script` line logs in to the GitLab container registry using the built-in CI variables.
- Kaniko builds the `Dockerfile` and pushes the image with two tags: the short commit SHA and `latest`.
- The image is stored at:

  `gitlab-registry.nrp-nautilus.io/chinonsombama/missouri-covid-vaccination`

- The Kubernetes Jobs use the SHA tag `1e89eaa3` instead of `latest`, so every run uses exactly the same image even if new commits are pushed later.

To check a build, open the GitLab project and go to **Build → Pipelines**. A finished build shows **Passed**, and the job log ends with the pushed image digest.

## 5. Testing the scripts (optional)

The scripts read from and write to `/data` (the PVC mount path), so the easiest way to test one is in the helper Pod on Nautilus (see `CLOUDSETUP.md`, section 3):

```bash
kubectl -n gp-engine-mizzou-dsa-cloud exec -it pod-cm98m-rtest -- Rscript /app/scripts/01_clean.R
```

To test locally with Docker instead, mount the repository folder as `/data`:

```bash
docker run --rm -v "$PWD":/data \
  gitlab-registry.nrp-nautilus.io/chinonsombama/missouri-covid-vaccination:1e89eaa3 \
  Rscript /app/scripts/01_clean.R
```

The scripts must be run in order (`01_clean.R` first), because each step reads the files written by the step before it.