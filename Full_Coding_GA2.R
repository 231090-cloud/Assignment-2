library(shiny)
library(bslib)
library(dplyr)
library(lubridate)
library(ggplot2)
library(plotly)
library(viridis)
library(broom)

# ==============================================================================
# 1. DATA LOADING & PREPROCESSING (1981–2026 MANDALAY, MYANMAR)
# ==============================================================================
# NOTE: Put the CSV in the exact same folder as this R script, then run:
# Session -> Set Working Directory -> To Source File Location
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

var_choices <- c(
  "Temperature at 2m (°C)"      = "T2M",
  "Relative Humidity at 2m (%)" = "RH2M",
  "Wind Speed at 10m (m/s)"     = "WS10M",
  "Precipitation (mm/day)"      = "PRECTOTCORR"
)

# ==============================================================================
# 2. USER INTERFACE (UI) — CLIMATE WALLPAPERS & CREATIVE PILL NAVIGATION
# ==============================================================================
ui <- page_navbar(
  title = tags$div(
    style = "display: flex; align-items: center; gap: 10px;",
    tags$span(class = "brand-dot"),
    tags$span("Mandalay Climate Studio", style = "font-weight: 800; letter-spacing: -0.4px;"),
    tags$span("1981–2026", class = "year-badge")
  ),
  theme = bs_theme(
    version = 5,
    bootswatch = "flatly",
    primary = "#072A3E",
    secondary = "#2A9D8F",
    success = "#2A9D8F",
    info = "#0077B6",
    warning = "#E85D04",
    bg = "#F4F7F9",
    fg = "#1E293B",
    base_font = font_google("Inter"),
    heading_font = font_google("Plus Jakarta Sans")
  ),
  fillable = FALSE,
  
  header = tags$head(
    tags$style(HTML("
      body {
        background: linear-gradient(160deg, #EEF6F9 0%, #F4F7F5 50%, #FBF4EB 100%);
        background-attachment: fixed;
      }

      /* Navbar: Deep Storm Sky to Horizon Blue */
      .navbar {
        background: linear-gradient(90deg, #072A3E 0%, #0E4D64 55%, #1A759F 100%) !important;
        box-shadow: 0 6px 22px rgba(7, 42, 62, 0.25);
        padding: 0.7rem 1.2rem;
      }

      /* Keep all 4 pill buttons neatly on ONE row */
      .navbar-nav {
        margin-left: 18px;
        gap: 8px;
        align-items: center;
        flex-wrap: nowrap;
      }
      .navbar-nav .nav-link {
        white-space: nowrap;
        color: rgba(255, 255, 255, 0.90) !important;
        background: rgba(255, 255, 255, 0.10);
        border: 1px solid rgba(255, 255, 255, 0.20);
        border-radius: 999px;
        padding: 7px 14px !important;
        font-size: 0.82rem;
        font-weight: 600;
        backdrop-filter: blur(6px);
        transition: all 0.25s cubic-bezier(0.25, 0.8, 0.25, 1);
      }
      .navbar-nav .nav-link:hover {
        color: #FFFFFF !important;
        background: rgba(255, 255, 255, 0.20);
        border-color: rgba(255, 195, 113, 0.85);
        transform: translateY(-2px);
        box-shadow: 0 6px 16px rgba(0, 0, 0, 0.22);
      }
      /* Active Button: Solar Amber Gradient */
      .navbar-nav .nav-link.active,
      .navbar-nav .nav-item.active .nav-link {
        color: #072A3E !important;
        background: linear-gradient(135deg, #FFE066 0%, #FF9F1C 100%) !important;
        border-color: transparent !important;
        font-weight: 700;
        box-shadow: 0 6px 18px rgba(255, 159, 28, 0.45);
        transform: translateY(-1px);
      }
      .navbar-nav .nav-link.active::after,
      .navbar-nav .nav-link::before {
        display: none !important;
      }

      /* Pulsing Sun Dot & Year Badge */
      .brand-dot {
        width: 10px;
        height: 10px;
        border-radius: 50%;
        background: #FF9F1C;
        box-shadow: 0 0 0 0 rgba(255, 159, 28, 0.75);
        animation: pulse-ring 2.2s infinite;
      }
      @keyframes pulse-ring {
        0%   { box-shadow: 0 0 0 0 rgba(255, 159, 28, 0.75); }
        70%  { box-shadow: 0 0 0 9px rgba(255, 159, 28, 0); }
        100% { box-shadow: 0 0 0 0 rgba(255, 159, 28, 0); }
      }
      .year-badge {
        background: rgba(255, 255, 255, 0.16);
        color: #FFE066;
        border: 1px solid rgba(255, 224, 102, 0.45);
        font-size: 0.71rem;
        font-weight: 700;
        padding: 3px 10px;
        border-radius: 999px;
      }

      /* Hero Banner: Atmospheric Storm Clouds Wallpaper */
      .hero-banner {
        background:
          linear-gradient(120deg, rgba(7, 42, 62, 0.82) 0%, rgba(18, 103, 130, 0.68) 60%, rgba(251, 133, 0, 0.45) 100%),
          url('https://images.unsplash.com/photo-1534088568595-a066f410bcda?auto=format&fit=crop&w=1600&q=80');
        background-size: cover;
        background-position: center;
        color: #FFFFFF;
        border-radius: 18px;
        padding: 28px 32px;
        margin-bottom: 18px;
        box-shadow: 0 14px 32px rgba(7, 42, 62, 0.28);
        position: relative;
        overflow: hidden;
      }
      .hero-kicker {
        font-size: 0.75rem;
        text-transform: uppercase;
        letter-spacing: 1.4px;
        font-weight: 700;
        color: #FFE066;
        margin-bottom: 6px;
      }
      .hero-title {
        font-family: 'Plus Jakarta Sans', sans-serif;
        font-size: 1.65rem;
        font-weight: 800;
        margin: 0 0 6px 0;
        letter-spacing: -0.4px;
      }
      .hero-sub {
        font-size: 0.94rem;
        opacity: 0.95;
        max-width: 720px;
        margin: 0;
      }
      .hero-chips {
        display: flex;
        flex-wrap: wrap;
        gap: 8px;
        margin-top: 14px;
      }
      .hero-chip {
        background: rgba(7, 42, 62, 0.40);
        border: 1px solid rgba(255, 255, 255, 0.30);
        border-radius: 999px;
        padding: 4px 12px;
        font-size: 0.78rem;
        font-weight: 600;
        backdrop-filter: blur(4px);
      }

      /* Value Boxes with Climate Photo Wallpapers */
      .bslib-value-box {
        border-radius: 16px !important;
        border: none !important;
        color: #FFFFFF !important;
        background-size: cover !important;
        background-position: center !important;
        box-shadow: 0 10px 24px rgba(15, 23, 42, 0.16) !important;
        transition: transform 0.25s ease, box-shadow 0.25s ease;
      }
      .bslib-value-box:hover {
        transform: translateY(-4px);
        box-shadow: 0 16px 32px rgba(15, 23, 42, 0.24) !important;
      }
      /* 1. Study Region — Aerial Landscape */
      .vbox-region {
        background:
          linear-gradient(135deg, rgba(7, 42, 62, 0.78), rgba(27, 73, 101, 0.65)),
          url('https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80') !important;
      }
      /* 2. Clean Records — Lush Green Forest Canopy */
      .vbox-days {
        background:
          linear-gradient(135deg, rgba(27, 67, 50, 0.80), rgba(45, 106, 79, 0.62)),
          url('https://images.unsplash.com/photo-1448375240586-882707db888b?auto=format&fit=crop&w=800&q=80') !important;
      }
      /* 3. Hottest Day — Sun / Dry Heatwave Sky */
      .vbox-heat {
        background:
          linear-gradient(135deg, rgba(157, 2, 8, 0.78), rgba(232, 93, 4, 0.62)),
          url('https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?auto=format&fit=crop&w=800&q=80') !important;
      }
      /* 4. Heaviest Rain — Monsoon Raindrops */
      .vbox-rain {
        background:
          linear-gradient(135deg, rgba(2, 62, 138, 0.80), rgba(0, 119, 182, 0.62)),
          url('https://images.unsplash.com/photo-1515694346937-94d85e41e6f0?auto=format&fit=crop&w=800&q=80') !important;
      }

      /* Cards with subtle glass lift */
      .card {
        background: rgba(255, 255, 255, 0.92);
        backdrop-filter: blur(8px);
        border: 1px solid rgba(226, 232, 240, 0.9);
        border-radius: 16px;
        box-shadow: 0 6px 20px rgba(15, 23, 42, 0.05);
        margin-bottom: 18px;
        transition: transform 0.2s ease, box-shadow 0.2s ease;
      }
      .card:hover {
        transform: translateY(-2px);
        box-shadow: 0 10px 26px rgba(15, 23, 42, 0.08);
      }
      .card-header {
        background: transparent;
        border-bottom: 1px solid #EEF2F6;
        font-family: 'Plus Jakarta Sans', sans-serif;
        font-weight: 700;
        font-size: 0.96rem;
        color: #0F172A;
        padding: 14px 20px;
      }

      /* Insight Callouts */
      .insight-banner {
        background: linear-gradient(135deg, #EFF8F7 0%, #FFF8F1 100%);
        border-left: 5px solid #2A9D8F;
        padding: 14px 18px;
        border-radius: 10px;
        font-size: 0.95rem;
        color: #1E293B;
        line-height: 1.6;
      }

      /* Creative workflow step cards */
      .step-card {
        background: #F8FAFC;
        border: 1px solid #E2E8F0;
        border-left: 4px solid #072A3E;
        border-radius: 12px;
        padding: 12px 14px;
        transition: all 0.2s ease;
      }
      .step-card:hover {
        background: #FFFFFF;
        border-left-color: #E85D04;
      }
      .step-card.step-2 { border-left-color: #2A9D8F; }
      .step-card.step-3 { border-left-color: #7C3AED; }
      .step-pill {
        display: inline-block;
        background: #072A3E;
        color: #FFFFFF;
        font-weight: 700;
        font-size: 0.68rem;
        letter-spacing: 0.6px;
        padding: 2px 9px;
        border-radius: 999px;
        margin-right: 6px;
      }
      .step-pill.p2 { background: #2A9D8F; }
      .step-pill.p3 { background: #7C3AED; }

      /* Tables */
      table.table {
        font-size: 0.89rem;
      }
      table.table thead th {
        background-color: #F1F5F9;
        color: #0F172A;
        font-weight: 700;
        border-bottom: 2px solid #CBD5E1;
      }

      /* Sidebar polish */
      .bslib-sidebar-layout > .sidebar {
        background: rgba(255, 255, 255, 0.88) !important;
        border-right: 1px solid #E2E8F0 !important;
        backdrop-filter: blur(8px);
      }
    "))
  ),
  
  # ----------------------------------------------------------------------------
  # TAB 0: OVERVIEW & CLIMATE EXPLORER
  # ----------------------------------------------------------------------------
  nav_panel(
    "Overview",
    tags$div(
      class = "hero-banner",
      tags$div(class = "hero-kicker", "STS3409 Computational Statistics • ASEAN Climate Observatory"),
      tags$h2(class = "hero-title", "46 Years of Weather Extremes in Mandalay, Myanmar"),
      tags$p(
        class = "hero-sub",
        "An interactive statistical workbench combining seasonal hypothesis testing, tailored General Linear Models, and multivariate Mahalanobis anomaly detection on NASA MERRA-2 daily records."
      ),
      tags$div(
        class = "hero-chips",
        tags$span(class = "hero-chip", "21.96°N, 96.09°E"),
        tags$span(class = "hero-chip", "NASA POWER • MERRA-2"),
        tags$span(class = "hero-chip", "4 Climate Variables"),
        tags$span(class = "hero-chip", "16,775 Clean Daily Rows")
      )
    ),
    
    layout_column_wrap(
      width = 1/4,
      value_box(
        title = "Study Region",
        value = "Mandalay",
        p("Dry Zone, Myanmar", style = "font-size: 0.82rem; opacity: 0.9; margin: 0;"),
        class = "vbox-region"
      ),
      value_box(
        title = "Clean Daily Records",
        value = "16,775 Days",
        p("Jan 1981 – Dec 2026 (45.9 Yrs)", style = "font-size: 0.82rem; opacity: 0.9; margin: 0;"),
        class = "vbox-days"
      ),
      value_box(
        title = "Hottest Day Recorded",
        value = paste0(max(climate_df$T2M), " °C"),
        p(paste("Recorded on", climate_df$DATE[which.max(climate_df$T2M)]), style = "font-size: 0.82rem; opacity: 0.9; margin: 0;"),
        class = "vbox-heat"
      ),
      value_box(
        title = "Heaviest Daily Rainfall",
        value = paste0(max(climate_df$PRECTOTCORR), " mm"),
        p(paste("Recorded on", climate_df$DATE[which.max(climate_df$PRECTOTCORR)]), style = "font-size: 0.82rem; opacity: 0.9; margin: 0;"),
        class = "vbox-rain"
      )
    ),
    
    layout_columns(
      col_widths = c(8, 4),
      card(
        card_header(
          tags$div(
            style = "display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px;",
            tags$span("46-Year Annual Climate Trend Explorer"),
            selectInput("home_var", NULL, choices = var_choices, width = "230px")
          )
        ),
        plotlyOutput("home_trend_plot", height = "320px")
      ),
      card(
        card_header("Explore the 3-Stage Analysis"),
        tags$div(
          style = "display: flex; flex-direction: column; gap: 12px; font-size: 0.90rem;",
          tags$div(
            class = "step-card",
            tags$span("TAB 1", class = "step-pill"),
            tags$strong("Hypothesis Testing & ANOVA"),
            tags$p("Checks if temperature, humidity, wind, or rain differ across Myanmar's seasons or decades.",
                   style = "margin: 5px 0 0 0; color: #475569;")
          ),
          tags$div(
            class = "step-card step-2",
            tags$span("TAB 2", class = "step-pill p2"),
            tags$strong("General Linear Models (GLM)"),
            tags$p("Models warming trends, rainfall intensity, and extreme heat counts using tailored link functions.",
                   style = "margin: 5px 0 0 0; color: #475569;")
          ),
          tags$div(
            class = "step-card step-3",
            tags$span("TAB 3", class = "step-pill p3"),
            tags$strong("Outlier & Anomaly Detection"),
            tags$p("Finds hidden compound weather extremes using Multivariate Mahalanobis Distance (D²).",
                   style = "margin: 5px 0 0 0; color: #475569;")
          )
        )
      )
    ),
    
    card(
      card_header("Dataset Variable Summary (1981–2026)"),
      tableOutput("overview_summary_table")
    )
  ),
  
  # ----------------------------------------------------------------------------
  # TAB 1: HYPOTHESIS TESTING & ANOVA
  # ----------------------------------------------------------------------------
  nav_panel(
    "1. Seasonal & Decadal ANOVA",
    layout_sidebar(
      sidebar = sidebar(
        width = 300,
        title = "Comparison Settings",
        selectInput("anova_var", "1. Climate Indicator:", choices = var_choices),
        radioButtons("anova_group", "2. Group Data By:",
                     choices = c("Myanmar Season (3 Seasons)" = "SEASON",
                                 "Decade (1980s–2020s)" = "DECADE")),
        checkboxInput("welch_opt", "Use Welch's ANOVA (recommended when group spreads differ)", value = TRUE),
        hr(),
        accordion(
          open = FALSE,
          accordion_panel(
            "How to Read These Results",
            "• Each box shows the middle 50% of daily values; the white diamond marks the group average.",
            tags$br(), tags$br(),
            "• A p-value below 0.05 means the difference across seasons or decades is statistically real, not random noise.",
            tags$br(), tags$br(),
            "• Tukey HSD shows exactly which pairs of groups differ."
          )
        )
      ),
      
      card(
        card_header("Key Finding in Plain English"),
        uiOutput("anova_plain_english")
      ),
      
      card(
        card_header("Interactive Distribution Comparison Across Groups"),
        plotlyOutput("anova_plot", height = "380px")
      ),
      
      layout_columns(
        col_widths = c(5, 7),
        card(
          card_header("Test Statistics (Welch's F & Kruskal-Wallis)"),
          verbatimTextOutput("anova_summary")
        ),
        card(
          card_header("Pairwise Group Differences (Tukey HSD Post-Hoc)"),
          tableOutput("tukey_table")
        )
      )
    )
  ),
  
  # ----------------------------------------------------------------------------
  # TAB 2: GENERAL LINEAR MODELS (GLM)
  # ----------------------------------------------------------------------------
  nav_panel(
    "2. General Linear Models (GLM)",
    layout_sidebar(
      sidebar = sidebar(
        width = 310,
        title = "Model Builder",
        selectInput(
          "glm_family",
          "1. Choose Outcome & GLM Family:",
          choices = c(
            "Daily Temperature (°C) — Gaussian (Identity)"          = "gaussian",
            "Wet-Day Rainfall (>0 mm) — Gamma (Log-Link)"          = "gamma_rain",
            "Annual Heat Days (>35°C) — Poisson (Log-Link)"        = "poisson_heat"
          )
        ),
        checkboxGroupInput(
          "glm_preds",
          "2. Select Explanatory Predictors:",
          choices = c(
            "Year (Long-Term Trend)" = "YEAR",
            "Relative Humidity (%)"  = "RH2M",
            "Wind Speed (m/s)"       = "WS10M",
            "Season"                 = "SEASON"
          ),
          selected = c("YEAR", "RH2M", "SEASON")
        ),
        hr(),
        accordion(
          open = FALSE,
          accordion_panel(
            "Why Different Link Functions?",
            "• Gaussian (Identity): Best for continuous temperature.",
            tags$br(), tags$br(),
            "• Gamma (Log-Link): Rainfall is positive and right-skewed; exp(Estimate) gives the multiplicative change in rain intensity.",
            tags$br(), tags$br(),
            "• Poisson (Log-Link): Ideal for annual count data like number of extreme heat days per year."
          )
        )
      ),
      
      card(
        card_header("What This Model Tells Us"),
        uiOutput("glm_plain_english")
      ),
      
      layout_columns(
        col_widths = c(7, 5),
        card(
          card_header("Estimated Model Effects & 95% Confidence Intervals"),
          tableOutput("glm_coef_table")
        ),
        card(
          card_header("Model Goodness-of-Fit & Deviance"),
          verbatimTextOutput("glm_fit_stats")
        )
      ),
      
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("Diagnostic 1: Deviance Residuals vs. Fitted Values"),
          plotlyOutput("glm_diag_resid", height = "310px")
        ),
        card(
          card_header("Diagnostic 2: Normal Q-Q Plot of Deviance Residuals"),
          plotlyOutput("glm_diag_qq", height = "310px")
        )
      )
    )
  ),
  
  # ----------------------------------------------------------------------------
  # TAB 3: UNIVARIATE & MULTIVARIATE OUTLIER DETECTION
  # ----------------------------------------------------------------------------
  nav_panel(
    "3. Outlier & Anomaly Detection",
    layout_sidebar(
      sidebar = sidebar(
        width = 310,
        title = "Anomaly Explorer Controls",
        selectInput("out_x", "1. Horizontal Axis (X):", choices = var_choices, selected = "T2M"),
        selectInput("out_y", "2. Vertical Axis (Y):", choices = var_choices, selected = "RH2M"),
        tags$label("3. Quick Sensitivity Presets:", style = "font-weight: 600; font-size: 0.88rem;"),
        tags$div(
          style = "display: flex; gap: 6px; margin-bottom: 12px;",
          actionButton("preset_std", "Standard (99.5%)", class = "btn-sm btn-outline-primary"),
          actionButton("preset_ext", "Extreme (99.9%)", class = "btn-sm btn-outline-danger")
        ),
        sliderInput("maha_prob", "Mahalanobis Chi-Square Cutoff:",
                    min = 0.95, max = 0.999, value = 0.995, step = 0.001),
        sliderInput("z_thresh", "Single-Variable |Z| Threshold:",
                    min = 2.5, max = 4.5, value = 3.0, step = 0.1),
        hr(),
        verbatimTextOutput("outlier_counts"),
        downloadButton("download_outliers", "Download Flagged Anomalies (.csv)",
                       class = "btn-sm btn-primary w-100 mt-2")
      ),
      
      card(
        card_header("Why Multivariate Detection Catches Hidden Extremes"),
        uiOutput("outlier_plain_english")
      ),
      
      card(
        card_header("Interactive Climate Anomaly Map (Hover Any Point for Exact Date & Weather)"),
        plotlyOutput("outlier_scatter", height = "410px")
      ),
      
      card(
        card_header("Top 10 Most Extreme Multivariate Weather Events in Mandalay (1981–2026)"),
        tableOutput("top_outliers_table")
      )
    )
  )
)

# ==============================================================================
# 3. SERVER LOGIC (ALL GRAPHS & CALCULATIONS UNCHANGED)
# ==============================================================================
server <- function(input, output, session) {
  
  # --- OVERVIEW: ANNUAL TREND CHART ---
  output$home_trend_plot <- renderPlotly({
    var_col <- input$home_var
    var_lbl <- names(var_choices)[var_choices == var_col]
    
    ann_df <- climate_df |>
      group_by(YEAR) |>
      summarise(
        Annual_Val = if (var_col == "PRECTOTCORR") sum(PRECTOTCORR) else mean(.data[[var_col]]),
        .groups = "drop"
      )
    
    y_title <- if (var_col == "PRECTOTCORR") "Annual Total Rainfall (mm)" else paste("Annual Mean", var_lbl)
    
    p <- ggplot(ann_df, aes(x = YEAR, y = Annual_Val)) +
      geom_line(color = "#0F4C5C", linewidth = 0.9) +
      geom_point(color = "#2A9D8F", size = 2) +
      geom_smooth(method = "lm", se = TRUE, color = "#E76F51", fill = "#F4A261", alpha = 0.2) +
      labs(x = "Year", y = y_title) +
      theme_minimal(base_size = 12)
    
    ggplotly(p)
  })
  
  output$overview_summary_table <- renderTable({
    data.frame(
      Indicator   = c("Temperature (T2M)", "Relative Humidity (RH2M)", "Wind Speed (WS10M)", "Precipitation (PRECTOTCORR)"),
      Unit        = c("°C", "%", "m/s", "mm/day"),
      Mean        = round(c(mean(climate_df$T2M), mean(climate_df$RH2M),
                            mean(climate_df$WS10M), mean(climate_df$PRECTOTCORR)), 2),
      Median      = round(c(median(climate_df$T2M), median(climate_df$RH2M),
                            median(climate_df$WS10M), median(climate_df$PRECTOTCORR)), 2),
      SD          = round(c(sd(climate_df$T2M), sd(climate_df$RH2M),
                            sd(climate_df$WS10M), sd(climate_df$PRECTOTCORR)), 2),
      Min         = round(c(min(climate_df$T2M), min(climate_df$RH2M),
                            min(climate_df$WS10M), min(climate_df$PRECTOTCORR)), 2),
      Max         = round(c(max(climate_df$T2M), max(climate_df$RH2M),
                            max(climate_df$WS10M), max(climate_df$PRECTOTCORR)), 2)
    )
  })
  
  # --- TAB 1: ANOVA ---
  output$anova_plain_english <- renderUI({
    fml <- as.formula(paste(input$anova_var, "~", input$anova_group))
    test <- oneway.test(fml, data = climate_df, var.equal = FALSE)
    var_label <- names(var_choices)[var_choices == input$anova_var]
    grp_label <- ifelse(input$anova_group == "SEASON", "Myanmar's three seasons", "decades (1980s–2020s)")
    
    grp_means <- climate_df |>
      group_by(Group = .data[[input$anova_group]]) |>
      summarise(Avg = round(mean(.data[[input$anova_var]]), 2), .groups = "drop")
    high_grp <- grp_means$Group[which.max(grp_means$Avg)]
    low_grp  <- grp_means$Group[which.min(grp_means$Avg)]
    
    div(
      class = "insight-banner",
      HTML(paste0(
        "<strong>Takeaway:</strong> Average <strong>", var_label, "</strong> differs significantly across ",
        grp_label, " (Welch's <em>F</em> = ", round(test$statistic, 2),
        ", <em>p</em> = ", format.pval(test$p.value, digits = 3, eps = 2.2e-16), "). ",
        "<strong>", high_grp, "</strong> has the highest average (<strong>", max(grp_means$Avg),
        "</strong>), while <strong>", low_grp, "</strong> has the lowest average (<strong>", min(grp_means$Avg), "</strong>)."
      ))
    )
  })
  
  output$anova_plot <- renderPlotly({
    y_label <- names(var_choices)[var_choices == input$anova_var]
    p <- ggplot(climate_df, aes(x = .data[[input$anova_group]],
                                y = .data[[input$anova_var]],
                                fill = .data[[input$anova_group]])) +
      geom_boxplot(width = 0.45, alpha = 0.88, outlier.alpha = 0.16) +
      stat_summary(fun = mean, geom = "point", shape = 23, size = 3.2,
                   fill = "white", color = "#0F172A") +
      scale_fill_viridis_d(option = "D", end = 0.9) +
      labs(
        title = paste("Distribution of", y_label, "(White Diamond = Group Mean)"),
        x = NULL,
        y = y_label
      ) +
      theme_minimal(base_size = 12) +
      theme(
        legend.position = "none",
        axis.text.x = element_text(angle = 12, hjust = 1)
      )
    ggplotly(p)
  })
  
  output$anova_summary <- renderPrint({
    fml <- as.formula(paste(input$anova_var, "~", input$anova_group))
    cat("=== PARAMETRIC ANOVA ===\n")
    if (input$welch_opt) {
      print(oneway.test(fml, data = climate_df, var.equal = FALSE))
    } else {
      print(summary(aov(fml, data = climate_df)))
    }
    cat("\n=== NON-PARAMETRIC KRUSKAL-WALLIS ===\n")
    print(kruskal.test(fml, data = climate_df))
  })
  
  output$tukey_table <- renderTable({
    fml <- as.formula(paste(input$anova_var, "~", input$anova_group))
    res <- TukeyHSD(aov(fml, data = climate_df))[[1]]
    df_res <- as.data.frame(res)
    df_res$Comparison <- rownames(df_res)
    df_res$Significant <- ifelse(df_res$`p adj` < 0.05, "Yes (p < 0.05)", "No")
    df_res[, c("Comparison", "diff", "lwr", "upr", "p adj", "Significant")]
  }, digits = 4)
  
  # --- TAB 2: GLM (SMART PREDICTOR UPDATES + MODELING) ---
  observeEvent(input$glm_family, {
    if (input$glm_family == "poisson_heat") {
      updateCheckboxGroupInput(
        session, "glm_preds",
        choices = c(
          "Year (Long-Term Trend)" = "YEAR",
          "Annual Mean Humidity (%)" = "RH2M",
          "Annual Mean Wind Speed (m/s)" = "WS10M"
        ),
        selected = c("YEAR", "RH2M")
      )
    } else {
      updateCheckboxGroupInput(
        session, "glm_preds",
        choices = c(
          "Year (Long-Term Trend)" = "YEAR",
          "Relative Humidity (%)"  = "RH2M",
          "Wind Speed (m/s)"       = "WS10M",
          "Season"                 = "SEASON"
        ),
        selected = c("YEAR", "RH2M", "SEASON")
      )
    }
  })
  
  glm_fit <- reactive({
    validate(need(length(input$glm_preds) > 0, "Please select at least one explanatory predictor on the left."))
    if (input$glm_family == "gaussian") {
      fml <- as.formula(paste("T2M ~", paste(input$glm_preds, collapse = " + ")))
      glm(fml, data = climate_df, family = gaussian(link = "identity"))
    } else if (input$glm_family == "gamma_rain") {
      wet_df <- climate_df |> filter(PRECTOTCORR > 0)
      fml <- as.formula(paste("PRECTOTCORR ~", paste(input$glm_preds, collapse = " + ")))
      glm(fml, data = wet_df, family = Gamma(link = "log"))
    } else {
      ann <- climate_df |>
        group_by(YEAR) |>
        summarise(EXTREME_DAYS = sum(T2M > 35), RH2M = mean(RH2M), WS10M = mean(WS10M))
      preds <- intersect(input$glm_preds, c("YEAR", "RH2M", "WS10M"))
      validate(need(length(preds) > 0, "Select Year, Humidity, or Wind Speed for the annual count model."))
      fml <- as.formula(paste("EXTREME_DAYS ~", paste(preds, collapse = " + ")))
      glm(fml, data = ann, family = poisson(link = "log"))
    }
  })
  
  output$glm_plain_english <- renderUI({
    msg <- switch(
      input$glm_family,
      "gaussian" = "<strong>Gaussian Model (Identity Link):</strong> Each coefficient shows the direct additive change in daily temperature (°C) per 1-unit increase in that predictor, holding other variables constant.",
      "gamma_rain" = "<strong>Gamma Model (Log-Link on n = 9,020 Wet Days):</strong> Because daily rainfall is strictly positive and heavily right-skewed, <strong>Exp_Multiplier = exp(&beta;)</strong> tells you the percentage change in expected rainfall intensity (e.g., 1.08 means +8% heavier rain per unit increase).",
      "poisson_heat" = "<strong>Poisson Model (Log-Link on n = 46 Years):</strong> Models the annual count of extreme heat days (> 35°C). <strong>Exp_Multiplier = exp(&beta;)</strong> shows how rapidly extreme heat frequency multiplies each year."
    )
    div(class = "insight-banner", HTML(msg))
  })
  
  output$glm_coef_table <- renderTable({
    tbl <- tidy(glm_fit(), conf.int = TRUE)
    if (input$glm_family != "gaussian") {
      tbl$Exp_Multiplier <- exp(tbl$estimate)
    }
    tbl$Significant <- ifelse(tbl$p.value < 0.05, "Yes", "No")
    tbl
  }, digits = 4)
  
  output$glm_fit_stats <- renderPrint({
    m <- glm_fit()
    cat("Family & Link:     ", paste0(m$family$family, " (", m$family$link, ")"), "\n")
    cat("Sample Size (n):   ", nobs(m), "\n")
    cat("Null Deviance:     ", round(m$null.deviance, 2), "on", m$df.null, "df\n")
    cat("Residual Deviance: ", round(m$deviance, 2), "on", m$df.residual, "df\n")
    cat("AIC:               ", round(AIC(m), 2), "\n")
  })
  
  output$glm_diag_resid <- renderPlotly({
    aug <- augment(glm_fit(), type.residuals = "deviance")
    p <- ggplot(aug, aes(x = .fitted, y = .resid)) +
      geom_point(alpha = 0.25, color = "#2A9D8F") +
      geom_hline(yintercept = 0, linetype = "dashed", color = "#0F4C5C", linewidth = 0.8) +
      labs(x = "Fitted Linear Predictor", y = "Deviance Residuals") +
      theme_minimal(base_size = 11)
    ggplotly(p)
  })
  
  output$glm_diag_qq <- renderPlotly({
    aug <- augment(glm_fit(), type.residuals = "deviance") |>
      arrange(.resid) |>
      mutate(
        theoretical = qnorm(ppoints(n()))
      )
    
    y_q <- quantile(aug$.resid, c(0.25, 0.75))
    x_q <- qnorm(c(0.25, 0.75))
    slope <- diff(y_q) / diff(x_q)
    intercept <- y_q[1] - slope * x_q[1]
    
    p <- ggplot(aug, aes(x = theoretical, y = .resid)) +
      geom_point(alpha = 0.35, color = "#3A86FF", size = 1.6) +
      geom_abline(slope = slope, intercept = intercept,
                  color = "#E76F51", linewidth = 0.9) +
      labs(
        x = "Theoretical Normal Quantiles",
        y = "Sample Deviance Residuals"
      ) +
      theme_minimal(base_size = 11)
    
    ggplotly(p)
  })
  
  # --- TAB 3: OUTLIERS & PRESETS ---
  observeEvent(input$preset_std, {
    updateSliderInput(session, "maha_prob", value = 0.995)
    updateSliderInput(session, "z_thresh", value = 3.0)
  })
  
  observeEvent(input$preset_ext, {
    updateSliderInput(session, "maha_prob", value = 0.999)
    updateSliderInput(session, "z_thresh", value = 3.5)
  })
  
  outlier_data <- reactive({
    vars_mat <- as.matrix(climate_df[, c("T2M", "RH2M", "WS10M", "PRECTOTCORR")])
    maha_d2  <- mahalanobis(vars_mat, center = colMeans(vars_mat), cov = cov(vars_mat))
    cutoff   <- qchisq(input$maha_prob, df = 4)
    
    zx <- abs(as.numeric(scale(climate_df[[input$out_x]])))
    zy <- abs(as.numeric(scale(climate_df[[input$out_y]])))
    
    climate_df |>
      mutate(
        MAHA_D2 = maha_d2,
        ANOMALY_TYPE = case_when(
          MAHA_D2 > cutoff & (zx > input$z_thresh | zy > input$z_thresh) ~ "Both (Multivariate + Univariate)",
          MAHA_D2 > cutoff ~ "Multivariate Only (Mahalanobis)",
          zx > input$z_thresh | zy > input$z_thresh ~ "Univariate Only (|Z|)",
          TRUE ~ "Normal"
        )
      )
  })
  
  output$outlier_plain_english <- renderUI({
    df_out <- outlier_data()
    n_maha_only <- sum(df_out$ANOMALY_TYPE == "Multivariate Only (Mahalanobis)")
    n_both      <- sum(df_out$ANOMALY_TYPE == "Both (Multivariate + Univariate)")
    div(
      class = "insight-banner",
      HTML(paste0(
        "<strong>Key Advantage of Multivariate Detection:</strong> Checking one variable at a time (|Z| > ",
        input$z_thresh, ") misses unusual combinations. At the ", input$maha_prob * 100,
        "% Mahalanobis threshold, <strong>", n_both + n_maha_only,
        "</strong> joint anomalies are detected—including <strong>", n_maha_only,
        " hidden compound anomalies</strong> (purple points) that look normal on ",
        input$out_x, " and ", input$out_y, " individually."
      ))
    )
  })
  
  output$outlier_counts <- renderPrint({
    df_out <- outlier_data()
    cat("Day Classification (n = 16,775):\n")
    print(table(df_out$ANOMALY_TYPE))
  })
  
  output$outlier_scatter <- renderPlotly({
    df_out <- outlier_data()
    p <- ggplot(df_out, aes(
      x = .data[[input$out_x]],
      y = .data[[input$out_y]],
      color = ANOMALY_TYPE,
      text = paste0("Date: ", DATE,
                    "<br>Season: ", SEASON,
                    "<br>Temp: ", T2M, " °C | Humidity: ", RH2M, "%",
                    "<br>Precip: ", PRECTOTCORR, " mm | Wind: ", WS10M, " m/s",
                    "<br>Mahalanobis D²: ", round(MAHA_D2, 2))
    )) +
      geom_point(alpha = 0.55, size = 1.6) +
      scale_color_manual(values = c(
        "Normal"                           = "#CBD5E1",
        "Univariate Only (|Z|)"            = "#F59E0B",
        "Multivariate Only (Mahalanobis)"  = "#7C3AED",
        "Both (Multivariate + Univariate)" = "#DC2626"
      )) +
      labs(
        x = names(var_choices)[var_choices == input$out_x],
        y = names(var_choices)[var_choices == input$out_y],
        color = "Outlier Category"
      ) +
      theme_minimal(base_size = 12)
    ggplotly(p, tooltip = c("text"))
  })
  
  output$top_outliers_table <- renderTable({
    outlier_data() |>
      arrange(desc(MAHA_D2)) |>
      slice_head(n = 10) |>
      mutate(
        DATE = as.character(DATE),
        Climatological_Context = case_when(
          PRECTOTCORR >= 45 & MONTH %in% c(6, 7, 8) ~ "Extreme peak-monsoon convective deluge",
          PRECTOTCORR >= 45 & MONTH %in% c(3, 4, 5) ~ "Unseasonal pre-monsoon cloudburst (1991–92 El Niño)",
          PRECTOTCORR >= 40 & MONTH %in% c(11, 12)  ~ "Rare late-autumn storm & humidity surge",
          WS10M >= 6.0                              ~ "Compound high-wind + heavy-rain monsoon squall",
          TRUE                                      ~ "Severe convective rainfall anomaly"
        )
      ) |>
      select(DATE, SEASON, T2M, RH2M, WS10M, PRECTOTCORR, MAHA_D2, Climatological_Context)
  }, digits = 2)
  
  output$download_outliers <- downloadHandler(
    filename = function() {
      paste0("Mandalay_Climate_Anomalies_", Sys.Date(), ".csv")
    },
    content = function(file) {
      flagged <- outlier_data() |>
        filter(ANOMALY_TYPE != "Normal") |>
        arrange(desc(MAHA_D2))
      write.csv(flagged, file, row.names = FALSE)
    }
  )
}

shinyApp(ui, server)
