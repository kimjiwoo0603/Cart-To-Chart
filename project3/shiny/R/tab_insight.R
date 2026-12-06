# ============================================================
# tab_insight.R  (담당: 김지우)  - Insight 탭: Data 1 + Data 2 를 합친 최종 인사이트 (메뉴 이름 Insight)
# ------------------------------------------------------------
# 1) 최종 인사이트 한 문장 (큰 글씨)
# 2) 시점(Data 1) -> 신호(Data 2) -> 대응 3칸 (ins_cards, Home 에도 씀) + Data 1 vs Data 2 시계열 방법 비교 표
# 3) 토이 Plan for a spike (밑줄 탭으로 분리): 상품 정보를 넣으면 언제 누가 무엇을 대비할지
#    숫자는 2020년 실제 결과(eot_phases.csv 그룹 평균)를 그대로 씀. 예측 모델이 아니라 경험칙
#    버튼을 눌렀을 때만 계산 (eventReactive)
# Data 1(R/tab_data1.R)의 d1_phases, d1_theme, d1_key 와 Data 2(R/tab_data2.R)의 d2_x 를 씀
# input/output ID는 모두 insight_ 로 시작
#
# [처음 읽는 사람을 위한 안내]
# 이 탭 = Data 1(언제, 무엇에 불만) + Data 2(얼마나 이례적인 급증) 를 합친 결론과 토이
#
# 밑줄 탭 2개
#   Final insight          큰 결론 문장 + 3칸 카드 (Home 에도 같은 ins_cards 를 씀)
#   Toy: Plan for a spike  상품 종류, 검색이 평소보다 얼마나 높은지(쉬운 말 3단계, 안에서는 z), 날짜를 넣고 [Make my plan]
#                          -> 먼저 할 일(Supply / Quality / Keep watching / Neither) + 날짜별 체크리스트
#
# 토이 규칙 (insight_server 의 output$insight_plan_first, 확인 표는 plan_job / plan_check)
#   z < 3 (평소 수준)                         -> Keep watching (아직 이례적 급증 아님)
#   급증 4주 동안 평소 상품보다 5점 이상 더 오름   -> Quality (품질부터 확인: 취미 상품)
#   5~16주 뒤에 5점 이상 더 오름                -> Supply (재고, 배송 준비: 사재기 상품)
#   둘 다 아니면                               -> Neither
#   숫자는 2020년 실제 결과(data/eot_phases.csv). 예측 모델이 아니라 경험칙.
#   "How is the first job decided?" 칸의 표 = 한 상품을 빼고 같은 그룹 상품으로만 판단해도 같은지 확인 (4개 중 4개 같음)
#
# eventReactive: [Make my plan] 을 눌렀을 때만 계산 (입력을 바꿀 때마다 계산하지 않음)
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

# 3칸 카드: Data 1 -> Data 2 -> Insight 순서 (메뉴 순서와 같게)
# go = TRUE 이면 (Home) 칸마다 그 탭으로 가는 버튼을 붙임. 버튼 id 는 tab_home.R 의 home_server 에서 받음
ins_cards <- function(go = FALSE) {
  btn <- function(id, label) if (go) actionButton(id, label, icon = icon("arrow-right"), class = "btn-ghost mt-3")
  layout_columns(col_widths = c(4, 4, 4), class = "mt-3",
    div(class = "ins-card",
      div(class = "ins-head", icon("calendar-days"),
          span(span(class = "accent-text", "1. When complaints rise"), " (Data 1)")),
      div(class = "ins-q", "When do complaints come?"),
      div(class = "ins-row",
        div(
          div(class = "ins-pill-row", span(class = "ins-pill", "Hobby goods"), span("Right away (25% -> 36%)")),
          div(class = "ins-pill-row", span(class = "ins-pill", "Stockpile goods"), span("5-16 weeks later (33% -> 46%)"))),
        div(class = "ins-bigicon", icon("clock"))),
      btn("home_story_data1", "Data 1 · 553,604 reviews")),
    div(class = "ins-card",
      div(class = "ins-head", icon("magnifying-glass-chart"),
          span(span(class = "accent-text", "2. Search spike"), " (Data 2)")),
      div(class = "ins-q", "Is interest suddenly rising?"),
      div(class = "ins-row",
        div(class = "ins-small", sprintf("Toilet paper, spring 2020: %dx bigger than any other surprise in 11 years.", d2_x("TOILET_PAPER"))),
        ins_bars()),
      btn("home_story_data2", "Data 2 · 11 years of searches")),
    div(class = "ins-card",
      div(class = "ins-head", icon("people-carry-box"),
          span(span(class = "accent-text", "3. What to do"), " (Insight)")),
      div(class = "ins-q", "Be ready in advance!"),
      div(class = "ins-row",
        div(
          div(class = "ins-check", icon("circle-check"), "Check product quality"),
          div(class = "ins-check", icon("circle-check"), "Secure stock"),
          div(class = "ins-check", icon("circle-check"), "Plan delivery schedule")),
        div(class = "ins-bigicon", icon("box-open"))),
      btn("home_go_insight", "Insight · plan for a spike")))
}

insight_ui <- function() {
  nav_panel("Insight", value = "insight",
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
      # 2) 3칸: 불만 시점(Data 1) -> 검색 급증(Data 2) -> 할 일 (Home 에도 같은 3칸)
      ins_cards(),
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
              d2_row("Series", "Weekly share of negative reviews, 2018-2021", "Monthly averages of weekly Google searches, 2015-2025"),
              d2_row("Role of Google Trends", "Only a calendar: when did the spike start?", "The thing we analyse"),
              d2_row("How seasons are removed", "Seasonal difference: 2020 minus the same weeks of 2019", "STL: estimate the season and take it out"),
              d2_row("What we look at", "Before / during / after the spike, tested", "The remainder: how big was the surprise?"),
              d2_row("Question", "What happened AFTER the spike?", "Was the spike itself unusual?")))))
    ),
    # ---- 밑줄 탭 2: Toy (따로 분리) ----
    # 2026-12-03 지우 피드백: Signal/Act now 대신 "먼저 할 일: Supply / Quality" 판단,
    #   번호 단계 입력, 판단(상태)과 근거 분리, 주의 카드, 체크리스트 정렬, 그래프 강조, 주황 버튼, 기준일 2026-12-08
    nav_panel("Toy: Plan for a spike",
      div(class = "toy-title",
        h2("Searches just jumped? ", span(class = "accent-text", "Know what to do first.")),
        p(class = "text-body-secondary mb-0", "A toy that replays what happened to our six products in 2020.")),
      layout_columns(col_widths = c(4, 8),
        card(class = "plan-form", card_header("Your product"),
          # 번호 단계: 1 -> 2 -> 3 -> 4, 단계 사이 간격을 넓게 (CSS .plan-step)
          div(class = "plan-step", span(class = "plan-no", "1"),
            radioButtons("insight_plan_type", "How do people use it?",
                         choices = c("They stock up and store it (like toilet paper)" = "Stockpile",
                                     "They use it for hours at home (like puzzles)" = "Stay-home hobby",
                                     "Neither, an everyday item (like cups)" = "Steady"),
                         selected = "Stockpile")),
          div(class = "plan-step", span(class = "plan-no", "2"),
            # 숫자(z) 대신 쉬운 말 3단계 (2026-12-04 지우: 소비자는 z 를 모름). 안에서는 2020년 실제 z 로 바꿔 씀
            #   평소 수준 = 컵(z 2) / 눈에 띄게 높음 = 퍼즐(z 7) / 처음 보는 수준 = 휴지(z 53). 규칙은 그대로 z >= 3
            radioButtons("insight_plan_level", info_label("How high are this week's searches?",
                         "Compare this week's Google searches with the same weeks of past years (Google Trends is free)."),
                         choices = c("About the same as usual (like cups in 2020)" = "2",
                                     "Clearly higher than usual (like puzzles in 2020)" = "7",
                                     "Never seen before (like toilet paper in 2020)" = "53"),
                         selected = "53")),
          div(class = "plan-step", span(class = "plan-no", "3"),
            radioButtons("insight_plan_usual", info_label("Does it often jump anyway?",
                         "Seasons or fashion trends. In 11 years of Google Trends, toilet paper and wipes never jumped like 2020, while cups jumped more in a later fashion trend."),
                         choices = c("No, it is usually steady" = "no", "Yes, seasons or trends move it" = "yes"))),
          div(class = "plan-step", span(class = "plan-no", "4"),
            dateInput("insight_plan_date", "Searches started jumping on", value = as.Date("2026-12-08"))),
          actionButton("insight_plan_go", "Make my plan", icon = icon("clipboard-list"), class = "btn-accent w-100")),
        # 오른쪽: [먼저 할 일 | 주의 카드] -> 체크리스트 -> 그래프(접어 둠)
        div(
          layout_columns(col_widths = c(7, 5),
            uiOutput("insight_plan_first"),
            uiOutput("insight_plan_alert")),
          # 먼저 할 일이 어떻게 정해지는지 (규칙 + 한 상품 빼고 확인), 접어 둠
          accordion(open = FALSE, class = "mb-3",
            accordion_panel("How is the first job decided? (rules + a check)", icon = icon("list-check"),
              # 먼저 할 일이 정해지는 순서 (흐름도). 지금 입력이 지나가는 길만 주황으로 (output$insight_plan_flow)
              p(class = "mb-2", "Your product goes down the questions until it reaches a job. ",
                span(class = "accent-text", "Orange = the path for your inputs."),
                " Numbers = extra rise in negative reviews compared with everyday goods (blankets, cups) in 2020."),
              why_title("How is the first job decided?"),
              uiOutput("insight_plan_flow"),
              p(strong("Check: leave one product out. "),
                "Each product is judged only by the other product in its group. Does that give the same first job as its own numbers?"),
              uiOutput("insight_plan_check_sum"),
              tableOutput("insight_plan_check"),
              p(class = "small text-body-secondary mb-0",
                "Extra rise = 2020 minus the same weeks of 2019, minus the same change for everyday goods (pts). ",
                "Only 2 products per group and one event, so this shows the rule is consistent, not that it predicts other products."))),
          card(class = "accent", card_header("Your checklist (tick what is done)"), card_body(uiOutput("insight_plan_list"))),
          accordion(open = FALSE, class = "mb-3",
            accordion_panel("Why these dates? Negative reviews after the jump in 2020", icon = icon("chart-line"),
              why_title("Why these dates? Negative reviews after the jump in 2020"),
              plotOutput("insight_plan_plot", height = 320),
              p(class = "small text-body-secondary mb-0",
                "Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). Shaded = the complaint peak. Values = average change vs one year earlier."))))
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
    list(type = input$insight_plan_type, z = as.numeric(input$insight_plan_level),
         usual = input$insight_plan_usual, date = input$insight_plan_date)
  }, ignoreNULL = FALSE)
  # 내 상품 종류에서 부정 리뷰가 가장 많이 늘었던 기간 (급증 전 8주는 제외) = 불만 최고점
  plan_peak <- reactive({
    x <- plan()
    m <- plan_means |> inner_join(plan_weeks, by = "phase") |> filter(group == x$type, phase != "pre8")
    m[which.max(m$diff), ]
  })
  # 먼저 할 일 판단 (상태) + 근거 (2020년 결과). 2026-12-03 지우 피드백: Signal/Act now 대신
  #   검색이 작게 튐(z < 3) -> 지켜보기 / 비축 상품 -> Supply / 집콕 취미 상품 -> Quality / 생활용품 -> 특별히 없음
  output$insight_plan_first <- renderUI({
    x <- plan()
    f <- if (x$z < 3) list("Keep watching", "No rush yet",
           c("Searches are about the same as usual, like cups in 2020.",
             "Check again next week before buying extra stock or adding checks."))
      else switch(x$type,
        "Stockpile" = list("Supply", "Secure stock first",
          c("Stockpile goods: negative reviews rose 1-4 months after the jump in 2020 (33% -> 46%).",
            "The complaints were about out of stock, late parcels and substitute brands, and stock takes time to arrange.")),
        "Stay-home hobby" = list("Quality", "Check quality first",
          c("Hobby goods: negative reviews rose right away in 2020 (25% -> 36%).",
            "The complaints were about missing or broken parts, so check each batch before it ships.")),
        "Steady" = list("Neither", "No special action",
          c("Everyday goods got only a few points more negative in 2020.")))
    why <- f[[3]]
    if (x$z >= 3 && x$usual == "yes" && x$type != "Steady")
      why <- c(why, "This product often jumps with seasons or trends: first confirm this jump is bigger than usual (Data 2).")
    div(class = "plan-first",
      div(class = "pf-label", "YOUR FIRST JOB"),
      div(class = "pf-job", f[[1]]),
      div(class = "pf-head", f[[2]]),
      div(class = "pf-why", strong("Why: "), tags$ul(lapply(why, tags$li))))
  })
  output$insight_plan_plot <- renderPlot({
    x <- plan()
    d <- plan_means |> inner_join(plan_weeks, by = "phase") |>
      filter(group %in% c(x$type, "Steady")) |>
      mutate(mine = group == x$type,
             d_from = x$date + 7 * from, d_to = x$date + 7 * to)
    ink <- if (is_dark()) "#E5E5E5" else "#222222"
    lab <- d |> filter(mine)
    pk <- plan_peak()                               # 불만 최고점 구간을 옅은 주황으로 칠하고 이름 붙임
    pk_from <- x$date + 7 * pk$from; pk_to <- x$date + 7 * pk$to
    ggplot(d) +
      annotate("rect", xmin = pk_from, xmax = pk_to, ymin = -Inf, ymax = Inf, fill = "#FF9900", alpha = .12) +
      annotate("text", x = pk_from + (pk_to - pk_from) / 2, y = -Inf, label = "complaint peak", vjust = -.8,
               color = "#FF9900", size = 5, fontface = "bold") +
      geom_hline(yintercept = 0, color = "#888888") +
      geom_vline(xintercept = x$date, linetype = "dashed", color = "#FF9900") +
      geom_segment(aes(x = d_from, xend = d_to, y = diff, yend = diff, color = mine), linewidth = 3) +
      geom_text(data = lab, aes(x = d_from + (d_to - d_from) / 2, y = diff, label = sprintf("%+.0f pts", diff)),
                vjust = -1, size = 5, color = ink) +
      annotate("text", x = x$date, y = Inf, label = "searches jump", vjust = 1.5, hjust = -.05, color = "#FF9900", size = 4.5) +
      scale_color_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_y_continuous(expand = expansion(mult = c(.1, .3))) +
      scale_x_date(date_labels = "%b %d") +
      labs(x = "Date (weeks after searches jump)", y = "Negative reviews\n(pts vs last year)") +
      d1_theme(is_dark()) +
      theme(axis.title = element_text(size = 15, face = "bold", color = ink),
            axis.text = element_text(size = 13, color = ink))
  }, bg = "transparent")
  # 먼저 할 일 흐름도: 질문 4개를 위에서 아래로, 지금 입력이 지나가는 길만 .on (주황)
  #   1. 검색이 평소보다 확실히 높은가 (z >= 3)?  아니면 Keep watching
  #   2. 생활용품(Steady)?  맞으면 Neither
  #   3. 급증 4주 동안 평소 상품보다 +5 pts 이상?  맞으면 Quality
  #   4. 5~16주 뒤 +5 pts 이상?  맞으면 Supply, 아니면 Unclassified
  #   그다음 모든 결과가 Data 2 확인(자주 튀는 상품일 때만) -> 한 상품 빼고 확인 -> 최종 할 일
  output$insight_plan_flow <- renderUI({
    x <- plan()
    extra <- function(ph) {                          # 내 상품 종류가 평소 상품보다 더 오른 정도 (pts)
      m <- plan_means
      m$diff[m$group == x$type & m$phase == ph] - m$diff[m$group == "Steady" & m$phase == ph]
    }
    s4 <- extra("spike4"); p5 <- extra("post5_16")
    q1 <- x$z >= 3
    q2 <- x$type == "Steady"
    q3 <- s4 >= 5
    q4 <- p5 >= 5
    # 지나간 질문 / 도착한 결과
    v <- c(TRUE, q1, q1 && !q2, q1 && !q2 && !q3)
    job <- if (!q1) "Keep watching" else if (q2) "Neither" else if (q3) "Quality" else if (q4) "Supply" else "Unclassified"
    on <- function(cond) if (isTRUE(cond)) "on" else ""
    pts <- function(v) sprintf("your kind: %+.1f pts", v)
    row <- function(no, q, sub, visited, side, res, reached) div(class = "fl-row",
      div(class = paste("fl-q", on(visited)), span(class = "fl-no", no), q,
          if (!is.null(sub) && visited) span(class = "fl-sub", sub)),
      div(class = paste("fl-lab", on(reached)), side),
      div(class = paste("fl-res", on(reached)), res))
    down <- function(lab, cond) div(class = paste("fl-down", on(cond)), lab)
    tagList(
      row("1", "Searches clearly higher than usual?", "clearly higher = z \u2265 3 in the Data 1 clue chart", v[1], "No \u2192", "Keep watching", !q1),
      down("Yes \u2193", v[2]),
      row("2", "Everyday good?", NULL, v[2], "Yes \u2192", "Neither", v[2] && q2),
      down("No \u2193", v[3]),
      row("3", "Negative reviews +5 pts during the 4-week jump?", pts(s4), v[3], "Yes \u2192", "Quality", v[3] && q3),
      down("No \u2193", v[4]),
      div(class = "fl-row",
        div(class = paste("fl-q", on(v[4])), span(class = "fl-no", "4"), "+5 pts 5-16 weeks after?",
            if (v[4]) span(class = "fl-sub", pts(p5))),
        div(div(class = paste("fl-lab", on(v[4] && q4)), "Yes \u2192"), div(class = paste("fl-lab mt-2", on(v[4] && !q4)), "No \u2192")),
        div(div(class = paste("fl-res", on(v[4] && q4)), "Supply"), div(class = paste("fl-res mt-2", on(v[4] && !q4)), "Unclassified"))),
      div(class = "fl-after",
        div(class = paste("fl-step", on(x$usual == "yes" && job %in% c("Quality", "Supply"))),
            strong("Data 2: check usual variation"),
            span(class = "fl-sub", if (x$usual == "yes") "often jumps: confirm this jump is bigger than usual" else "usually steady: nothing to check")),
        span(class = "fl-arr", "\u2192"),
        div(class = "fl-step on", strong("Leave-one-product-out check"),
            span(class = "fl-sub", sprintf("same job for %d of %d products", sum(plan_check$Same == "yes"), nrow(plan_check)))),
        span(class = "fl-arr", "\u2192"),
        div(class = "fl-step on fl-final", span(class = "fl-sub", "Final first job"), strong(job))))
  })

  # 한 상품 빼고 확인: 상품마다 '평소 상품(담요, 컵)보다 더 오른 정도'로 먼저 할 일을 정하고,
  # 같은 그룹의 다른 상품 하나만 보고 정한 것과 같은지 비교 (데이터가 고정이라 앱이 켜질 때 한 번만 계산)
  plan_job <- function(spike, post) if (spike >= 5) "Quality" else if (post >= 5) "Supply" else "Neither"
  plan_check <- local({
    d <- d1_phases |> filter(phase %in% c("spike4", "post5_16")) |>
      mutate(diff = 100 * diff) |> group_by(phase) |>
      mutate(extra = diff - mean(diff[group == "steady"])) |> ungroup() |>
      filter(group != "steady") |>
      group_by(product_type, group) |>                     # 상품마다 한 줄: 급증 중 / 5~16주 뒤
      summarise(spike4 = extra[phase == "spike4"], post5_16 = extra[phase == "post5_16"], .groups = "drop")
    d$own <- mapply(plan_job, d$spike4, d$post5_16)
    d$partner <- sapply(seq_len(nrow(d)), function(i) {
      o <- d[d$group == d$group[i] & d$product_type != d$product_type[i], ]
      plan_job(o$spike4, o$post5_16)
    })
    data.frame(Product = d1_names[d$product_type], Group = d1_group[d$product_type],
               `Extra rise during jump` = sprintf("%+.1f pts", d$spike4),
               `Extra rise 5-16 weeks after` = sprintf("%+.1f pts", d$post5_16),
               `First job (own numbers)` = d$own, `First job (other product only)` = d$partner,
               Same = ifelse(d$own == d$partner, "yes", "no"), check.names = FALSE)
  })
  output$insight_plan_check <- renderTable(plan_check, striped = FALSE)
  output$insight_plan_check_sum <- renderUI(p(strong(class = "accent-text",
    sprintf("Same first job for %d of %d products.", sum(plan_check$Same == "yes"), nrow(plan_check))),
    " Baking pan (+5.1 pts) is close to the 5-pt line."))

  # 주의 카드: 불만 최고점 숫자를 크게, 언제인지는 아래 작은 글
  output$insight_plan_alert <- renderUI({
    x <- plan(); top <- plan_peak()
    when <- paste(format(x$date + 7 * top$from, "%b %d"), "-", format(x$date + 7 * top$to, "%b %d, %Y"))
    weeks <- if (top$from == 0) "Right away, in the first 4 weeks" else sprintf("%d-%d weeks after the jump", top$from + 1, top$to)
    if (x$type == "Steady")
      div(class = "plan-warn calm",
        div(class = "pw-label", icon("circle-info"), "Negative reviews"),
        div(class = "pw-big", sprintf("+%.0f pts", top$diff)),
        div(class = "pw-sub", "Only a few points, like every product in 2020."))
    else
      div(class = "plan-warn",
        div(class = "pw-label", icon("triangle-exclamation"), "Watch out: negative reviews"),
        div(class = "pw-big", sprintf("+%.0f pts", top$diff)),
        div(class = "pw-sub", strong(weeks), br(), when),
        div(class = "pw-note", "vs the same weeks one year earlier"))
  })
  output$insight_plan_list <- renderUI({
    x <- plan()
    rng <- function(a, b) paste(format(x$date + 7 * a, "%b %d"), "-", format(x$date + 7 * b, "%b %d"))
    # 체크리스트 한 줄 = [체크박스] 날짜(주황) + 업무(굵게) / 아래 줄에 할 일 (체크박스 이름으로 씀)
    item <- function(when, who, what)
      div(class = "pc-text",
        div(span(class = "when", when), span(class = "pc-who", who)),
        div(class = "pc-what", paste0(toupper(substr(what, 1, 1)), substring(what, 2))))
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
      if (x$z < 3) p(class = "small text-body-secondary", "Weak signal: treat this as a watch list for now."),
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
