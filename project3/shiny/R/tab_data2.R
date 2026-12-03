# ============================================================
# tab_data2.R  (담당: 김다빈, 틀과 STL 부분: 김지우)  - Data 2 탭 (EDA)
# ------------------------------------------------------------
# 질문: 2020년 봄 검색 급증은 지난 10년과 비교해 정말 이례적이었나?
# 데이터: Google Trends 미국 월별 검색량 2016-01 ~ 2025-12, 6개 키워드 (Project 2 에서 안 씀)
#   data/trends10y.csv  (month, product_type, keyword, hits 0~100)
#   src/collect/google_trends.py 의 TIMEFRAME 만 10년으로 바꿔 받음 (2026-12-03)
# 방법: STL 분해 (Seasonal-Trend decomposition using Loess)
#   검색량 = 추세(trend) + 계절(seasonal) + 나머지(remainder)
#   나머지 = 평소 흐름과 계절로 설명 안 되는 "놀라운" 부분 -> 2020년 봄 나머지를 다른 해와 비교
# 차분(differencing)도 같이 보여 줌: 1달 차분은 추세를, 12달 차분은 계절을 지움
#   (Data 1 의 "2020 - 2019 같은 주" 비교 = 12달 차분과 같은 생각)
# 계산은 앱을 켤 때 한 번만 (데이터 720줄, stl 6번 = 순식간)
# input/output ID는 모두 data2_ 로 시작
# ============================================================

library(dplyr)
library(ggplot2)

# ---- 0. 데이터 읽기 + STL (앱을 켤 때 한 번만) ----------------
d2_raw <- read.csv("data/trends10y.csv") |> mutate(month = as.Date(month))

# 화면 이름 (Data 1 과 같은 이름)
d2_names <- c(TOILET_PAPER = "Toilet paper", SURFACE_CLEANING_WIPE = "Wipes",
              PUZZLES = "Puzzles", BAKING_PAN = "Baking pan",
              BLANKET = "Blanket", DRINKING_CUP = "Cup (tumbler)")
d2_choices <- setNames(names(d2_names), d2_names)

# 품목 하나: 월별 ts -> stl(robust) -> 표 (원래 값, 추세, 계절, 나머지, 1달·12달 차분)
#   s.window = 7: 계절 모양이 해마다 조금씩 바뀌는 것을 허용 (7년 창), robust = 큰 이상치에 덜 끌려감
d2_stl_one <- function(pt) {
  d <- d2_raw |> filter(product_type == pt) |> arrange(month)
  y <- ts(d$hits, start = c(2016, 1), frequency = 12)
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
data2_ui <- function() {
  nav_panel("Data 2",
    tab_intro("Was the spring 2020 search spike really unusual?",
              sprintf("For toilet paper (%dx) and wipes (%dx), nothing like it in 10 years. For cups and blankets, other trends were bigger.",
                      d2_x("TOILET_PAPER"), d2_x("SURFACE_CLEANING_WIPE"))),
    layout_columns(col_widths = c(4, 4, 4),
      d1_key("magnifying-glass-chart", "Data", "10 years of Google searches",
             "Google Trends, US, monthly, Jan 2016 - Dec 2025, 6 keywords (not used in Project 2)"),
      d1_key("layer-group", "Method", "STL: split the series into 3 parts",
             "trend + season + remainder; the remainder is the surprise"),
      d1_key("bullseye", "Question", "Was 2020 a one-time shock?",
             "Compare the spring 2020 surprise with the biggest surprise in any other year")),

    # Data 1 과 시계열 분석 방법이 어떻게 다른지
    card(card_header("Two ways to remove seasons: Data 1 vs Data 2"),
      card_body(tags$table(class = "table mb-0",
        tags$thead(tags$tr(tags$th(""), tags$th("Data 1 (reviews)"), tags$th(class = "accent-text", "Data 2 (searches)"))),
        tags$tbody(
          d2_row("Series", "Weekly share of negative reviews, 2018-2021", "Monthly Google searches, 2016-2025"),
          d2_row("Role of Google Trends", "Only a calendar: when did the spike start?", "The thing we analyse"),
          d2_row("How seasons are removed", "Seasonal difference: 2020 minus the same weeks of 2019", "STL: estimate the season and take it out"),
          d2_row("What we look at", "Before / during / after the spike, tested", "The remainder: how big was the surprise?"),
          d2_row("Question", "What happened AFTER the spike?", "Was the spike itself unusual?"))))),

    # STL 4단 그래프
    toolbar(col_widths = c(5, 7),
      selectInput("data2_product", "Product", choices = d2_choices, selected = "PUZZLES"),
      p(class = "small text-body-secondary mt-2 mb-0", "Shaded = spring 2020 (March - June).")),
    layout_columns(col_widths = c(8, 4),
      plot_card("STL: searches = trend + season + remainder",
                plotOutput("data2_stl_plot", height = 560),
                footer = "Search interest 0-100 (100 = the product's busiest month in 10 years). Each panel has its own scale."),
      card(card_header("How to read it"),
        card_body(
          d1_step("chart-line", "Data", "what Google reports each month"),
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
            plotOutput("data2_diff_plot", height = 300)),
          div(class = "step-text",
            p(strong("1-month difference: "), "this month minus last month. Removes the trend, but the season stays."),
            p(strong("12-month difference: "), "this month minus the same month last year. Removes the season. This is what Data 1 did (2020 minus the same weeks of 2019)."),
            p(class = "mb-0", strong("Why STL here: "), "it keeps all three parts, so we can see how big the surprise was compared with the normal season."))))),

    # 결과: 2020년 봄 놀람 / 다른 해 최대 놀람
    layout_columns(col_widths = c(7, 5),
      plot_card("How many times bigger was the spring 2020 surprise?",
                plotOutput("data2_ratio_plot", height = 330),
                footer = "Biggest STL remainder in March-June 2020 divided by the biggest remainder in any other year. Above 1 = 2020 was the biggest."),
      card(class = "accent", card_header("What did you learn"),
        card_body(
          div(class = "d1-one", "Only stockpile goods had a once-in-10-years shock."),
          tags$ul(class = "small mb-0 text-body-secondary",
            tags$li(sprintf("Toilet paper %dx and wipes %dx any other year: normal seasons could not have warned anyone.",
                            d2_x("TOILET_PAPER"), d2_x("SURFACE_CLEANING_WIPE"))),
            tags$li(sprintf("Puzzles (%.1fx) and baking pans (%.1fx): 2020 was the biggest, but other years came close (%s, %s).",
                            d2_r("PUZZLES"), d2_r("BAKING_PAN"), d2_when("PUZZLES"), d2_when("BAKING_PAN"))),
            tags$li(sprintf("Cups and blankets: another month surprised more (%s, %s), so 2020 was not special for them.",
                            d2_when("DRINKING_CUP"), d2_when("BLANKET"))),
            tags$li("So a jump means most in a product that is usually quiet.")))))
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
}
