# ============================================================
# app.R  (통합: 김지우)
# ------------------------------------------------------------
# 이 파일은 "조립"만 한다. 각 탭의 내용은 R/tab_*.R 에 있고,
# Shiny가 R/ 폴더의 파일을 자동으로 불러오므로 source() 는 필요 없다.
# 공통 디자인(색, 글꼴, 카드 모양)은 R/ui_common.R 에 있다.
#
# 실행: RStudio에서 이 파일을 열고 오른쪽 위 [Run App]
#       (작업 폴더 = project3/shiny, data/pca.rds 가 있어야 함)
# 규칙: app.R 안에 install.packages() 넣지 않기, 경로는 상대경로만
# ============================================================

library(shiny)
library(bslib)
library(magick)

# PCA는 build/build_pca.R 에서 미리 한 번만 계산해 저장해 둔 것을 읽기만 한다
# (앱이 켜질 때 1번. 사용자가 무엇을 눌러도 PCA를 다시 계산하지 않음)
pca <- load_pca("data/pca.rds")

# page_navbar: 상단바에 탭을 나열하는 bslib 페이지
#   navset_underline = PCA 탭 안의 밑줄 탭 (Shoe Search -> Explain PCA -> Our Shoes)
#   nav_spacer = 이후 항목을 오른쪽 끝으로 밀기
ui <- page_navbar(
  title = ctc_title,              # 앱 제목 = 팀 이름 Cart To Chart
  window_title = "Cart To Chart",
  id = "main_nav",                # Home의 버튼이 nav_select()로 탭을 바꿀 때 쓰는 이름
  theme = ctc_theme,              # R/ui_common.R
  fillable = FALSE,
  home_ui(pca),                   # 김지우     R/tab_home.R
  # PCA: 상단바 탭 하나 + 안에서 밑줄 탭으로 이동
  nav_panel("PCA",
    navset_underline(id = "pca_nav",
      search_ui(),                # 정세은     R/tab_search.R
      explain_ui(),               # 안서연     R/tab_explain.R
      ourshoes_ui()               # 김지우     R/tab_ourshoes.R
    )
  ),
  data1_ui(),                     # 김지우     R/tab_data1.R (리뷰 감정·불만 분석)
  data2_ui(),                     # 김다빈     R/tab_data2.R
  insight_ui(),                   # 김지우     R/tab_insight.R (Data 1 + Data 2 최종 인사이트 + Plan for a spike)
  ai_ui(),                        # 김지우     R/tab_ai.R
  nav_spacer(),
  nav_item(input_dark_mode(id = "dark_mode", mode = "dark"))   # 기본 = 다크 모드, 누르면 밝게
)

server <- function(input, output, session) {
  # 처음 접속하면 사용법 안내창을 한 번 띄운다 (닫기 버튼으로 닫음)
  showModal(modalDialog(
    title = tagList(ctc_logo(30), "Welcome to Cart To Chart"),
    tags$ol(
      tags$li("PCA: pick a shoe photo and see how 34 numbers find look-alike shoes."),
      tags$li("Data 1 / Data 2: Amazon reviews and 10 years of Google searches, and what we learned."),
      tags$li("Data 1+2: our final takeaway, plus a toy to plan for a search spike."),
      tags$li("Hover over the ", icon("circle-info"), " icons for short explanations.")
    ),
    easyClose = TRUE, footer = modalButton("Start")
  ))

  home_server(input, output, session)
  # Shoe Search에서 고른 사진과 K를 돌려받아 Explain PCA에 넘긴다
  selected <- search_server(input, output, session, pca)
  explain_server(input, output, session, pca, selected)
  # Explain PCA 의 [Previous]/[Next] 버튼 (R/ui_common.R)
  step_nav_server(input, "explain_steps",
    c("1. Average", "2. Score map", "3. Eigenshoes", "4. Scores", "5. Rebuild", "6. Why K = 34?"),
    "explain_prev", "explain_next")
  ourshoes_server(input, output, session, pca)
  data1_server(input, output, session)
  data2_server(input, output, session)
  insight_server(input, output, session)
  ai_server(input, output, session)
}

shinyApp(ui, server)
