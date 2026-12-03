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

# ---- 그림 도우미 (SVG 도형으로 직접 그림, 그림 파일 없음) ----
# 배너 왼쪽: 점점 높아지는 막대 + 위로 꺾이는 선 + 끝에 빛나는 점 + 카트 로고
ins_hero_art <- function() {
  h <- c(30, 46, 62, 74, 92, 118)                       # 막대 높이 (오른쪽으로 갈수록 높게)
  x <- 40 + (seq_along(h) - 1) * 46
  pts <- data.frame(x = x + 14, y = 150 - h - 14)       # 선이 지나는 점 (막대 조금 위)
  pts$y[5:6] <- pts$y[5:6] - c(6, 14)                   # 끝에서 급하게 오름 = 급증
  tags$svg(viewBox = "0 -14 330 184", width = "100%", style = "max-height: 210px;",
    lapply(seq_along(h), function(i) tags$rect(x = x[i], y = 150 - h[i], width = 28, height = h[i], rx = 3,
                                               fill = if (i == length(h)) "#FF9900" else "#5A5148")),
    tags$polyline(points = paste(pts$x, pts$y, sep = ",", collapse = " "), fill = "none",
                  stroke = "#FF9900", `stroke-width` = 3.5, `stroke-linejoin` = "round"),
    lapply(seq_len(nrow(pts)), function(i) tags$circle(cx = pts$x[i], cy = pts$y[i], r = 4.5, fill = "#FF9900")),
    tags$circle(cx = pts$x[6], cy = pts$y[6], r = 11, fill = "#FF9900", opacity = .25),
    tags$line(x1 = 20, y1 = 151, x2 = 320, y2 = 151, stroke = "#777", `stroke-width` = 2))
}
# 1번 칸 작은 막대 (마지막이 튐)
ins_bars <- function() {
  h <- c(18, 24, 30, 62)
  tags$svg(viewBox = "0 0 90 70", width = 120, height = 93, class = "flex-none",
    lapply(seq_along(h), function(i) tags$rect(x = 4 + (i - 1) * 22, y = 68 - h[i], width = 15, height = h[i], rx = 2,
                                               fill = if (i == 4) "#FF9900" else "#5A5148")))
}
# How it works 한 단계: 동그라미 아이콘 + 제목 + 설명
ins_how_step <- function(icon_name, title, note) {
  div(class = "ins-step", div(class = "ins-circle", icon(icon_name)),
      div(class = "ins-step-t", title), div(class = "ins-step-n", note))
}

insight_ui <- function() {
  nav_panel("Data 1+2", value = "insight",
   navset_underline(id = "insight_nav",
    # ---- 밑줄 탭 1: Final insight ----
    nav_panel("Final insight",
      # 1) 큰 결론 배너: 왼쪽 그림(오르는 막대 + 선 + 카트 로고), 오른쪽 결론, 말풍선
      div(class = "ins-hero",
        div(class = "ins-art", ins_hero_art()),
        div(class = "ins-text",
          div(class = "ins-l1", "An unusual search spike is an"),
          div(class = "ins-l2", "early warning."),
          div(class = "ins-l3", "Check quality now. Prepare stock and delivery for the next ",
              span(class = "accent-text", "1-4 months."))),
        div(class = "ins-bubble", "Stay ahead of the next spike!")),
      # 2) 3칸: 검색 급증(Data 2) -> 불만 시점(Data 1) -> 할 일
      layout_columns(col_widths = c(4, 4, 4), class = "mt-3",
        div(class = "ins-card",
          div(class = "ins-head", icon("magnifying-glass-chart"),
              span(span(class = "accent-text", "1. Search spike"), " (Data 2)")),
          div(class = "ins-q", "Is interest suddenly rising?"),
          div(class = "ins-row",
            div(class = "ins-small", sprintf("Toilet paper, spring 2020: %dx bigger than any other surprise in 10 years.", d2_x("TOILET_PAPER"))),
            ins_bars())),
        div(class = "ins-card",
          div(class = "ins-head", icon("calendar-days"),
              span(span(class = "accent-text", "2. When complaints rise"), " (Data 1)")),
          div(class = "ins-q", "When do complaints come?"),
          div(class = "ins-row",
            div(
              div(class = "ins-pill-row", span(class = "ins-pill", "Hobby goods"), span("Right away (25% -> 36%)")),
              div(class = "ins-pill-row", span(class = "ins-pill", "Stockpile goods"), span("5-16 weeks later (33% -> 46%)"))),
            div(class = "ins-bigicon", icon("clock")))),
        div(class = "ins-card",
          div(class = "ins-head", icon("people-carry-box"),
              span(span(class = "accent-text", "3. What to do"), " (Action)")),
          div(class = "ins-q", "Be ready in advance!"),
          div(class = "ins-row",
            div(
              div(class = "ins-check", icon("circle-check"), "Check product quality"),
              div(class = "ins-check", icon("circle-check"), "Secure stock"),
              div(class = "ins-check", icon("circle-check"), "Plan delivery schedule")),
            div(class = "ins-bigicon", icon("box-open"))))),
      # 3) How it works: 3단계 + 말풍선
      div(class = "ins-how mt-3",
        div(class = "ins-how-title", icon("lightbulb"), "How it works"),
        div(class = "ins-how-row",
          ins_how_step("magnifying-glass", "Analyse search data", "Spot a jump that is not just the season (STL)"),
          div(class = "ins-arrow", icon("arrow-right")),
          ins_how_step("chart-line", "Know the timing", "Hobby goods now, stockpile goods 1-4 months later"),
          div(class = "ins-arrow", icon("arrow-right")),
          ins_how_step("bell", "Take action", "Prepare early, before reviews turn bad"),
          div(class = "ins-bubble ins-bubble-2", ctc_logo(40), "Turn search data into smarter decisions!"))),
      # 4) 방법 비교 표는 접어 둠 (정보량 줄이기)
      accordion(open = FALSE, class = "mt-3 mb-3",
        accordion_panel("How Data 1 and Data 2 read time differently (click to open)", icon = icon("table"),
          tags$table(class = "table mb-0",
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
          # 오른쪽 순서 (2026-12-03 지우 피드백): 신호 -> 주의 한 줄 -> 체크리스트(눌러서 체크) -> 그래프(접어 둠)
          div(
            uiOutput("insight_plan_strip"),
            uiOutput("insight_plan_alert"),
            card(class = "accent", card_header("Your checklist (tick what is done)"), card_body(uiOutput("insight_plan_list"))),
            accordion(open = FALSE, class = "mb-3",
              accordion_panel("Why these dates? Negative reviews after the jump in 2020", icon = icon("chart-line"),
                plotOutput("insight_plan_plot", height = 280),
                p(class = "small text-body-secondary mb-0",
                  "Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). Values = average change vs one year earlier."))))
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
  # 주의 한 줄: 내 상품 종류에서 부정 리뷰가 가장 많이 늘었던 기간 (급증 전 8주는 제외)
  output$insight_plan_alert <- renderUI({
    x <- plan()
    m <- plan_means |> inner_join(plan_weeks, by = "phase") |> filter(group == x$type, phase != "pre8")
    top <- m[which.max(m$diff), ]
    when <- paste(format(x$date + 7 * top$from, "%b %d"), "-", format(x$date + 7 * top$to, "%b %d"))
    weeks <- if (top$from == 0) "right away" else sprintf("%d-%d weeks after the jump", top$from + 1, top$to)
    if (x$type == "Steady")
      div(class = "plan-alert calm", "No special warning: everyday goods rose only a few points (+", round(top$diff), " pts) in 2020.")
    else
      div(class = "plan-alert", icon("triangle-exclamation"),
          # HTML 한 덩어리로 만들어 괄호 앞뒤에 빈칸이 생기지 않게 함
          span(HTML(sprintf('Watch for negative reviews <strong>%s</strong> (%s): about <span class="accent-text">+%.0f pts</span> vs last year.',
                            weeks, when, top$diff))))
  })
  output$insight_plan_list <- renderUI({
    x <- plan()
    rng <- function(a, b) paste(format(x$date + 7 * a, "%b %d"), "-", format(x$date + 7 * b, "%b %d"))
    # 체크리스트 한 줄 = 날짜 + 누가 + 무엇 (체크박스 이름으로 씀)
    item <- function(when, who, what) tagList(span(class = "when", when), strong(paste0(who, ": ")), what)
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
      # 눌러서 체크하는 목록 (계산에는 안 쓰고, 보는 사람이 할 일을 지워 나가는 용도)
      div(class = "plan-checks",
        checkboxGroupInput("insight_plan_done", NULL, choiceNames = items, choiceValues = seq_along(items), width = "100%")),
      uiOutput("insight_plan_count"))
  })
  output$insight_plan_count <- renderUI({
    n <- length(input$insight_plan_done)
    p(class = "small text-body-secondary mb-0", if (n == 0) "Tick each task when it is done." else sprintf("%d done", n))
  })
}
