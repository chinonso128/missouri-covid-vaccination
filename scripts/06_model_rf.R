# 06_model_rf.R: Random forest with 10-fold cross-validation

library(tidyverse)
library(caret)

df <- read.csv("/data/clean_mo.csv")
ctrl <- trainControl(method = "cv", number = 10)

# Model A: education only
set.seed(123)
t0 <- Sys.time()
fit_A <- train(pct_fully_vaccinated ~ pct_bachelors + pct_less_than_high_school,
               data = df, method = "rf", trControl = ctrl, ntree = 500)
time_A <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# Model B: education + controls
set.seed(123)
t0 <- Sys.time()
fit_B <- train(pct_fully_vaccinated ~ pct_bachelors + pct_less_than_high_school +
                 median_income + pct_age65 + pct_rural + pct_poverty + pct_uninsured,
               data = df, method = "rf", trControl = ctrl, ntree = 500,
               importance = TRUE)
time_B <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# Results (best tuning setting)
perf_A <- getTrainPerf(fit_A)
perf_B <- getTrainPerf(fit_B)
results <- data.frame(
  model      = "rf",
  predictors = c("education", "education + controls"),
  RMSE       = c(perf_A$TrainRMSE, perf_B$TrainRMSE),
  Rsquared   = c(perf_A$TrainRsquared, perf_B$TrainRsquared),
  seconds    = c(time_A, time_B)
)
print(results)
print(fit_B$bestTune)
print(varImp(fit_B))

dir.create("/data/results", showWarnings = FALSE)
write.csv(results, "/data/results/rf_results.csv", row.names = FALSE)
cat("Saved /data/results/rf_results.csv\n")