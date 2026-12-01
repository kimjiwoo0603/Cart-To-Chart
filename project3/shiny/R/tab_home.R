# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) 왼쪽: 큰 제목 + 소개 + 핵심 숫자 4개
# 2) 오른쪽: 통로(aisle) 목록 4줄, 줄을 누르면 해당 탭으로 이동
# 3) 용어 설명 accordion
# input/output ID는 모두 home_ 으로 시작
# ============================================================

home_ui <- function(pca) {
  # 숫자는 앱을 켤 때 이미 계산된 값(pca.rds, weekly_reviews.csv)에서 바로 가져온다
  acc34 <- with(pca$k_accuracy, majority[K == 34 & method == "euclidean"])
  n_weeks <- length(unique(data1_reviews$week))

  # 통로(aisle) 한 줄: 번호 + 제목 + 질문 + 화살표. 줄 전체가 버튼(actionLink)
  aisle <- function(no, title, question, link_id) {
    actionLink(link_id, class = "aisle-row", label = tagList(
      span(class = "no", no),
      div(div(class = "ttl", title), div(class = "q", question)),
      span(class = "go", icon("arrow-right"))))
  }
  # 큰 숫자 + 짧은 오렌지 밑줄 + 설명
  stat <- function(value, label) div(class = "stat", div(class = "num", value), div(label))

  nav_panel("Home", value = "home",
    # 왼쪽: 큰 제목 + 소개 + 숫자 2x2 / 오른쪽: 통로 목록 (눌러서 이동)
    layout_columns(col_widths = c(7, 5), class = "my-4",
      div(
        ctc_logo(56),
        div(class = "home-title mt-3", "Cart To", br(), span(class = "accent-text", "Chart")),
        p(class = "lead mt-3", "What shoppers put in their carts, turned into charts:",
          "shoe photos summarised by PCA, and Amazon reviews before and during COVID-19."),
        layout_columns(col_widths = c(6, 6, 6, 6), class = "mt-4",
          stat(format(nrow(pca$meta), big.mark = ","), "shoe photos, 64 x 64 pixels"),
          stat("34", "PCs kept out of 4,096 pixels"),
          stat(paste0(round(100 * acc34, 1), "%"), "category accuracy (top-5 vote)"),
          stat(n_weeks, "weeks of Amazon reviews")
        )
      ),
      card(
        card_header("Aisles"),
        aisle("01", "PCA", "How can 34 numbers describe a shoe photo and find look-alikes?", "home_go_pca"),
        aisle("02", "Data 1", "How did Amazon reviews and ratings change when COVID-19 hit?", "home_go_data1"),
        aisle("03", "Data 2", "What can we learn from a dataset we had not used before?", "home_go_data2"),
        aisle("04", "AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai")
      )
    ),
    # 용어 설명 (안서연 수정): 짧은 설명 + 대표 수식 1개
    #   수식은 MathJax(LaTeX). withMathJax() 는 Explain PCA 탭(R/tab_explain.R)에 있고 페이지 전체에 적용됨
    #   R 문자열이라 LaTeX 의 \ 는 \\ 로 씀. 기호: x = 사진, x̄ = 평균 신발, v_j = j번째 PC 방향, λ_j = 그 분산
    terms_box(c(
      "PCA (principal component analysis)" = paste(
        "What is a principal component? A new axis along which the shoe photos differ the most.",
        "PCA swaps 4,096 pixels for a few such axes. Each PC is a weighted sum of the pixels:",
        "\\[ \\text{PC}_j = v_{1j} x_1 + v_{2j} x_2 + \\dots + v_{4096,j}\\, x_{4096} \\]"),
      "PC / eigenshoe" = paste(
        "The direction of one PC (an eigenvector), drawn as a 64 x 64 picture. It shows which pixels change together.",
        "\\[ S\\, v_j = \\lambda_j\\, v_j \\]"),
      "Score" = paste(
        "Where a photo sits on one PC. Each photo becomes K scores instead of 4,096 pixels.",
        "\\[ z_j = \\langle x - \\bar{x},\\, v_j \\rangle \\]"),
      "Weight (loading)" = paste(
        "How much one pixel counts in one PC (red = positive, blue = negative in an eigenshoe).",
        "The weights of one PC are scaled so their squares add up to 1:",
        "\\[ \\sum_{k=1}^{4096} v_{kj}^2 = 1 \\]"),
      "Variance explained" = paste(
        "The share of the shoe-to-shoe difference that one PC captures. PC1 explains the most.",
        "\\[ \\frac{\\lambda_j}{\\sum_k \\lambda_k} \\]"),
      "Reconstruction" = paste(
        "Rebuilding a photo from its first K scores. More PCs = closer to the original.",
        "\\[ \\hat{x} = \\bar{x} + \\sum_{j=1}^{K} z_j\\, v_j \\]"),
      "K" = paste(
        "How many PCs we keep. Small K = blurry summary, large K = more detail but also more noise. We use K = 34.",
        "\\[ x \\in \\mathbb{R}^{4096} \\;\\to\\; z \\in \\mathbb{R}^{K} \\]")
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
