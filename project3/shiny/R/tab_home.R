# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) value_box 4개: 앱이 다루는 데이터를 숫자로 한눈에
#    (theme 을 안 준 상자는 카드 색을 따라가서 다크/밝은 모드에 맞게 바뀜)
# 2) 탭 안내 카드 4장: 질문 한 줄 + [Open] 버튼 -> 해당 탭으로 이동
# 3) 용어 설명 accordion
# input/output ID는 모두 home_ 으로 시작
# ============================================================

home_ui <- function(pca) {
  # 숫자는 앱을 켤 때 이미 계산된 값(pca.rds, weekly_reviews.csv)에서 바로 가져온다
  acc34 <- with(pca$k_accuracy, majority[K == 34 & method == "euclidean"])
  n_weeks <- length(unique(data1_reviews$week))

  # 탭 안내 카드 하나: 제목, 질문, 이동 버튼
  go_card <- function(title, question, button_id, icon_name) {
    card(
      card_header(icon(icon_name), title),
      card_body(p(question)),
      card_footer(actionButton(button_id, paste("Open", title), class = "btn-primary btn-sm"))
    )
  }

  nav_panel("Home", value = "home", icon = icon("house"),
    # 첫 화면 배너: 큰 카트 로고 + 팀 이름 + 한 줄 소개 + 통로(aisle) 표지판
    card(class = "hero",
      card_body(
        layout_columns(col_widths = c(3, 9),
          div(class = "text-center", ctc_logo(130)),
          div(
            h1("Cart To ", span(style = "color:#FF9900;", "Chart")),
            p(class = "lead", "From what people put in their carts to what the data shows:",
              "shoe photos summarised by PCA, and Amazon reviews before and during COVID-19."),
            span(class = "aisle", "Aisle 1  PCA"), span(class = "aisle", "Aisle 2  Data 1"),
            span(class = "aisle", "Aisle 3  Data 2"), span(class = "aisle", "Checkout  AI")
          )
        )
      )
    ),
    layout_columns(fill = FALSE, col_widths = c(3, 3, 3, 3),
      value_box("Shoe photos", format(nrow(pca$meta), big.mark = ","), showcase = icon("images"),
        p("64 x 64 grayscale catalogue"),
        theme = value_box_theme(bg = "#232F3E", fg = "#FFFFFF")),
      value_box("PCs we keep (K)", "34", showcase = icon("layer-group"),
        p("of 4,096 pixels")),
      value_box("Category accuracy", paste0(round(100 * acc34, 1), "%"), showcase = icon("bullseye"),
        p("leave-one-out, top-5 vote"),
        theme = value_box_theme(bg = "#FF9900", fg = "#232F3E")),
      value_box("Weeks of reviews", n_weeks, showcase = icon("cart-shopping"),
        p("Amazon, 6 product types"))
    ),
    layout_columns(fill = FALSE, col_widths = c(3, 3, 3, 3),
      go_card("PCA", "How can 34 numbers describe a 4,096-pixel shoe photo, and find look-alikes?", "home_go_pca", "shoe-prints"),
      go_card("Data 1", "When COVID-19 hit, how did weekly Amazon reviews and ratings change?", "home_go_data1", "chart-line"),
      go_card("Data 2", "What can we learn from a new dataset we had not used before?", "home_go_data2", "magnifying-glass-chart"),
      go_card("AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai", "receipt")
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
