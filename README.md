# Does Education Predict COVID-19 Vaccination? A Reproducible Cloud Pipeline for Missouri Counties on Nautilus

**Author:** Chinonso Mbama
**Course:** DATA_SCI 8420 Cloud Computing, University of Missouri, Fall 2026

## Overview

This project examines whether education levels predict COVID-19 vaccination rates across Missouri's 115 counties (including St. Louis City), and whether education still matters after controlling for income, age, rurality, poverty, and health insurance. It extends an earlier R notebook analysis (DSA 7010, Fall 2023) by rebuilding it as a reproducible cloud pipeline on the NRP Nautilus cluster:

- **Docker** image with a fixed R environment
- **GitLab CI + Kaniko** to build and push the image automatically
- **PersistentVolumeClaim (PVC)** for shared input and output data
- **Kubernetes Jobs** for every preprocessing and modeling step, with independent steps run in parallel

## Repository structure

| Path | Contents |
|---|---|
| `MO_County_Data.csv` | Input data: 115 Missouri counties × 267 variables |
| `scripts/` | R pipeline scripts `01_clean.R` to `08_compare.R` |
| `k8s/` | Kubernetes manifests: 8 Job files, `pvc.yaml`, `pod-test-pvc.yml` (helper Pod) |
| `results/` | Model results, correlations, and RFE output (CSV) |
| `plots/` | Histograms, scatterplots, Missouri map, RFE plot, model comparison chart |
| `evidence/` | Job logs, final Job status, and screenshots of the cluster runs |
| `Dockerfile`, `.dockerignore`, `requirements.txt` | Image definition and R package list |
| `.gitlab-ci.yml` | CI pipeline that builds and pushes the image |
| `SETUP.md` | How the image is built |
| `CLOUDSETUP.md` | How to run the pipeline on Nautilus |
| `Final_Project_Story (2).ipynb` | Original DSA 7010 notebook (for comparison only; not part of the pipeline) |

## Data

`MO_County_Data.csv` contains county-level data for Missouri, provided for DSA 7010 (Fall 2023). The pipeline uses these variables:

- **Outcome:** percent of residents fully vaccinated (`PctCOVFull`)
- **Education:** percent with a bachelor's degree (`P_EDUC_Bac`), percent with less than high school (`P_EDUC_LTH`)
- **Controls:** median household income, percent aged 65+, percent rural, percent below poverty, percent uninsured

## Pipeline

| Step | Script | What it does | Output (on the PVC at `/data`) |
|---|---|---|---|
| 1 | `01_clean.R` | Selects and renames variables, removes missing values, rescales percentages | `clean_mo.csv` |
| 2 | `02_eda.R` | Histograms, scatterplots, and a county map | `plots/` |
| 2 | `03_features.R` | Correlations and recursive feature elimination (RFE) | `results/correlations.csv`, `results/rfe_results.csv` |
| 3 | `04_model_lm.R` | Linear regression | `results/lm_results.csv` |
| 3 | `05_model_tree.R` | Regression tree (rpart) | `results/tree_results.csv` |
| 3 | `06_model_rf.R` | Random forest (500 trees) | `results/rf_results.csv` |
| 3 | `07_model_enet.R` | Elastic Net (glmnet, standardized predictors) | `results/enet_results.csv` |
| 4 | `08_compare.R` | Combines and ranks all models | `results/all_results.csv`, `plots/model_comparison.png` |

Steps with the same number run in parallel as separate Kubernetes Jobs. Each model is fitted twice: with education only (Model A) and with education plus controls (Model B). All models are evaluated with 10-fold cross-validation and `set.seed(123)`.

## How to run

1. Build the image: see [`SETUP.md`](SETUP.md).
2. Run the pipeline on Nautilus: see [`CLOUDSETUP.md`](CLOUDSETUP.md).

In short, from `k8s/`:

```bash
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-clean.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-eda.yaml -f job-features.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-lm.yaml -f job-tree.yaml -f job-rf.yaml -f job-enet.yaml
kubectl -n gp-engine-mizzou-dsa-cloud apply -f job-compare.yaml
```

Wait for each stage to show `Complete` before starting the next one.

## Results

10-fold cross-validation on 115 counties (RMSE in percentage points; lower is better):

| Model | Education only: RMSE | Education only: R² | Education + controls: RMSE | Education + controls: R² |
|---|---|---|---|---|
| Linear regression | 5.39 | 0.37 | 5.30 | 0.39 |
| Regression tree | 5.93 | 0.29 | 6.20 | 0.26 |
| Random forest | 6.10 | 0.27 | 5.71 | 0.33 |
| Elastic Net | 5.39 | 0.37 | **5.22** | **0.41** |

Full results: `results/all_results.csv`. Chart: `plots/model_comparison.png`.
Education alone explains about 37% of county differences in vaccination.
Adding the controls raises this only a little, to about 41%, and bachelor's % stays significant.
The best model was Elastic Net (RMSE 5.22, R² 0.41). Simple models beat the tree and random forest.
Older counties vaccinated more, and counties with more uninsured people vaccinated less.

Runtime on Nautilus (1 CPU, 2Gi per Job, Dec 14, 2026): clean 2m35s (including the image pull), eda and features 65s each in parallel, lm 13s, tree 15s, rf 58s, enet 108s, compare 41s. Logs are in `evidence/`.

## Report and AI disclosure

- Report: `ChinonsoMbamaDSA8420Report.docx` / `.pdf`
- AI use is disclosed in `AI_Disclosure.pdf`, as required by the course policy.