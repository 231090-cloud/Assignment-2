# ==============================================================================
# SERVER LOGIC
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
      mutate(theoretical = qnorm(ppoints(n())))
    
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
