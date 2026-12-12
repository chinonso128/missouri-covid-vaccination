# 03_features.R: Correlation and recursive feature elimination (RFE)

library(tidyverse)
library(caret)

df <- read.csv("/data/clean_mo.csv")
dir.create("/data/results", showWarnings = FALSE)

# 1. Data for feature selection (cell 42, now with the control variables)
data_model <- df %>%
  select(pct_fully_vaccinated, pct_bachelors, pct_less_than_high_school,
         median_income, pct_age65, pct_rural, pct_poverty, pct_uninsured,
         pct_disability, obesity_rate, smoking_prevalence) %>%
  na.omit()

# 2. Correlation of each variable with vaccination
correlations <- cor(data_model)
cor_vax <- round(correlations[, "pct_fully_vaccinated"], 2)
print(sort(cor_vax, decreasing = TRUE))
write.csv(data.frame(variable = names(cor_vax), correlation = cor_vax),
          "/data/results/correlations.csv", row.names = FALSE)

# 3. Recursive feature elimination (cell 45)
X <- data_model %>% select(-pct_fully_vaccinated)
y <- data_model$pct_fully_vaccinated
control <- rfeControl(functions = lmFuncs, method = "cv", number = 10)

set.seed(123)
rfe_results <- rfe(X, y, sizes = 1:ncol(X), rfeControl = control)
print(rfe_results)
cat("Selected variables:\n")
print(predictors(rfe_results))

write.csv(rfe_results$results, "/data/results/rfe_results.csv", row.names = FALSE)

# 4. Save the RFE plot (cell 47)
png("/data/plots/rfe_plot.png", width = 700, height = 500)
print(plot(rfe_results, type = c("g", "o")))
dev.off()

cat("Saved correlations.csv, rfe_results.csv and rfe_plot.png\n")