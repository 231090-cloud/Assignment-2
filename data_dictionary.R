# Data Dictionary: Mandalay Climate Studio (1981–2026)

* **Source:** NASA POWER (MERRA-2 reanalysis daily records)
* **Location:** Mandalay, Dry Zone, Myanmar (21.96°N, 96.09°E)
* **Coverage:** January 1981 – December 2026 (16,775 clean daily records)
* **Cleaning Rule:** Rows containing missing sentinel values (`-999`) in `T2M`, `RH2M`, `WS10M`, or `PRECTOTCORR` are removed.

## Variables

| Column Name | Data Type | Unit / Format | Description |
| :--- | :--- | :--- | :--- |
| `YEAR` | Integer | `YYYY` | Calendar year of observation (1981–2026). |
| `DOY` | Integer | `1–366` | Day of year (used with `YEAR` to construct `DATE`). |
| `T2M` | Numeric | °C | Daily temperature at 2 meters above surface. |
| `RH2M` | Numeric | % | Daily relative humidity at 2 meters above surface. |
| `WS10M` | Numeric | m/s | Daily wind speed at 10 meters above surface. |
| `PRECTOTCORR` | Numeric | mm/day | Daily bias-corrected total precipitation. |
| `DATE` | Date | `YYYY-MM-DD` | Derived calendar date constructed from `YEAR` and `DOY`. |
| `MONTH` | Integer | `1–12` | Calendar month extracted from `DATE`. |
| `SEASON` | Factor | 3 Levels | Myanmar climate season derived from `MONTH`: `Cool / Dry (Nov–Feb)`, `Hot / Pre-Monsoon (Mar–May)`, `Southwest Monsoon (Jun–Oct)`. |
| `DECADE` | Factor | Category | Decade grouping derived from `YEAR` (e.g., `1980s`, `1990s`, ..., `2020s`). |
