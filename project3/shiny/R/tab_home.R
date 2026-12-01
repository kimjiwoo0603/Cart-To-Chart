# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) 배너: 로고 + 한 줄 소개 + 핵심 숫자 4개
# 2) 탭 안내 카드 4장: 질문 한 줄 + [Open] 버튼 -> 해당 탭으로 이동
# 3) 용어 설명 accordion
# input/output ID는 모두 home_ 으로 시작
# ============================================================

home_ui <- function(pca) {
  # 숫자는 앱을 켤 때 이미 계산된 값(pca.rds, weekly_reviews.csv)에서 바로 가져온다
  acc34 <- with(pca$k_accuracy, majority[K == 34 & method == "euclidean"])
  n_weeks <- length(unique(data1_reviews$week))

  # 탭 안내 카드 하나: 제목 + 질문 + 이동 버튼 (아이콘·장식 없이 단순하게)
  go_card <- function(title, question, button_id) {
    card(
      card_body(
        h5(title),
        p(class = "text-body-secondary", question),
        actionButton(button_id, paste("Open", title), class = "btn-primary btn-sm")
      )
    )
  }
  # 배너 안 숫자 하나 (큰 숫자 + 작은 설명)
  stat <- function(value, label) div(class = "hero-stat", div(class = "num", value), div(label))

  nav_panel("Home", value = "home",
    # 첫 화면 배너: 로고 + 팀 이름 + 한 줄 소개 + 핵심 숫자 4개
    card(class = "hero",
      card_body(
        div(class = "d-flex align-items-center gap-3",
          ctc_logo(64),
          div(h2(class = "mb-0", "Cart To ", span(style = "color:#FF9900;", "Chart")),
              p(class = "lead mb-0", "Shoe photos summarised by PCA, and Amazon reviews before and during COVID-19."))
        ),
        layout_columns(col_widths = c(3, 3, 3, 3), class = "mt-3",
          stat(format(nrow(pca$meta), big.mark = ","), "shoe photos (64 x 64)"),
          stat("34", "PCs kept out of 4,096 pixels"),
          stat(paste0(round(100 * acc34, 1), "%"), "category accuracy (top-5 vote)"),
          stat(n_weeks, "weeks of Amazon reviews")
        )
      )
    ),
    h5(class = "mt-2", "Where to start"),
    layout_columns(fill = FALSE, col_widths = c(3, 3, 3, 3),
      go_card("PCA", "How can 34 numbers describe a shoe photo and find look-alikes?", "home_go_pca"),
      go_card("Data 1", "How did weekly Amazon reviews and ratings change when COVID-19 hit?", "home_go_data1"),
      go_card("Data 2", "What can we learn from a dataset we had not used before?", "home_go_data2"),
      go_card("AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai")
    ),
    terms_box(c(
      "PCA (principal component analysis)" =
        "A way to summarise many correlated numbers (here 4,096 pixels) with a few new axes that keep most of the variation.",
      "PC / eigenshoe" =
        "One new axis. Drawn as a 64 x 64 picture, it shows which pixels move together; we call it an eigenshoe.",
      "Score" =
        "How much of one eigenshoe a photo contains. Each photo becomes K scores instead of 4,096 pixels.",
      "Weight (loading)" =
        "How much one pixel counts in one PC. Scores are weighted sums of pixels using these weights.",
      "K" =
        "How many PCs we keep. Small K = blurry summary, large K = more detail but also more noise."
    ))
  )
}

# 버튼을 누르면 page_navbar(id = "main_nav") 의 해당 탭으로 이동
# (탭 이름 = 각 tabPanel 의 제목. 제목을 바꾸면 여기도 같이 바꾸기)
home_server <- function(input, output, session) {
  observeEvent(input$home_go_pca, {
    nav_select("main_nav", "PCA"); nav_select("pca_nav", "Shoe Search")
  })
  observeEvent(input$home_go_data1, nav_select("main_nav", "Data 1"))
  observeEvent(input$home_go_data2, nav_select("main_nav", "Data 2"))
  observeEvent(input$home_go_ai,    nav_select("main_nav", "AI"))
}
