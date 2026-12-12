# 02_eda.R: Exploratory plots saved to the PVC

library(tidyverse)
library(maps)
library(viridis)

df <- read.csv("/data/clean_mo.csv")
dir.create("/data/plots", showWarnings = FALSE)

# 1. Histograms (cell 23)
p1 <- ggplot(df, aes(x = pct_fully_vaccinated)) +
  geom_histogram(fill = "steelblue", color = "white", bins = 20) +
  labs(title = "Distribution of Fully Vaccinated Rates", x = "% Fully Vaccinated", y = "Count")
ggsave("/data/plots/hist_fully_vaccinated.png", p1, width = 7, height = 5)

p2 <- ggplot(df, aes(x = pct_bachelors)) +
  geom_histogram(fill = "darkgreen", color = "white", bins = 20) +
  labs(title = "Distribution of Bachelor's Degree (%)", x = "% Bachelor's", y = "Count")
ggsave("/data/plots/hist_bachelors.png", p2, width = 7, height = 5)

# 2. Scatterplots (cells 32 and 35)
p3 <- ggplot(df, aes(x = pct_bachelors, y = pct_fully_vaccinated)) +
  geom_point(alpha = 0.8, size = 3, color = "steelblue") +
  geom_smooth(method = "lm", se = FALSE, color = "black", linetype = "dashed") +
  labs(title = "Bachelor's Education vs Vaccination Rates by County",
       x = "% with Bachelor's Degree", y = "% Fully Vaccinated") +
  theme_minimal()
ggsave("/data/plots/scatter_bachelors_vax.png", p3, width = 7, height = 5)

p4 <- ggplot(df, aes(x = pct_less_than_high_school, y = pct_fully_vaccinated)) +
  geom_point(alpha = 0.8, size = 3, color = "tomato") +
  geom_smooth(method = "lm", se = FALSE, color = "black", linetype = "dashed") +
  labs(title = "Less than High School vs Vaccination Rates",
       x = "% with Less than High School", y = "% Fully Vaccinated") +
  theme_minimal()
ggsave("/data/plots/scatter_lths_vax.png", p4, width = 7, height = 5)

# 3. Missouri county map (cell 76)
mo_map <- map_data("county") %>%
  filter(region == "missouri")

df_map <- df %>%
  mutate(county = tolower(trimws(county)),
         county = gsub("\\.", "", county),
         county = recode(county,
                         "dekalb" = "de kalb",
                         "st louis county" = "st louis"))

mo_map_data <- mo_map %>%
  left_join(df_map, by = c("subregion" = "county"))

cat("Map rows with no match:", sum(is.na(mo_map_data$pct_fully_vaccinated)), "\n")

p5 <- ggplot(mo_map_data, aes(long, lat, group = group, fill = pct_fully_vaccinated)) +
  geom_polygon(color = "white", linewidth = 0.2) +
  coord_fixed(1.3) +
  scale_fill_viridis_c(option = "plasma", na.value = "grey90") +
  labs(title = "COVID-19 Vaccination Rates Across Missouri Counties",
       fill = "% Fully Vaccinated") +
  theme_void()
ggsave("/data/plots/map_vaccination.png", p5, width = 8, height = 7)

cat("Saved plots to /data/plots\n")