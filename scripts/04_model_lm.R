# 04_model_lm.R: Linear regression with 10-fold cross-validation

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
               data = df, method = "lm", trControl = ctrl)
time_A <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# 5. Model B: education + controls
set.seed(123)
t0 <- Sys.time()
fit_B <- train(pct_fully_vaccinated ~ pct_bachelors + pct_less_than_high_school +
                 median_income + pct_age65 + pct_rural + pct_poverty + pct_uninsured,
               data = df, method = "lm", trControl = ctrl)
time_B <- as.numeric(difftime(Sys.time(), t0, units = "secs"))

# 6. Results table
results <- data.frame(
  model      = "lm",
  predictors = c("education", "education + controls"),
  RMSE       = c(fit_A$results$RMSE, fit_B$results$RMSE),
  Rsquared   = c(fit_A$results$Rsquared, fit_B$results$Rsquared),
  seconds    = c(time_A, time_B)
)

# 7. Print results and model details (these appear in the Job logs)
print(results)
print(summary(fit_B$finalModel))

# 8. Save results to the PVC
dir.create("/data/results", showWarnings = FALSE)
write.csv(results, "/data/results/lm_results.csv", row.names = FALSE)
cat("Saved /data/results/lm_results.csv\n")