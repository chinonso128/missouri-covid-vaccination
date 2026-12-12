# ---- Cell 8 ----
#Load libraries
library(tidyverse)     

# ---- Cell 11 ----
# Load data 
df <- read.csv("/data/MO_County_Data.csv", header = TRUE, stringsAsFactors = FALSE)

# Select needed variables
df <- df %>%
  select(cnty_name,
         PctCOVFull,
         PctCOV1Dos,
         P_EDUC_Bac,
         P_EDUC_LTH,
         E_MEDINC,
         P_Disab,
         Obesity,
         SmokePrev2,
         pct_age_gt,
         rural_pct,
         P_BPovLev,
         PctUninsur)

# Inspect data
glimpse(df)
summary(df)

head(df)

# ---- Cell 13 ----
# Rename columns for readability
df <- df %>%
  rename(
    county = cnty_name,
    pct_fully_vaccinated = PctCOVFull,
    pct_one_dose = PctCOV1Dos,
    pct_bachelors = P_EDUC_Bac,
    pct_less_than_high_school = P_EDUC_LTH,
    median_income = E_MEDINC,
    pct_disability = P_Disab,
    smoking_prevalence = SmokePrev2,
    obesity_rate = Obesity,
    pct_age65 = pct_age_gt,
    pct_rural = rural_pct,
    pct_poverty = P_BPovLev,
    pct_uninsured = PctUninsur
  )

glimpse(df)

# ---- Cell 15 ----
# Check missing values per column
colSums(is.na(df))

# ---- Cell 16 ----
# Remove rows with missing target for or key education variables
before_count <- nrow(df)

df <- df %>%
  filter(
    !is.na(pct_fully_vaccinated) &
    !is.na(pct_bachelors) &
    !is.na(pct_less_than_high_school) &
    !is.na(pct_one_dose)
  )

after_count <- nrow(df)

# Calculate how many were removed
removed_count <- before_count - after_count

# Print summary
cat("Rows before filtering:", before_count, "\n")
cat("Rows after filtering:", after_count, "\n")
cat("Rows removed due to missing values:", removed_count, "\n")

# ---- Cell 18 ----
df <- df %>%
  mutate(
    pct_fully_vaccinated = pct_fully_vaccinated * 100,
    pct_one_dose = pct_one_dose * 100
  )
head(df[, c("pct_fully_vaccinated", "pct_one_dose")])

# ---- Cell 20 ----
# Ensure numeric columns are properly typed
df <- df %>%
  mutate(
    pct_fully_vaccinated = as.numeric(pct_fully_vaccinated),
    pct_one_dose = as.numeric(pct_one_dose),
    pct_bachelors = as.numeric(pct_bachelors),
    pct_less_than_high_school = as.numeric(pct_less_than_high_school),
    median_income = as.numeric(median_income),
    pct_disability = as.numeric(pct_disability),
    obesity_rate = as.numeric(obesity_rate),
    smoking_prevalence = as.numeric(smoking_prevalence),
    pct_age65 = as.numeric(pct_age65),
    pct_rural = as.numeric(pct_rural),
    pct_poverty = as.numeric(pct_poverty),
    pct_uninsured = as.numeric(pct_uninsured)
  )
head(df)

write.csv(df, "/data/clean_mo.csv", row.names = FALSE)
cat("Saved cleaned data:", nrow(df), "rows\n")