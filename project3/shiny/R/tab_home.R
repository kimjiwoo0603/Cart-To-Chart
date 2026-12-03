# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) 왼쪽: 큰 제목 + 소개 + 핵심 숫자 4개
# 2) 오른쪽: 통로(aisle) 목록 5줄, 줄을 누르면 해당 탭으로 이동
# 3) 용어 설명 accordion
# input/output ID는 모두 home_ 으로 시작
# ============================================================

home_ui <- function(pca) {
  # 사진 수는 앱을 켤 때 이미 계산된 pca.rds 에서 바로 가져온다

  # 통로(aisle) 한 줄: 번호 + 제목 + 질문 + 바코드 + 화살표. 줄 전체가 버튼(actionLink)
  #   바코드에 마우스를 올리면 빨간 스캔선이 지나감 (ui_common.R 의 barcode() + CSS)
  #   tags: 질문 아래 작은 태그 (쓴 데이터, 의의 등). 없으면 생략
  aisle <- function(no, title, question, link_id, tags = NULL) {
    actionLink(link_id, class = "aisle-row", label = tagList(
      span(class = "no", no),
      div(div(class = "ttl", title), div(class = "q", question),
          if (!is.null(tags)) div(class = "aisle-tags", lapply(names(tags), function(k)
            span(class = "d1-tag", strong(k, " "), tags[[k]])))),
      barcode(as.integer(no)),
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
        p(class = "lead mt-3", "What shoppers put in their carts, turned into charts."),
        # 숫자 4개: 어떤 데이터인지 + 누구를 위한 것인지(for ...)
        layout_columns(col_widths = c(6, 6, 6, 6), class = "mt-4",
          stat(format(nrow(pca$meta), big.mark = ","), "shoe photos, for shoppers looking for look-alike shoes"),
          stat("34", "numbers per shoe instead of 4,096 pixels, for a fast search"),
          stat("553,604", "Amazon reviews, for sellers facing a sudden demand spike"),
          stat("10 years", "of Google searches, for spotting a spike that is truly unusual")
        )
      ),
      card(
        card_header("Aisles"),
        aisle("01", "PCA", "How can 34 numbers describe a shoe photo and find look-alikes?", "home_go_pca"),
        aisle("02", "Data 1", "When searches for a product spiked in 2020, did its reviews turn more negative, and why?", "home_go_data1",
              tags = c(Data = "553,604 Amazon reviews + Google Trends",
                       Use = "who should prepare for a demand spike, and when")),
        aisle("03", "Data 2", "Was the 2020 search spike really unusual? 10 years of Google searches, split by STL.", "home_go_data2",
              tags = c(Data = "Google Trends, 6 products, 2016-2025 monthly", Method = "STL: trend + season + remainder")),
        aisle("04", "Insight", "Data 1 + Data 2: what should a seller do when searches spike? Try the plan toy.", "home_go_insight"),
        aisle("05", "AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai")
      )
    ),
    # 용어 설명 (안서연 작성, 김지우 보완): 쉬운 설명 -> 그림 -> 대표 수식 1개 순서
    #   그림은 build/build_term_images.R 로 한 번 만든 www/terms/*.png (앱이 켜질 때 다시 그리지 않음)
    #   수식은 MathJax(LaTeX). withMathJax() 는 Explain PCA 탭(R/tab_explain.R)에 있고 페이지 전체에 적용됨
    #   R 문자열이라 LaTeX 의 \ 는 \\ 로 씀. 기호: x = 사진, x̄ = 평균 신발, v_j = j번째 PC 방향, λ_j = 그 분산
    terms_box(list(
      "PCA (principal component analysis)" = term(
        c(paste("A way to describe data that has many numbers per item with only a few new numbers.",
                "PCA finds the direction in which the items differ the most (PC1), then the next biggest",
                "direction at a right angle to it (PC2), and so on."),
          paste("Keeping only the first few directions keeps most of the differences and drops the rest.",
                "In this app every shoe photo has 4,096 pixel values, and we keep 34 PCs.")),
        img = "terms/pca_axes.png",
        formula = "\\[ \\text{PC}_j = v_{1j} x_1 + v_{2j} x_2 + \\dots + v_{4096,j}\\, x_{4096} \\]"),
      "PC / eigenshoe" = term(
        c("A PC is one of those directions. Because our items are photos, a direction is itself a 64 x 64 picture, so we can draw it.",
          "That picture is an eigenshoe. Red pixels and blue pixels move in opposite directions.",
          "Every shoe is the average shoe plus a little of each eigenshoe."),
        img = "terms/shoe_recipe.png",
        formula = "\\[ S\\, v_j = \\lambda_j\\, v_j \\]"),
      "Score vs weight" = term(
        c("Weight (loading): how much one pixel counts in one PC. Each PC has 4,096 weights, one per pixel. The eigenshoe picture shows them.",
          "Score: where one photo sits along one PC. Each photo gets one score per PC, so 34 scores instead of 4,096 pixels.",
          "In short, weights describe the PC, and scores describe the photo."),
        img = "terms/score_weight.png",
        formula = "\\[ z_j = \\langle x - \\bar{x},\\, v_j \\rangle, \\qquad \\sum_{k=1}^{4096} v_{kj}^2 = 1 \\]"),
      "Variance explained" = term(
        c("How much of the total difference between items one PC captures, as a share.",
          "PC1 always captures the most. Here PC1 alone captures 30% and the first 34 PCs capture 82%."),
        formula = "\\[ \\frac{\\lambda_j}{\\sum_k \\lambda_k} \\]"),
      "Reconstruction and K" = term(
        c("Reconstruction: rebuilding a photo from only its first K scores.",
          "K is how many PCs we keep. Small K gives a blurry outline, larger K adds detail but also noise.",
          "We use K = 34 because it gave the best shoe-type accuracy in leave-one-out tests."),
        img = "terms/k_rebuild.png",
        formula = "\\[ \\hat{x} = \\bar{x} + \\sum_{j=1}^{K} z_j\\, v_j \\]")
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
  observeEvent(input$home_go_insight, nav_select("main_nav", "Insight"))
  observeEvent(input$home_go_ai,    nav_select("main_nav", "AI"))
}
