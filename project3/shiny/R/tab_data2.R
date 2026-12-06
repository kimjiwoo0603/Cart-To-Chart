# ============================================================
# tab_data2.R  (담당: 김다빈, 정세은 / 틀과 STL 부분: 김지우)  - Data 2 탭 (EDA)
# ------------------------------------------------------------
# 질문: 2020년 봄 검색 급증은 2015~2025년과 비교해 정말 이례적이었나?
# 데이터: Google Trends 주별 지수의 월별 평균 2015-01 ~ 2025-12, 6개 키워드 (Project 2 에서 안 씀)
#   data/annual_search_patterns_trendlevel_2015_2025.csv
# 방법: STL 분해 (Seasonal-Trend decomposition using Loess)
#   검색량 = 추세(trend) + 계절(seasonal) + 나머지(remainder)
#   나머지 = 평소 흐름과 계절로 설명 안 되는 "놀라운" 부분 -> 2020년 봄 나머지를 다른 해와 비교
# 차분(differencing)도 같이 보여 줌: 1달 차분은 추세를, 12달 차분은 계절을 지움
#   (Data 1 의 "2020 - 2019 같은 주" 비교 = 12달 차분과 같은 생각)
# 계산은 앱을 켤 때 한 번만 (데이터 792줄, stl 6번 = 순식간)
# input/output ID는 모두 data2_ 로 시작
# ============================================================

library(dplyr)
library(ggplot2)

# ---- 0. 데이터 읽기 + STL (앱을 켤 때 한 번만) ----------------
d2_read <- function(path, years) {
  x <- read.csv(path, stringsAsFactors = FALSE)
  cols <- sprintf("week_%02d", 1:52)
  stopifnot(all(c("product_type", "year", cols) %in% names(x)))
  # 넓은 표(주 52칸) -> 긴 표(품목, 연도, 주, 값). tidyr 없이 base R 로 (배포 서버에 tidyr 없음)
  x <- data.frame(product_type = rep(x$product_type, each = 52),
                  year = rep(x$year, each = 52),
                  week = rep(1:52, times = nrow(x)),
                  hits = as.vector(t(as.matrix(x[cols])))) |>
    mutate(time = year + (week - 1) / 52) |>
    arrange(product_type, year, week)
  stopifnot(all(is.finite(x$hits)), !anyDuplicated(x[c("product_type", "year", "week")]))
  for (pt in unique(x$product_type)) {
    z <- x |> filter(product_type == pt)
    stopifnot(identical(as.integer(z$year), rep(as.integer(years), each = 52)),
              identical(z$week, rep(1:52, length(years))))
  }
  # 월별 집계에서는 각 연도 1월 1일을 week_01의 시작일로 사용한다.
  # 각 주의 대표일은 1월 1일 + 7*(week-1) + 3일(주 중간 날짜)로 계산한다.
  # 월 경계에 걸친 주는 대표일이 속한 월에 배정하고, 해당 월의 주별 지수를 산술평균한다.
  
  x |> mutate(month = as.integer(format(as.Date(paste0(year, "-01-01")) +
                                          7 * (week - 1) + 3, "%m"))) |>
    group_by(product_type, year, month) |>
    summarise(hits = mean(hits), n_weeks = n(), .groups = "drop") |>
    mutate(time = year + (month - 1) / 12) |>
    arrange(product_type, year, month)
}
d2_raw <- d2_read("data/annual_search_patterns_trendlevel_2015_2025.csv", 2015:2025) |>
  mutate(month = as.Date(sprintf("%04d-%02d-01", year, month)))

# 화면 이름 (Data 1 과 같은 이름)
d2_names <- c(TOILET_PAPER = "Toilet paper", SURFACE_CLEANING_WIPE = "Wipes",
              PUZZLES = "Puzzles", BAKING_PAN = "Baking pan",
              BLANKET = "Blanket", DRINKING_CUP = "Cup (tumbler)")
d2_choices <- setNames(names(d2_names), d2_names)

# 품목 하나: 월별 ts -> stl(robust) -> 표 (원래 값, 추세, 계절, 나머지, 1달·12달 차분)
#   s.window = 7: 계절 모양이 해마다 조금씩 바뀌는 것을 허용 (7년 창), robust = 큰 이상치에 덜 끌려감
d2_stl_one <- function(pt) {
  d <- d2_raw |> filter(product_type == pt) |> arrange(month)
  y <- ts(d$hits, start = c(2015, 1), frequency = 12)
  fit <- stl(y, s.window = 7, robust = TRUE)$time.series
  data.frame(product_type = pt, month = d$month, data = d$hits,
             trend = as.numeric(fit[, "trend"]), seasonal = as.numeric(fit[, "seasonal"]),
             remainder = as.numeric(fit[, "remainder"]),
             diff1 = c(NA, diff(d$hits, lag = 1)), diff12 = c(rep(NA, 12), diff(d$hits, lag = 12)))
}
d2_stl <- do.call(rbind, lapply(names(d2_names), d2_stl_one))

# 2020년 봄(3~6월) 나머지 최대값 vs 2020년이 아닌 해의 나머지 최대값 -> 몇 배인가
d2_spring <- function(m) m >= as.Date("2020-03-01") & m <= as.Date("2020-06-01")
d2_ratio <- d2_stl |>
  group_by(product_type) |>
  summarise(spring = max(remainder[d2_spring(month)]),
            other = max(remainder[format(month, "%Y") != "2020"]),
            other_month = month[format(month, "%Y") != "2020"][which.max(remainder[format(month, "%Y") != "2020"])],
            .groups = "drop") |>
  mutate(ratio = spring / other, name = d2_names[product_type])
d2_x <- function(pt) round(d2_ratio$ratio[d2_ratio$product_type == pt])   # 화면 글에 쓰는 "몇 배" (정수)
d2_r <- function(pt) d2_ratio$ratio[d2_ratio$product_type == pt]          # 소수
d2_when <- function(pt) format(d2_ratio$other_month[d2_ratio$product_type == pt], "%b %Y")  # 다른 해 최대 달

# Data 1 vs Data 2 시계열 방법 비교 표 한 줄
d2_row <- function(what, a, b) tags$tr(tags$th(what), tags$td(a), tags$td(b))

# ---------------- 화면 (UI) ----------------
d2_metrics <- d2_stl |>
  group_by(product_type) |>
  summarise(
    normal_upper = as.numeric(quantile(remainder[format(month, "%Y") != "2020"], .95)),
    duration = sum(format(month, "%Y") == "2020" & remainder > normal_upper),
    seasonality = sqrt(mean(seasonal[format(month, "%Y") != "2020"]^2)),
    anomaly = max(remainder[d2_spring(month)]),
    .groups = "drop"
  ) |>
  left_join(d2_ratio |> select(product_type, ratio), by = "product_type") |>
  mutate(name = unname(d2_names[product_type])) |>
  arrange(match(product_type, names(d2_names)))


d2_comparison <- function() {
  stock <- d2_metrics |> filter(product_type %in% c("TOILET_PAPER", "SURFACE_CLEANING_WIPE"))
  hobby <- d2_metrics |> filter(product_type %in% c("PUZZLES", "BAKING_PAN"))
  separated <- all(is.finite(c(stock$ratio, hobby$ratio))) &&
    min(stock$ratio) > max(hobby$ratio)
  values <- sprintf(
    "Relative to each product's largest non-2020 remainder, spring 2020 shock intensity was %.1fx for toilet paper and %.1fx for wipes, compared with %.1fx for puzzles and %.1fx for baking pans.",
    d2_r("TOILET_PAPER"), d2_r("SURFACE_CLEANING_WIPE"),
    d2_r("PUZZLES"), d2_r("BAKING_PAN"))
  paste(values, if (separated)
    "Both stockpile products therefore had higher relative shock intensity than the two hobby products in this comparison."
  else "Intensity does not completely separate the stockpile and hobby products in this comparison.")
}


d2_result_card <- function(title, headline, metric, unit, digits, interpretation) {
  d <- d2_metrics[order(d2_metrics[[metric]], decreasing = TRUE), ]
  values <- sprintf(paste0("%s: %.", digits, "f%s"), d$name, d[[metric]], unit)
  card(class = "d2-result-card",
    card_header(class = "d2-result-heading", title),
    card_body(
      p(class = "d2-result-headline", headline),
      div(class = "d2-result-interpretation", interpretation),
      accordion(open = FALSE,
        accordion_panel("View all six product values",
          tags$ul(class = "small mb-0", lapply(values, function(value) tags$li(value)))))))
}
d2_metric_value <- function(pt, metric) {
  d2_metrics[[metric]][match(pt, d2_metrics$product_type)]
}



data2_ui <- function() {
  nav_panel("Data 2",
    navset_card_tab(
      nav_panel("STL exploration",
    # 큰 답 블록 (아이콘 칸 대신): 질문 -> 답 -> 데이터와 방법 한 줄
    answer_block("Was the spring 2020 search spike really unusual?",
                 sprintf("Far bigger for stockpile goods: toilet paper %dx and wipes %dx any other surprise in 11 years (hobby goods only %.0f-%.0fx).",
                         d2_x("TOILET_PAPER"), d2_x("SURFACE_CLEANING_WIPE"),
                         min(d2_r("PUZZLES"), d2_r("BAKING_PAN")), max(d2_r("PUZZLES"), d2_r("BAKING_PAN"))),
                 paste("Google Trends, Jan 2015 - Dec 2025, 6 products, 132 months each. Monthly averages of weekly indices.",
                       "STL splits each series into trend + season + remainder; the remainder is the surprise.")),

    terms_link("data2_go_terms"),   # STL, remainder 같은 용어 -> Terms 탭 (R/tab_terms.R)
    # Data 1 과 시계열 방법 비교 표는 Insight 탭(R/tab_insight.R)으로 옮김 (d2_row 는 위에 그대로)
    # STL 4단 그래프
    toolbar(col_widths = c(5, 7),
      selectInput("data2_product", "Product", choices = d2_choices, selected = "PUZZLES"),
      p(class = "small text-body-secondary mt-2 mb-0", "Shaded = spring 2020 (March - June).")),
    layout_columns(col_widths = c(8, 4),
      plot_card("STL: searches = trend + season + remainder",
                plotOutput("data2_stl_plot", height = 560),
                footer = "Monthly averages of weekly search-interest indices (0-100 scale); Weekly search interest is aggregated into monthly averages using January 1 as the starting date of each year and the midpoint of each week. Each panel has its own scale."),
      card(card_header("How to read it"),
        card_body(
          d1_step("chart-line", "Data", "monthly average of weekly search-interest indices"),
          d1_step("arrow-trend-up", "Trend", "the slow change over years (a smooth curve through the data)"),
          d1_step("rotate", "Season", "the pattern that repeats every 12 months, e.g. blankets every winter"),
          d1_step("bolt", "Remainder", "what is left = the surprise. Big spikes here are not explained by trend or season"),
          div(class = "d1-screen mt-2", "searches = trend + season + remainder"),
          p(class = "small text-body-secondary mt-2 mb-0",
            "STL = Seasonal-Trend decomposition using Loess. Loess draws a smooth curve by fitting many small local lines.")))),

    # 차분
    accordion(open = FALSE, class = "mb-3",
      accordion_panel("Another way: differencing (click to open)", icon = icon("minus"),
        layout_columns(col_widths = c(8, 4),
          div(
            radioButtons("data2_diff", NULL, inline = TRUE,
                         choices = c("1-month difference" = "diff1", "12-month difference" = "diff12"), selected = "diff12"),
            why_title("Another way: differencing"),
            plotOutput("data2_diff_plot", height = 300)),
          div(class = "step-text",
            p(strong("1-month difference: "), "this month minus last month. Removes the trend, but the season stays."),
            p(strong("12-month difference: "), "this month minus the same month last year. Removes the season. This is what Data 1 did (2020 minus the same weeks of 2019)."),
            p(class = "mb-0", strong("Why STL here: "), "it keeps all three parts, so we can see how big the surprise was compared with the normal season."))))),

    # 결과: 2020년 봄 놀람 / 다른 해 최대 놀람
    layout_columns(col_widths = c(7, 5),
      plot_card("How many times bigger was the spring 2020 surprise?",
                plotOutput("data2_ratio_plot", height = 330),
                footer = "Biggest STL remainder in March-June 2020 divided by the biggest remainder in any other year. Above 1 = spring 2020 exceeded all non-2020 months."),
      card(class = "accent", card_header("What did you learn"),
        card_body(
          div(class = "d1-one", "Search shocks across products, 2015–2025."),
          tags$ul(class = "small mb-0 text-body-secondary",
            tags$li(sprintf("Toilet paper: %dx and wipes: %dx the largest non-2020 remainder.",
                            d2_x("TOILET_PAPER"), d2_x("SURFACE_CLEANING_WIPE"))),
            tags$li(sprintf("Puzzles (%.1fx) and baking pans (%.1fx): largest non-2020 remainders in %s and %s.",
                            d2_r("PUZZLES"), d2_r("BAKING_PAN"), d2_when("PUZZLES"), d2_when("BAKING_PAN"))),
            tags$li(sprintf("Cups and blankets: largest non-2020 remainders in %s and %s.",
                            d2_when("DRINKING_CUP"), d2_when("BLANKET"))),
            tags$li("A ratio above 1 means spring 2020 exceeded every non-2020 month.")))))
      ),
      nav_panel("4 indicators & comparison",
        tags$style(HTML("
          .d2-result-card {border:1px solid var(--bs-border-color,#d1d5db); border-top:4px solid #FF9900; border-radius:16px; box-shadow:0 4px 14px rgba(0,0,0,.08); overflow:hidden; margin-bottom:16px;}
          .d2-result-card .card-body {padding:20px; gap:16px;}
          .d2-result-heading {font-weight:700; padding:14px 20px; background:var(--bs-tertiary-bg,rgba(128,128,128,.08));}
          .d2-result-headline {font-size:1.25rem; font-weight:700; line-height:1.4; margin:0 0 12px;}
          .d2-result-interpretation {font-size:.95rem; line-height:1.65; margin-bottom:16px;}
          .d2-note {padding:12px 16px; border-left:3px solid #FF9900; background:var(--bs-tertiary-bg,rgba(128,128,128,.08)); border-radius:6px; margin-top:12px;}
          .d2-note p {line-height:1.6; margin:6px 0 0;}
        ")),

        p(class = "text-body-secondary", "Compare all six products, then connect the search shocks to Data 1."),


    layout_columns(col_widths = c(6, 6),
      d2_result_card(
        "01 / Intensity",
        sprintf("Toilet paper %.1fx · Wipes %.1fx",
                d2_r("TOILET_PAPER"), d2_r("SURFACE_CLEANING_WIPE")),
        "ratio", "x", 1,
        d2_comparison()),
      d2_result_card(
        "02 / Months above usual range",
        sprintf("Wipes %d months · Toilet paper %d months",
                d2_metric_value("SURFACE_CLEANING_WIPE", "duration"),
                d2_metric_value("TOILET_PAPER", "duration")),
        "duration", " months", 0,
        "The count varies by product: baking pans also have many above-threshold months. This does not consistently separate stockpile and hobby goods. Months need not be consecutive; 12 means every month of 2020 exceeded the threshold.")),
    layout_columns(col_widths = c(6, 6),
      d2_result_card(
        "03 / Seasonality",
        sprintf("Largest seasonal component: %s",
                d2_metrics$name[which.max(d2_metrics$seasonality)]),
        "seasonality", " points", 2,
        "Blankets show the largest recurring seasonal component on their own index scale. Toilet paper and wipes have small components, but puzzles do too. A displayed 0.00 may reflect rounding."),
      d2_result_card(
        "04 / Unusualness",
        sprintf("Largest spring remainder: %s (%.2f points)",
                d2_metrics$name[which.max(d2_metrics$anomaly)], max(d2_metrics$anomaly)),
        "anomaly", " points", 2,
        "Toilet paper has the largest spring remainder on its index scale. Baking pans exceed wipes, so this indicator does not fully separate the two groups. These are relative index points, not absolute search counts.")),


    accordion(open = FALSE, class = "mb-3",
      accordion_panel("Six products, four time-series indicators",
        div(class = "table-responsive", tableOutput("data2_metrics_table")),
        p(class = "small text-body-secondary mb-0",
          "Intensity: times | Months above usual range: count | Seasonality and unusualness: index points"))),
    accordion(open = FALSE, class = "mb-3",
      accordion_panel("Indicator definitions",
        tags$dl(class = "mb-0",
          tags$dt(class = "fs-6 mb-2", "1. Intensity (x)"),
          tags$dd(class = "mb-4",
            p(class = "fw-semibold mb-1", "Peak remainder in March-June 2020 / largest non-2020 remainder."),
            p(class = "small text-body-secondary mb-0", "Above 1 means the spring peak exceeded every non-2020 month.")),
          tags$dt(class = "fs-6 mb-2", "2. Months above usual range (2020)"),
          tags$dd(class = "mb-4",
            p(class = "fw-semibold mb-1", "Number of months in 2020 whose remainder exceeded the 95th percentile of non-2020 remainders."),
            p(class = "small text-body-secondary mb-0", "Ranges from 0 to 12; counts above-threshold months rather than a continuous duration.")),
          tags$dt(class = "fs-6 mb-2", "3. Seasonality (index points)"),
          tags$dd(class = "mb-4",
            p(class = "fw-semibold mb-1", "Root mean square (RMS) of the seasonal component in non-2020 months."),
            p(class = "small text-body-secondary mb-0", "RMS = square root of the mean squared seasonal values. Larger values indicate larger recurring seasonal fluctuations on the product's index scale.")),
          tags$dt(class = "fs-6 mb-2", "4. Unusualness (index points)"),
          tags$dd(class = "mb-3",
            p(class = "fw-semibold mb-1", "Largest remainder in March-June 2020."),
            p(class = "small text-body-secondary mb-0", "Measures the spring peak left after removing trend and seasonality."))),
        accordion(open = FALSE, class = "mt-3",
          accordion_panel("Notes on interpretation",
            tags$ul(class = "small text-body-secondary mb-0",
              tags$li(strong("Month counts: "), "counted months need not be consecutive; 12 means every month of 2020 exceeded the threshold, not that the spring spike lasted 12 months."),
              tags$li(strong("Relative indices: "), "component sizes use each product's own Google Trends scale, not absolute search counts or search-count differences between products."),
              tags$li(strong("Shared information: "), "intensity and unusualness use the same spring remainder peak and are not independent evidence.")))))),
    card(class = "accent", card_header("What did you learn — connection to Data 1"),
      card_body(
        div(class = "d2-note",
          strong("1. Relative shock intensity"),
          p(d2_comparison())),
        div(class = "d2-note",
          strong("2. Other indicators"),
          tags$ul(class = "mt-2 mb-0",
            tags$li("Above-threshold months and remainder magnitudes vary by product; the groups are not separated on every indicator."),
            tags$li("Toilet paper and wipes have small seasonal components, but puzzles also show little seasonality."))),
        div(class = "d2-note",
          strong("3. Connection to Data 1"),
          p(strong("Toilet paper: "), "large relative search shock, followed by later stockout/delivery complaints."),
          p(strong("Puzzles: "), "smaller relative search shock, with earlier missing-piece/quality complaints.")),
        div(class = "d2-note small",
          strong("4. Interpretation limits"),
          tags$ul(class = "mt-2 mb-0",
            tags$li("These observations do not establish that larger search shocks cause later complaints."),
            tags$li("Search indices measure interest, not purchases."),
            tags$li("This analysis does not adjust for the timing of actual purchase responses.")))))

      )
    )
  )
}

# ---------------- 계산 (server) ----------------
data2_server <- function(input, output, session) {
  is_dark <- reactive(isTRUE(input$dark_mode == "dark"))
  ink <- reactive(if (is_dark()) "#E5E5E5" else "#222222")

  # STL 4단 그래프: 고른 품목만 거른 뒤 긴 표로 바꿔 facet
  output$data2_stl_plot <- renderPlot({
    d <- d2_stl |> filter(product_type == input$data2_product)
    parts <- c(data = "Data", trend = "Trend", seasonal = "Season", remainder = "Remainder (surprise)")
    long <- do.call(rbind, lapply(names(parts), function(k)
      data.frame(month = d$month, part = parts[[k]], value = d[[k]])))
    long$part <- factor(long$part, levels = parts)
    ggplot(long, aes(month, value)) +
      annotate("rect", xmin = as.Date("2020-03-01"), xmax = as.Date("2020-06-30"), ymin = -Inf, ymax = Inf,
               fill = "#FF9900", alpha = .18) +
      geom_line(aes(color = part == "Remainder (surprise)"), linewidth = .9) +
      scale_color_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#9AA3AD"), guide = "none") +
      facet_wrap(~part, ncol = 1, scales = "free_y") +
      scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
      labs(x = NULL, y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  # 차분 그래프
  output$data2_diff_plot <- renderPlot({
    d <- d2_stl |> filter(product_type == input$data2_product)
    ggplot(d, aes(month, .data[[input$data2_diff]])) +
      annotate("rect", xmin = as.Date("2020-03-01"), xmax = as.Date("2020-06-30"), ymin = -Inf, ymax = Inf,
               fill = "#FF9900", alpha = .18) +
      geom_hline(yintercept = 0, color = "#888888") +
      geom_line(color = "#FF9900", linewidth = .9, na.rm = TRUE) +
      scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
      labs(x = NULL, y = if (input$data2_diff == "diff1") "This month - last month" else "This month - same month last year") +
      d1_theme(is_dark())
  }, bg = "transparent")

  # 몇 배 막대 (1 = 다른 해와 같음, 점선)
  output$data2_ratio_plot <- renderPlot({
    d <- d2_ratio |> mutate(big = ratio > 1,
                            lab = ifelse(ratio > 1, sprintf("%.1fx", ratio),
                                         sprintf("%.1fx (bigger: %s)", ratio, format(other_month, "%b %Y"))))
    # 로그 눈금이라 막대 대신 1에서 시작하는 막대사탕(선 + 점)
    ggplot(d, aes(y = reorder(name, ratio), color = big)) +
      geom_vline(xintercept = 1, linetype = "dashed", color = "#888888") +
      geom_segment(aes(x = 1, xend = ratio, yend = reorder(name, ratio)), linewidth = 2.5) +
      geom_point(aes(x = ratio), size = 5) +
      geom_text(aes(x = pmax(ratio, 1), label = lab), hjust = -.3, size = 4.8, color = ink()) +
      scale_color_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_x_log10(breaks = c(.5, 1, 2, 5, 10, 20, 50), expand = expansion(mult = c(.05, .5))) +
      labs(x = "Spring 2020 surprise / biggest surprise in other years (log scale)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")
  output$data2_metrics_table <- renderTable({
    d <- d2_metrics
    data.frame(
      Product = d$name,
      `Intensity (x)` = sprintf("%.1fx", d$ratio),
      `Months above usual range (2020)` = d$duration,
      `Seasonality (index points)` = round(d$seasonality, 2),
      `Unusualness (index points)` = round(d$anomaly, 2),
      check.names = FALSE
    )
  }, striped = TRUE, bordered = FALSE, spacing = "m", rownames = FALSE)
}
