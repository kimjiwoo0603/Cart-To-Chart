# Project 3 Shiny module. Uses the same weekly and phase summaries as Data 1.
insight_products <- c(TOILET_PAPER = "Toilet paper", PUZZLES = "Puzzles")

insight_ui <- function() {
  bslib::nav_panel("Insight",
    bslib::navset_underline(
      bslib::nav_panel("Timeline",
        tab_intro("When did searches, purchases, and negative reviews rise?"),
        bslib::card(
          shiny::selectInput("insight_product", "Product",
            stats::setNames(names(insight_products), insight_products)),
          shiny::uiOutput("insight_dates"),
          shiny::plotOutput("insight_search", height = 190),
          shiny::plotOutput("insight_buy", height = 260),
          shiny::plotOutput("insight_review", height = 245),
          shiny::tags$p("Shaded periods show the first four weeks and weeks 5–16 in Data 1. They correspond to +0–+3 and +4–+15 on the shared axis.")
        )
      ),
      bslib::nav_panel("Gap",
        tab_intro("Does the difference in review timing persist when purchase timing is considered?"),
        bslib::card(
          shiny::uiOutput("insight_gap_summary"),
          shiny::plotOutput("insight_gap", height = 240),
          shiny::tableOutput("insight_gap_table"),
          shiny::tags$p("Purchase signal = first pair of consecutive weeks with a positive 2020 minus 2019 purchase-rate difference in the −8 to +16 window. An observation at −8 can start before the window."),
          shiny::tags$p("Review window = first of the three Data 1 periods shown here with a positive difference and Holm-adjusted p < 0.05. The interval shows the range of weeks in that period."),
          shiny::tableOutput("insight_phases")
        )
      ),
      bslib::nav_panel("Why different",
        tab_intro("How unusual was the search surge, and what did reviewers mention?"),
        bslib::card(
          shiny::plotOutput("insight_unusual", height = 235),
          shiny::tags$p("March–May 2020 peak divided by the median of the annual peaks in 2018, 2019, 2021 and 2022. The 10× line is the team's descriptive cutoff."),
          shiny::tableOutput("insight_topics"),
          shiny::tags$p("Topic shares describe all reviews in each listed period. They suggest different experiences during the surge. A common-window, multi-product comparison would be needed to evaluate the broader relationship between unusual searches and buying complaints.")
        )
      ),
      bslib::nav_panel("Conclusion",
        tab_intro("What did we learn by combining Data 1 and Data 2?"),
        bslib::card(
          shiny::uiOutput("insight_conclusion"),
          shiny::tags$p("Google Trends, the purchase panel and Amazon reviews describe separate populations. These comparisons describe aggregate timing in two products. Purchase-to-review times for individuals and causes of the review patterns remain unknown."),
          shiny::tags$p("The 2019 comparison helps put the purchase series in context. Small weekly purchase counts and pandemic-era changes limit timing and causal interpretation."),
          shiny::actionButton("insight_data1", "Open Data 1")
        )
      )
    )
  )
}

insight_read <- function(paths, columns, weekly = TRUE) {
  available <- paths[file.exists(paths)]
  shiny::validate(shiny::need(length(available) > 0,
    paste("Missing Insight input:", basename(paths[1]))))
  data <- utils::read.csv(available[1], encoding = "UTF-8")
  shiny::validate(shiny::need(all(columns %in% names(data)),
    paste("Check columns in", basename(available[1]))))
  if (weekly) {
    data$week <- as.Date(data$week)
    keys <- data[c("product_type", "week")]
    shiny::validate(shiny::need(!anyNA(keys) && !anyDuplicated(keys),
      paste("Check product/week keys in", basename(available[1]))))
  }
  data
}

insight_prepare <- function(product, trends, purchases, review_data) {
  w <- review_data$windows[review_data$windows$product_type == product, ]
  w$spike_start <- as.Date(w$spike_start)
  shiny::validate(shiny::need(nrow(w) == 1, "Expected one Data 1 window per product."))
  offsets <- -11:16  # Extra three weeks for the trailing mean at -8.
  weeks <- w$spike_start + 7 * offsets
  baseline <- as.Date(w$base_start) + 7 * offsets
  t <- trends[trends$product_type == product, ]
  p <- purchases[purchases$product_type == product, ]
  r <- review_data$weekly[review_data$weekly$product_type == product, ]
  rates <- p$purchase_rate[match(weeks, p$week)]
  rates19 <- p$purchase_rate[match(baseline, p$week)]
  rates18 <- p$purchase_rate[match(baseline - 364, p$week)]
  series <- data.frame(
    week = offsets, search = t$trends[match(weeks, t$week)],
    delta = rates - rates19, control = rates19 - rates18,
    neg20 = 100 * r$neg_rate4[match(weeks, r$week)],
    neg19 = 100 * r$neg_rate4[match(baseline, r$week)]
  )
  series$smooth <- as.numeric(stats::filter(series$delta, rep(0.25, 4), sides = 1))
  series$control_smooth <- as.numeric(stats::filter(series$control, rep(0.25, 4), sides = 1))
  series <- series[series$week >= -8, ]
  shiny::validate(shiny::need(any(is.finite(series$delta)),
    paste("No paired purchase weeks for", insight_products[[product]])))
  positive <- is.finite(series$delta) & series$delta > 0
  pairs <- which(head(positive, -1) & tail(positive, -1))
  signal <- if (length(pairs)) series$week[pairs[1]] else NA_integer_
  peak <- if (any(positive)) series$week[which.max(series$delta)] else NA_integer_

  phase <- review_data$phases[review_data$phases$product_type == product, ]
  phase$first <- c(pre8 = -8, spike4 = 0, post5_16 = 4)[phase$phase]
  phase$last <- c(pre8 = -1, spike4 = 3, post5_16 = 15)[phase$phase]
  phase <- phase[!is.na(phase$first), ]
  phase <- phase[order(phase$first), ]
  increases <- which(phase$diff > 0 & phase$holm_p < .05)
  review <- if (length(increases)) phase[increases[1], ] else phase[FALSE, ]

  years <- format(t$week, "%Y")
  other <- years %in% c("2018", "2019", "2021", "2022") & is.finite(t$trends)
  annual <- tapply(t$trends[other], years[other], max)
  spring <- t$trends[t$week >= as.Date("2020-03-01") & t$week <= as.Date("2020-05-31")]
  ratio <- NA_real_
  if (length(annual) == 4 && stats::median(annual) > 0 && any(is.finite(spring))) {
    ratio <- max(spring, na.rm = TRUE) / stats::median(annual)
  }
  list(series = series, window = w, phase = phase, review = review,
       signal = signal, peak = peak, ratio = ratio)
}

insight_week <- function(x) ifelse(is.na(x), "—", sprintf("%+d", as.integer(x)))

insight_range <- function(a, b) {
  if (!length(a) || is.na(a) || is.na(b)) return("—")
  paste(insight_week(a), "to", insight_week(b))
}

insight_server <- function(input, output, session) {
  review_data <- shiny::reactive({
    list(
      windows = insight_read("data/eot_windows.csv",
        c("product_type", "spike_start", "base_start"), weekly = FALSE),
      weekly = insight_read("data/eot_weekly.csv",
        c("product_type", "week", "neg_rate4")),
      phases = insight_read("data/eot_phases.csv",
        c("product_type", "phase", "diff", "holm_p", "neg_base", "neg_spike", "n_base", "n_spike"),
        weekly = FALSE)
    )
  })
  products <- shiny::reactive({
    trends <- insight_read(c("data/weekly_trends.csv",
      "../../data/processed/weekly_trends/weekly_trends.csv"),
      c("week", "product_type", "trends"))
    purchases <- insight_read(c("data/weekly_purchase.csv",
      "../../data/processed/weekly_purchase/weekly_purchase.csv"),
      c("week", "product_type", "purchase_rate"))
    lapply(stats::setNames(names(insight_products), names(insight_products)),
      insight_prepare, trends = trends, purchases = purchases, review_data = review_data())
  })
  selected <- shiny::reactive({
    shiny::req(input$insight_product)
    products()[[input$insight_product]]
  })
  theme <- function() {
    ink <- "#17212B"
    muted <- "#374151"
    ggplot2::theme_minimal(base_size = 12, base_family = "sans") +
      ggplot2::theme(
        text = ggplot2::element_text(color = ink),
        plot.background = ggplot2::element_rect(fill = "#FFFFFF", color = NA),
        panel.background = ggplot2::element_rect(fill = "#FFFFFF", color = NA),
        legend.background = ggplot2::element_rect(fill = "#FFFFFF", color = NA),
        plot.title = ggplot2::element_text(color = ink, face = "bold", size = 13),
        plot.subtitle = ggplot2::element_text(color = muted, size = 10),
        axis.title = ggplot2::element_text(color = ink, face = "bold", size = 11),
        axis.text = ggplot2::element_text(color = muted, size = 10),
        legend.text = ggplot2::element_text(color = ink, size = 10),
        legend.position = "bottom",
        panel.grid.major = ggplot2::element_line(color = "#E0E5EA"),
        panel.grid.minor = ggplot2::element_blank(),
        plot.margin = ggplot2::margin(10, 14, 8, 12)
      )
  }
  base <- function(d, title, y) {
    ggplot2::ggplot(d, ggplot2::aes(x = week)) +
      ggplot2::annotate("rect", xmin = -0.5, xmax = 3.5, ymin = -Inf, ymax = Inf,
                        fill = "#FF9900", alpha = .16) +
      ggplot2::annotate("rect", xmin = 3.5, xmax = 15.5, ymin = -Inf, ymax = Inf,
                        fill = "#008080", alpha = .13) +
      ggplot2::geom_vline(xintercept = 0, linetype = "dashed", color = "#888888") +
      ggplot2::scale_x_continuous(breaks = seq(-8, 16, 4), limits = c(-8, 16)) +
      ggplot2::labs(title = title, x = NULL, y = y) + theme()
  }
  output$insight_dates <- shiny::renderUI({
    x <- selected()
    shiny::tags$p(sprintf("Week 0: %s · Purchase signal: %s · Purchase peak: %s",
      x$window$spike_start, insight_week(x$signal), insight_week(x$peak)))
  })
  output$insight_search <- shiny::renderPlot({
    d <- selected()$series
    base(d, sprintf("Search interest (n = %d weeks)", sum(is.finite(d$search))), "Index") +
      ggplot2::geom_line(ggplot2::aes(y = search), color = "#008080", linewidth = 1.1, na.rm = TRUE)
  }, bg = "transparent")
  output$insight_buy <- shiny::renderPlot({
    x <- selected()
    d <- x$series
    p <- base(d, sprintf("Year-over-year purchase change (n = %d paired weeks)",
      sum(is.finite(d$delta))), "Per 1,000 active panelists") +
      ggplot2::geom_hline(yintercept = 0, color = "#888888") +
      ggplot2::geom_line(ggplot2::aes(y = delta), color = "#008080", alpha = .38, na.rm = TRUE) +
      ggplot2::geom_line(ggplot2::aes(y = smooth, color = "2020 vs 2019"), linewidth = 1.1, na.rm = TRUE) +
      ggplot2::geom_line(ggplot2::aes(y = control_smooth, color = "2019 vs 2018"),
                         linewidth = 1, linetype = "dashed", na.rm = TRUE) +
      ggplot2::scale_color_manual(NULL, values = c("2020 vs 2019" = "#008080", "2019 vs 2018" = "#B57BDB")) +
      ggplot2::labs(subtitle = "Faint line: weekly 2020 difference · Bold lines: trailing 4-week means")
    if (!is.na(x$peak)) {
      p <- p + ggplot2::geom_point(data = d[d$week == x$peak, ],
        ggplot2::aes(y = delta), color = "#008080", size = 3)
    }
    p
  }, bg = "transparent")
  output$insight_review <- shiny::renderPlot({
    d <- selected()$series
    base(d, sprintf("Negative reviews (n = %d paired weeks)",
      sum(is.finite(d$neg20) & is.finite(d$neg19))), "Reviews (%)") +
      ggplot2::geom_line(ggplot2::aes(y = neg20, color = "2020"), linewidth = 1.1, na.rm = TRUE) +
      ggplot2::geom_line(ggplot2::aes(y = neg19, color = "2019"), linewidth = 1,
        linetype = "dashed", na.rm = TRUE) +
      ggplot2::scale_color_manual(NULL, values = c("2020" = "#008080", "2019" = "#B57BDB")) +
      ggplot2::labs(x = "Weeks from first search-spike week", subtitle = "Data 1 classifier · 4-week rates")
  }, bg = "transparent")

  gap <- shiny::reactive({
    do.call(rbind, lapply(names(insight_products), function(id) {
      x <- products()[[id]]
      data.frame(product = insight_products[[id]], signal = x$signal, peak = x$peak,
        first = c(x$review$first, NA_real_)[1], last = c(x$review$last, NA_real_)[1])
    }))
  })
  finding <- shiny::reactive({
    d <- gap()
    if (anyNA(d[c("first", "last", "peak")])) {
      return("The available series do not identify both a purchase peak and a review increase for each product.")
    }
    if (d$first[1] - d$peak[1] > d$last[2] - d$peak[2]) {
      return("The earliest detected review increase comes later for toilet paper, even when the windows are aligned to the purchase peak.")
    }
    if (d$first[2] - d$peak[2] > d$last[1] - d$peak[1]) {
      return("Aligning to the purchase peak reverses the ordering of the review windows.")
    }
    "The first review increases fall in different search-relative periods, but their windows overlap after aligning to the purchase peak."
  })
  output$insight_gap_summary <- shiny::renderUI(shiny::tags$p(shiny::tags$strong(finding())))
  output$insight_gap <- shiny::renderPlot({
    d <- gap()
    ggplot2::ggplot(d, ggplot2::aes(y = product)) +
      ggplot2::geom_vline(xintercept = 0, linetype = "dashed", color = "#888888") +
      ggplot2::geom_point(ggplot2::aes(x = signal, shape = "Purchase signal"),
        size = 3, color = "#B57BDB", na.rm = TRUE) +
      ggplot2::geom_point(ggplot2::aes(x = peak, shape = "Purchase peak"),
        size = 3, color = "#008080", na.rm = TRUE) +
      ggplot2::geom_segment(ggplot2::aes(x = first - .25, xend = last + .25, yend = product),
        linewidth = 3, color = "#FF9900", alpha = .8, na.rm = TRUE) +
      ggplot2::scale_x_continuous(breaks = seq(-8, 16, 4), limits = c(-8.5, 16.5)) +
      ggplot2::labs(title = "Purchase markers and first review increase (n = 2 products)",
        subtitle = "Orange bar: first Data 1 review window with a significant increase",
        x = "Weeks from first search-spike week", y = NULL, shape = NULL) + theme()
  }, bg = "transparent")
  output$insight_gap_table <- shiny::renderTable({
    d <- gap()
    data.frame(Product = d$product, Signal = ifelse(d$signal == -8 & !is.na(d$signal), "−8 (window starts)", insight_week(d$signal)),
      Peak = insight_week(d$peak),
      `Review window` = mapply(insight_range, d$first, d$last),
      `Weeks from signal` = mapply(insight_range, d$first - d$signal, d$last - d$signal),
      `Weeks from peak` = mapply(insight_range, d$first - d$peak, d$last - d$peak),
      check.names = FALSE)
  }, striped = TRUE)
  output$insight_phases <- shiny::renderTable({
    do.call(rbind, lapply(names(insight_products), function(id) {
      d <- products()[[id]]$phase
      data.frame(Product = insight_products[[id]],
        Period = mapply(insight_range, d$first, d$last),
        `2019 (%)` = sprintf("%.1f", d$neg_base * 100),
        `2020 (%)` = sprintf("%.1f", d$neg_spike * 100),
        `Difference (pp)` = sprintf("%+.1f", d$diff * 100),
        `Review n (2019 / 2020)` = paste(d$n_base, d$n_spike, sep = " / "),
        `Holm p < .05` = ifelse(d$holm_p < .05, "Yes", "No"), check.names = FALSE)
    }))
  }, striped = TRUE)
  output$insight_unusual <- shiny::renderPlot({
    d <- data.frame(product = unname(insight_products),
      ratio = vapply(products(), function(x) x$ratio, numeric(1)))
    d <- d[is.finite(d$ratio) & d$ratio > 0, ]
    shiny::validate(shiny::need(nrow(d) > 0, "Annual search peaks are unavailable."))
    ggplot2::ggplot(d, ggplot2::aes(ratio, product)) +
      ggplot2::geom_vline(xintercept = 10, linetype = "dashed", color = "#888888") +
      ggplot2::geom_point(color = "#008080", size = 4) +
      ggplot2::geom_text(ggplot2::aes(label = sprintf("%.1f×", ratio)), nudge_y = .2, color = "#008080") +
      ggplot2::scale_x_log10(breaks = c(1, 2, 5, 10, 20, 50, 100)) +
      ggplot2::labs(title = sprintf("Search unusualness (n = %d products)", nrow(d)),
        x = "Spring peak / typical annual peak (log scale)", y = NULL) + theme()
  }, bg = "transparent")
  output$insight_topics <- shiny::renderTable({
    d1_content <- insight_read("data/eot_post_content.csv",
      c("product_type", "content", "share_base", "share_spike"), weekly = FALSE)
    d1_complain <- insight_read("data/eot_complaints.csv",
      c("product_type", "complaint", "share_base", "share_spike"), weekly = FALSE)
    stock <- d1_content[d1_content$product_type == "TOILET_PAPER" &
      d1_content$content %in% c("stock", "delivery"), ]
    puzzle <- d1_complain[d1_complain$product_type == "PUZZLES" &
      d1_complain$complaint == "missing_parts", ]
    data.frame(Product = c(rep("Toilet paper", nrow(stock)), rep("Puzzles", nrow(puzzle))),
      Period = c(rep("Weeks 5–16", nrow(stock)), rep("First 4 weeks", nrow(puzzle))),
      Topic = c(unname(c(stock = "Out of stock", delivery = "Delivery")[stock$content]),
                rep("Missing pieces", nrow(puzzle))),
      `2019 (%)` = 100 * c(stock$share_base, puzzle$share_base),
      `2020 (%)` = 100 * c(stock$share_spike, puzzle$share_spike), check.names = FALSE)
  }, digits = 2, striped = TRUE)
  output$insight_conclusion <- shiny::renderUI({
    d <- gap()
    shiny::tagList(
      shiny::tags$p(shiny::tags$strong(finding())),
      shiny::tags$p(sprintf("Toilet paper: purchase peak %s, first review increase %s. Puzzles: purchase peak %s, first review increase %s.",
        insight_week(d$peak[1]), insight_range(d$first[1], d$last[1]),
        insight_week(d$peak[2]), insight_range(d$first[2], d$last[2]))),
      shiny::tags$p("Review topics provide context for the difference: stock and delivery for toilet paper, and missing pieces for puzzles.")
    )
  })
  shiny::observeEvent(input$insight_data1, bslib::nav_select("main_nav", "Data 1", session = session))
}
