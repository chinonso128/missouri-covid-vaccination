# 08_compare.R: Combine model results into one table and chart

library(tidyverse)

# 1. Read the four results files
files <- c("/data/results/lm_results.csv",
           "/data/results/tree_results.csv",
           "/data/results/rf_results.csv",
           "/data/results/enet_results.csv")
all_results <- bind_rows(lapply(files, read.csv))

# 2. Sort by RMSE (lowest error first) and print
all_results <- all_results %>% arrange(RMSE)
print(all_results)

# 3. Save the combined table
write.csv(all_results, "/data/results/all_results.csv", row.names = FALSE)

# 4. Bar chart of cross-validated R-squared by model
p <- ggplot(all_results, aes(x = model, y = Rsquared, fill = predictors)) +
  geom_col(position = "dodge") +
  labs(title = "Cross-validated R-squared by model (10-fold CV, 115 Missouri counties)",
       x = "Model", y = "R-squared", fill = "Predictors") +
  theme_minimal()

ggsave("/data/results/model_comparison.png", p, width = 8, height = 5)
cat("Saved all_results.csv and model_comparison.png\n")