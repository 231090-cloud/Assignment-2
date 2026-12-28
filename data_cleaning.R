# ==============================================================================
# DATA CLEANING & PREPROCESSING SCRIPT (1981–2026 MANDALAY, MYANMAR)
# ==============================================================================
library(dplyr)
library(lubridate)

# Load raw NASA POWER CSV (skipping the 12 metadata header rows)
# Replace file.choose() with the exact filename (e.g., "raw_data.csv") if automating
climate_df <- read.csv(
  file.choose(),
  skip = 12,
  stringsAsFactors = FALSE
) |>
  filter(T2M != -999, RH2M != -999, WS10M != -999, PRECTOTCORR != -999) |>
  mutate(
    DATE = as.Date(paste(YEAR, DOY, sep = "-"), format = "%Y-%j"),
    MONTH = month(DATE),
    SEASON = case_when(
      MONTH %in% c(11, 12, 1, 2) ~ "Cool / Dry (Nov–Feb)",
      MONTH %in% c(3, 4, 5)      ~ "Hot / Pre-Monsoon (Mar–May)",
      TRUE                       ~ "Southwest Monsoon (Jun–Oct)"
    ),
    SEASON = factor(SEASON, levels = c(
      "Cool / Dry (Nov–Feb)",
      "Hot / Pre-Monsoon (Mar–May)",
      "Southwest Monsoon (Jun–Oct)"
    )),
    DECADE = factor(paste0(floor(YEAR / 10) * 10, "s"))
  )

# Save cleaned dataset for the Shiny app
write.csv(climate_df, "mandalay_climate_clean.csv", row.names = FALSE)
message("Cleaning complete! Saved 'mandalay_climate_clean.csv' with ", nrow(climate_df), " rows.")
