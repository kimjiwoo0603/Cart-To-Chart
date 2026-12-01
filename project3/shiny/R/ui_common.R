# ============================================================
# ui_common.R  (담당: 김지우 - 공통 디자인)
# ------------------------------------------------------------
# 모든 탭이 같이 쓰는 디자인 재료를 모아 둔 파일.
#   ctc_theme      앱 전체 색·글꼴 (bslib 테마)
#   tab_intro()    탭 맨 위 "질문 + 한 줄 답" 카드
#   info_label()   입력 이름 옆 ⓘ 표시 + 마우스 올리면 설명(tooltip)
#   plot_card()    그래프 하나를 카드로 감싸기 (전체화면 버튼 포함)
#   terms_box()    접었다 펴는 용어 설명(accordion)
# bslib 는 shiny 를 설치하면 같이 설치되는 패키지라 따로 설치할 필요 없음.
# ============================================================

library(bslib)

# ---- 1. 테마 -------------------------------------------------
# primary = 버튼·강조색(오렌지), secondary = 네이비. 상단바 색은 아래 CSS 규칙에서 지정.
# 글꼴은 Google Fonts 의 Inter 를 링크로만 불러온다(local = FALSE: 서버에 내려받지 않음).
ctc_theme <- bs_theme(
  version   = 5,
  primary   = "#FF9900",
  secondary = "#232F3E",
  base_font    = font_collection(font_google("Inter", local = FALSE), "system-ui", "sans-serif"),
  heading_font = font_collection(font_google("Inter", local = FALSE), "system-ui", "sans-serif"),
  "border-radius" = "0.6rem"
) |>
  # 밝은 모드 = 연한 회색 배경, 다크 모드 = 짙은 네이비 배경 + 오렌지 포인트
  bs_add_rules("
    [data-bs-theme='light'] body { background-color: #F5F5F3; }
    :root { --bslib-navbar-default-bg: #232F3E; --bslib-navbar-inverse-bg: #232F3E; }
    [data-bs-theme] .navbar.navbar-default, [data-bs-theme] .navbar { background-color: #232F3E !important; }
    .navbar .navbar-brand { color: #FFFFFF !important; font-weight: 700; letter-spacing: .02em; }
    .navbar .nav-link { color: rgba(255,255,255,.75) !important; }
    .navbar .nav-link:hover, .navbar .nav-link.active, .navbar .nav-link.show { color: #FF9900 !important; }
    .navbar bslib-input-dark-mode { --text-1: #FFFFFF; color: #FFFFFF; }
    .navbar .navbar-brand .brand-accent { color: #FF9900; }
    .tab-intro { border-left: 5px solid #FF9900; }
    .hero { background: linear-gradient(120deg, #232F3E 0%, #2F4157 100%); color: #FFFFFF; }
    .hero h2 { font-weight: 800; }
    .hero .lead { color: rgba(255,255,255,.8); }
    .hero-stat .num { font-size: 1.9rem; font-weight: 700; color: #FF9900; line-height: 1.1; }
    .hero-stat { color: rgba(255,255,255,.8); font-size: .9rem; }
    .shoe-tile { text-align: center; font-size: .85rem; }
    .shoe-tile img { width: 100%; max-width: 140px; border-radius: .5rem; background: #FFFFFF; }
    .tab-intro .intro-q { font-weight: 600; margin-bottom: 0; }
    .tab-intro .card-body { padding: .7rem 1rem; }
    .step-text { font-size: 1.05rem; line-height: 1.6; border-left: 3px solid #FF9900; padding-left: 1rem; }
    .btn-primary { color: #232F3E; font-weight: 600; }
    .shiny-notification { border-left: 5px solid #FF9900; }
    /* 다크 모드: 배경은 네이비 계열, 카드 제목과 사이드바 제목에 오렌지 포인트 */
    [data-bs-theme='dark'] body { background-color: #161D26; }
    [data-bs-theme='dark'] .card, [data-bs-theme='dark'] .bslib-sidebar-layout > .sidebar { background-color: #1F2A37; }
    [data-bs-theme='dark'] .bslib-value-box.default { background-color: #1F2A37 !important; }
    [data-bs-theme='dark'] .card-header, [data-bs-theme='dark'] .sidebar-title { color: #FF9900; }
    [data-bs-theme='dark'] .accordion-item, [data-bs-theme='dark'] .accordion-button { background-color: #1F2A37; }
    [data-bs-theme='dark'] .accordion-button:not(.collapsed) { color: #FF9900; background-color: rgba(255,153,0,.08); }
  ")

# ---- 카트 로고 (그림 파일 없이 SVG 도형으로 직접 그림) ----------
# 손잡이 + 바구니 + 바퀴 2개, 바구니 안에 막대그래프 3개 = "Cart To Chart"
# size: 높이(px). 색은 오렌지 테두리 + 막대는 글자색을 따라감(currentColor)
ctc_logo <- function(size = 28) {
  tags$svg(viewBox = "0 0 64 48", height = size, width = size * 64 / 48,
    style = "vertical-align: middle; margin-right: .45rem;",
    tags$path(d = "M2 6 H10 L17 32 H52", fill = "none", stroke = "#FF9900",
              `stroke-width` = 4, `stroke-linecap` = "round", `stroke-linejoin` = "round"),
    tags$path(d = "M12 12 H58 L52 28 H16 Z", fill = "none", stroke = "#FF9900",
              `stroke-width` = 4, `stroke-linejoin` = "round"),
    tags$rect(x = 22, y = 20, width = 6, height = 8,  fill = "currentColor"),
    tags$rect(x = 32, y = 14, width = 6, height = 14, fill = "currentColor"),
    tags$rect(x = 42, y = 17, width = 6, height = 11, fill = "currentColor"),
    tags$circle(cx = 22, cy = 41, r = 4, fill = "#FF9900"),
    tags$circle(cx = 47, cy = 41, r = 4, fill = "#FF9900")
  )
}

# 상단바 왼쪽 제목: 카트 로고 + Cart To Chart (Chart 만 오렌지)
ctc_title <- tags$span(ctc_logo(26), "Cart To ", tags$span(class = "brand-accent", "Chart"))

# ---- 2. 탭 맨 위 소개 카드 ------------------------------------
# question: 이 탭이 묻는 질문 / answer: 한 줄 결론(정해지기 전이면 비워도 됨)
tab_intro <- function(question, answer = NULL) {
  card(class = "tab-intro",
    card_body(
      p(class = "intro-q", question),
      if (!is.null(answer)) p(class = "text-body-secondary mb-0 mt-1", answer)
    )
  )
}

# ---- 3. 입력 이름 + ⓘ 설명 -------------------------------------
# 예) sliderInput("search_K", info_label("Number of PCs (K)", "설명"), ...)
info_label <- function(label, help) {
  tooltip(span(label, icon("circle-info", class = "text-body-secondary")), help)
}

# ---- 4. 그래프 카드 ------------------------------------------
# full_screen = TRUE 이면 카드 오른쪽 아래에 확대 버튼이 생긴다 (시연 때 크게 보기)
plot_card <- function(title, ..., footer = NULL) {
  card(full_screen = TRUE,
    card_header(title),
    card_body(...),
    if (!is.null(footer)) card_footer(footer)
  )
}

# ---- 5. 용어 설명 (접었다 펴기) ---------------------------------
# terms: c("용어" = "설명", ...) 형태. 처음에는 모두 접혀 있다.
terms_box <- function(terms, title = "Key terms") {
  card(
    card_header(title),
    # 용어마다 패널 하나씩 만든 뒤 do.call 로 accordion() 에 한꺼번에 넣는다
    do.call(accordion, c(list(open = FALSE),
      unname(Map(function(t, d) accordion_panel(t, p(d)), names(terms), terms))))
  )
}

# ---- 6. 단계 이동 버튼 ([Previous] / [Next]) -------------------
# navset 의 id, 단계 제목들, 이전/다음 버튼 id 를 받아서
# 버튼을 누르면 앞/뒤 단계로 nav_select() 한다. (Explain PCA 에서 사용)
step_nav_server <- function(input, nav_id, steps, prev_id, next_id) {
  move <- function(by) {
    now <- match(input[[nav_id]], steps)
    if (is.na(now)) now <- 1
    nav_select(nav_id, steps[min(max(now + by, 1), length(steps))])
  }
  observeEvent(input[[prev_id]], move(-1))
  observeEvent(input[[next_id]], move(+1))
}
