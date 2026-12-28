# ==============================================================================
# GLOBAL SETUP: LIBRARIES, DATA & SHARED CONSTANTS
# ==============================================================================
library(shiny)
library(bslib)
library(dplyr)
library(lubridate)
library(ggplot2)
library(plotly)
library(viridis)
library(broom)

# Load the cleaned dataset produced by clean_data.R
# (Make sure mandalay_climate_clean.csv is in the same folder as ui.R and server.R)
if (file.exists("mandalay_climate_clean.csv")) {
  climate_df <- read.csv("mandalay_climate_clean.csv", stringsAsFactors = FALSE) |>
    mutate(
      DATE = as.Date(DATE),
      SEASON = factor(SEASON, levels = c(
        "Cool / Dry (Nov–Feb)",
        "Hot / Pre-Monsoon (Mar–May)",
        "Southwest Monsoon (Jun–Oct)"
      )),
      DECADE = factor(DECADE)
    )
} else {
  stop("File 'mandalay_climate_clean.csv' not found. Run clean_data.R first.")
}

var_choices <- c(
  "Temperature at 2m (°C)"      = "T2M",
  "Relative Humidity at 2m (%)" = "RH2M",
  "Wind Speed at 10m (m/s)"     = "WS10M",
  "Precipitation (mm/day)"      = "PRECTOTCORR"
)
