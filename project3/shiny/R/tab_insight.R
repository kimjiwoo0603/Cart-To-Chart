# ============================================================
# tab_insight.R  (담당: 김지우)  - Insight 탭: Data 1 + Data 2 를 합친 최종 인사이트
# ------------------------------------------------------------
# 1) 최종 인사이트 한 문장 (큰 글씨)
# 2) 신호(Data 2) -> 시점(Data 1) -> 대응 3칸 + Data 1 vs Data 2 시계열 방법 비교 표
# 3) 토이 Plan for a spike (밑줄 탭으로 분리): 상품 정보를 넣으면 언제 누가 무엇을 대비할지
#    숫자는 2020년 실제 결과(eot_phases.csv 그룹 평균)를 그대로 씀. 예측 모델이 아니라 경험칙
#    버튼을 눌렀을 때만 계산 (eventReactive)
# Data 1(R/tab_data1.R)의 d1_phases, d1_theme, d1_key 와 Data 2(R/tab_data2.R)의 d2_x 를 씀
# input/output ID는 모두 insight_ 로 시작
# ============================================================

insight_ui <- function() {
  nav_panel("Data 1+2", value = "insight",
   navset_underline(id = "insight_nav",
    # ---- 밑줄 탭 1: Final insight ----
    nav_panel("Final insight",
    # 1) 최종 인사이트
    card(class = "accent insight-hero",
      card_body(
        div(class = "k-label", "Final insight: Data 1 + Data 2"),
        div(class = "insight-big",
            "An unusual search spike is an early warning. ",
            span(class = "accent-text", "Hobby goods: check quality now. "),
            span(class = "accent-text", "Stockpile goods: prepare stock and delivery for the next 1-4 months.")),
        div(class = "text-body-secondary mt-2", "For sellers and inventory planners: Google searches are free, daily and come before the reviews."))),
    # 2) 신호 -> 시점 -> 대응
    layout_columns(col_widths = c(4, 4, 4),
      d1_key("magnifying-glass-chart", "1. Signal (Data 2)", "Is the spike unusual?",
             sprintf("STL remainder: toilet paper in spring 2020 was %dx its biggest surprise in any other year; cups were not special.",
                     d2_x("TOILET_PAPER"))),
      d1_key("calendar-days", "2. Timing (Data 1)", "When do complaints come?",
             "Hobby goods: right away (puzzles 25% -> 36% negative). Stockpile goods: 5-16 weeks later (toilet paper 33% -> 46%)."),
      d1_key("people-carry-box", "3. Action", "Who prepares, and when",
             "Quality team now for hobby goods; supply and delivery team for the following months for stockpile goods.")),
    # 2-1) Data 1 과 Data 2 는 시계열을 어떻게 다르게 봤나 (d2_row 는 R/tab_data2.R)
    card(class = "mt-2", card_header("How Data 1 and Data 2 read time differently"),
      card_body(tags$table(class = "table mb-0",
        tags$thead(tags$tr(tags$th(""), tags$th("Data 1 (reviews)"), tags$th(class = "accent-text", "Data 2 (searches)"))),
        tags$tbody(
          d2_row("Series", "Weekly share of negative reviews, 2018-2021", "Monthly Google searches, 2016-2025"),
          d2_row("Role of Google Trends", "Only a calendar: when did the spike start?", "The thing we analyse"),
          d2_row("How seasons are removed", "Seasonal difference: 2020 minus the same weeks of 2019", "STL: estimate the season and take it out"),
          d2_row("What we look at", "Before / during / after the spike, tested", "The remainder: how big was the surprise?"),
          d2_row("Question", "What happened AFTER the spike?", "Was the spike itself unusual?")))))
    ),
    # ---- 밑줄 탭 2: Toy (따로 분리) ----
    nav_panel("Toy: Plan for a spike",
    tab_intro("Your product's searches just jumped. What should you prepare, and when?",
              "A toy, not a forecast: it replays what happened to our six products in 2020."),
        layout_columns(col_widths = c(4, 8),
          card(card_header("Your product"),
            radioButtons("insight_plan_type", "1. How do people use it?",
                         choices = c("They stock up and store it (like toilet paper)" = "Stockpile",
                                     "They use it for hours at home (like puzzles)" = "Stay-home hobby",
                                     "Neither, an everyday item (like cups)" = "Steady"),
                         selected = "Stockpile"),
            sliderInput("insight_plan_z", info_label("2. How unusual is this week's search? (z)",
                        "Same scale as the clue chart: cups reached 2, puzzles 7, toilet paper 53 in spring 2020."),
                        min = 0, max = 60, value = 20, step = 1),
            radioButtons("insight_plan_usual", info_label("3. Does it often jump anyway?",
                         "Seasons or fashion trends. In 10 years of Google Trends, toilet paper and wipes never jumped like 2020, while cups jumped more in a later fashion trend."),
                         choices = c("No, it is usually steady" = "no", "Yes, seasons or trends move it" = "yes"), inline = FALSE),
            dateInput("insight_plan_date", "Searches started jumping on", value = as.Date("2020-03-15")),
            actionButton("insight_plan_go", "Make my plan", icon = icon("clipboard-list"), class = "btn-primary")),
          div(
            uiOutput("insight_plan_strip"),
            plot_card("Expected rise in negative reviews after the jump (based on 2020)",
                      plotOutput("insight_plan_plot", height = 300),
                      footer = "Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). Values = average change vs one year earlier."),
            card(card_header("Your checklist"), card_body(uiOutput("insight_plan_list"))))
        ),
        # 믿을 만한가: 근거와 한계를 짧게
        card(class = "muted-accent", card_body(p(class = "small mb-0",
          strong("How far can you trust it? "),
          "The numbers are averages of 2 products per group in one event (spring 2020). Good for showing the pattern; not tested on other products or other shocks.")))
    )
   )
  )
}

insight_server <- function(input, output, session) {
  is_dark <- reactive(isTRUE(input$dark_mode == "dark"))
  # ---- Toy: Plan for a spike (Data 1 에서 옮겨 옴) ----
  # 그룹별 구간 평균 변화(2020 - 2019, %p): 노트북 13 결과 eot_phases.csv
  plan_means <- d1_phases |>
    mutate(group = c(scarcity = "Stockpile", home_hobby = "Stay-home hobby", steady = "Steady")[group]) |>
    group_by(group, phase) |> summarise(diff = 100 * mean(diff), .groups = "drop")
  plan_weeks <- data.frame(phase = c("pre8", "spike4", "post5_16", "post17_30"),
                           from = c(-8, 0, 4, 16), to = c(0, 4, 16, 30))
  plan <- eventReactive(input$insight_plan_go, {
    list(type = input$insight_plan_type, z = input$insight_plan_z,
         usual = input$insight_plan_usual, date = input$insight_plan_date)
  }, ignoreNULL = FALSE)
  # 경보 수준: z 가 3 미만이면 지켜보기, 평소에도 자주 튀는 상품이면 확인, 아니면 진짜 경보
  plan_level <- reactive({
    x <- plan()
    if (x$z < 3) "Watch" else if (x$usual == "yes") "Check" else "Act"
  })
  output$insight_plan_strip <- renderUI({
    x <- plan(); lv <- plan_level()
    msg <- switch(lv,
      Watch = "Small jump (z below 3, like cups in 2020). Keep an eye on reviews.",
      Check = "Big jump, but this product often jumps with seasons or trends. Check it is not the usual pattern first.",
      Act   = "Big jump in a usually steady product: a real warning, like toilet paper in 2020.")
    result_strip("Signal", c(Watch = "Watch", Check = "Check first", Act = "Act now")[[lv]], msg, ok = lv == "Act")
  })
  output$insight_plan_plot <- renderPlot({
    x <- plan()
    d <- plan_means |> inner_join(plan_weeks, by = "phase") |>
      filter(group %in% c(x$type, "Steady")) |>
      mutate(mine = group == x$type,
             d_from = x$date + 7 * from, d_to = x$date + 7 * to)
    ink <- if (is_dark()) "#E5E5E5" else "#222222"
    lab <- d |> filter(mine)
    ggplot(d) +
      geom_hline(yintercept = 0, color = "#888888") +
      geom_vline(xintercept = x$date, linetype = "dashed", color = "#FF9900") +
      geom_segment(aes(x = d_from, xend = d_to, y = diff, yend = diff, color = mine), linewidth = 3) +
      geom_text(data = lab, aes(x = d_from + (d_to - d_from) / 2, y = diff, label = sprintf("%+.0f pts", diff)),
                vjust = -1, size = 5, color = ink) +
      annotate("text", x = x$date, y = Inf, label = "searches jump", vjust = 1.5, hjust = -.05, color = "#FF9900", size = 4.5) +
      scale_color_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_y_continuous(expand = expansion(mult = c(.1, .3))) +
      scale_x_date(date_labels = "%b %d") +
      labs(x = NULL, y = "Negative reviews (pts vs last year)") +
      d1_theme(is_dark())
  }, bg = "transparent")
  output$insight_plan_list <- renderUI({
    x <- plan()
    rng <- function(a, b) paste(format(x$date + 7 * a, "%b %d"), "-", format(x$date + 7 * b, "%b %d"))
    item <- function(when, who, what) div(class = "d1-plan-item", span(class = "when", when), strong(paste0(who, ": ")), what)
    items <- switch(x$type,
      "Stockpile" = list(
        item(paste("Now,", rng(0, 4)), "Supply", "secure 1-4 months of stock with suppliers and delivery partners."),
        item(paste("Now,", rng(0, 4)), "Quality", "check substitute brands before listing them (they got 78% negative reviews in 2020)."),
        item(rng(4, 16), "Delivery", "the complaint peak: out of stock, late parcels. Show honest delivery dates."),
        item(rng(4, 16), "Reviews", "watch for 'out of stock', 'shipping', 'not the brand I ordered'.")),
      "Stay-home hobby" = list(
        item(paste("Now,", rng(0, 4)), "Quality", "the complaint peak starts now: check every batch for missing or broken parts before shipping."),
        item(paste("Now,", rng(0, 4)), "Reviews", "watch for 'missing', 'broken', 'cheap'."),
        item(rng(4, 30), "Quality", "keep the checks: negativity stayed above last year for months.")),
      "Steady" = list(
        item(rng(0, 16), "Reviews", "no special action; everyone got slightly more negative in 2020 (a few points).")))
    tagList(
      if (plan_level() != "Act") p(class = "small text-body-secondary",
        if (plan_level() == "Watch") "Weak signal: treat this as a watch list for now." else "Confirm the jump is unusual before acting."),
      items)
  })
}
