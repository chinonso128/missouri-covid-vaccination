# 05_model_tree.R: Decision tree (rpart) with 10-fold cross-validation

# 1. Libraries
library(tidyverse)
library(caret)

# 2. Read the cleaned data (made by 01_clean.R)
df <- read.csv("/data/clean_mo.csv")

# 3. 10-fold cross-validation settings
ctrl <- trainControl(method = "cv", number = 10)

# 4. Model A: education only
set.seed(123)
t0 <- Sys.time()
fit_A <- train(pct_fully_vaccinated ~ pct_bachelors + pct_less_than_high_school,
               data = df, method = "rpart", trControl = ctrl, tuneLength = 10)
time_A <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# 5. Model B: education + controls
set.seed(123)
t0 <- Sys.time()
fit_B <- train(pct_fully_vaccinated ~ pct_bachelors + pct_less_than_high_school +
                 median_income + pct_age65 + pct_rural + pct_poverty + pct_uninsured,
               data = df, method = "rpart", trControl = ctrl, tuneLength = 10)
time_B <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# 6. Results table (best tuning setting for each model)
perf_A <- getTrainPerf(fit_A)
perf_B <- getTrainPerf(fit_B)

results <- data.frame(
  model      = "tree",
  predictors = c("education", "education + controls"),
  RMSE       = c(perf_A$TrainRMSE, perf_B$TrainRMSE),
  Rsquared   = c(perf_A$TrainRsquared, perf_B$TrainRsquared),
  seconds    = c(time_A, time_B)
)

# 7. Print results and variable importance (these appear in the Job logs)
print(results)
print(fit_B$bestTune)
print(varImp(fit_B))

# 8. Save results to the PVC
dir.create("/data/results", showWarnings = FALSE)
write.csv(results, "/data/results/tree_results.csv", row.names = FALSE)
cat("Saved /data/results/tree_results.csv\n")