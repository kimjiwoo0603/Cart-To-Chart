# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) 최종 결론 배너  2) 이야기 3줄 (Data 2 -> Data 1 -> Data 1+2), 버튼으로 탭 이동
# 3) 통로 목록 5줄 (바코드)  4) 용어 설명 accordion
# input/output ID는 모두 home_ 으로 시작
# ============================================================

home_ui <- function(pca) {
  # Home = 이 사이트가 말하려는 이야기 한 편 (2026-12-03 개편)
  #   1) 배너: 최종 결론 한 문장 (Data 1+2 의 Final insight 와 같은 문장, 그림도 같은 ins_hero_art)
  #   2) 이야기 3줄: 검색이 튄다(Data 2) -> 리뷰가 나빠진다(Data 1) -> 그래서 미리 준비(Data 1+2)
  #      줄마다 큰 숫자 하나 + 한 문장 + 그 탭으로 가는 버튼. 아이콘 칸 없이 위에서 아래로 읽힘
  #   3) 통로 목록 5줄 (PCA, Data 1, Data 2, Data 1+2, AI), 줄을 누르면 해당 탭으로
  # story: 큰 숫자 / 작은 이름표 / 문장 / 작은 설명 / 버튼 id / 버튼 글
  # 통로(aisle) 한 줄: 번호 + 제목 + 질문 + 바코드 + 화살표. 줄 전체가 버튼(actionLink)
  #   바코드에 마우스를 올리면 빨간 스캔선이 지나감 (ui_common.R 의 barcode() + CSS)
  aisle <- function(no, title, question, link_id) {
    actionLink(link_id, class = "aisle-row", label = tagList(
      span(class = "no", no),
      div(div(class = "ttl", title), div(class = "q", question)),
      barcode(as.integer(no)),
      span(class = "go", icon("arrow-right"))))
  }
  story <- function(big, label, text, sub, link_id, link_label) {
    div(class = "story-row",
        div(div(class = "sr-big", big), div(class = "sr-label", label)),
        div(div(class = "sr-text", text), div(class = "sr-sub", sub)),
        actionButton(link_id, link_label, icon = icon("arrow-right"), class = "btn-ghost"))
  }

  nav_panel("Home", value = "home",
    div(class = "ins-hero mt-4",
      div(class = "ins-art", ins_hero_art()),
      div(class = "ins-text",
        div(class = "home-eyebrow", "Cart To Chart"),
        div(class = "ins-l1", "An unusual search spike is an"),
        div(class = "ins-l2", "early warning."),
        div(class = "ins-l3", "Check quality now. Prepare stock and delivery for the next ",
            span(class = "accent-text", "1-4 months.")),
        p(class = "mt-3 mb-0 text-body-secondary",
          "What shoppers put in their carts, turned into charts. For sellers and inventory planners.")),
      div(class = "ins-bubble", "Stay ahead of the next spike!")),

    h4(class = "mt-5 mb-2", "How we know, in three steps"),
    story(sprintf("%dx", d2_x("TOILET_PAPER")), "Data 2 · 10 years of Google searches",
          "In spring 2020, searches for toilet paper jumped like never before.",
          sprintf("%dx bigger than any other surprise in 10 years (wipes %dx). Cups and blankets had bigger surprises in other years.",
                  d2_x("TOILET_PAPER"), d2_x("SURFACE_CLEANING_WIPE")),
          "home_story_data2", "Data 2"),
    story("1-4 mo", "Data 1 · 553,604 Amazon reviews",
          "Then reviews turned negative, but not all at once.",
          "Hobby goods like puzzles right away (25% -> 36%). Stockpile goods like toilet paper 1-4 months later (33% -> 46%).",
          "home_story_data1", "Data 1"),
    story("Plan", "Data 1 + 2 · the takeaway",
          "So a seller can prepare before reviews turn bad.",
          "Pick your kind of product and the date searches jumped; get a dated checklist based on 2020.",
          "home_go_insight", "Data 1+2"),

    # 통로 목록 5줄 (PCA 포함, 전처럼 유지): 줄을 누르면 해당 탭으로 이동
    card(class = "mt-4",
      card_header("Aisles"),
      aisle("01", "PCA", "How can 34 numbers describe a shoe photo and find look-alikes?", "home_go_pca"),
      aisle("02", "Data 1", "When searches for a product spiked in 2020, did its reviews turn more negative, and why?", "home_go_data1"),
      aisle("03", "Data 2", "Was the 2020 search spike really unusual? 10 years of Google searches, split by STL.", "home_go_data2"),
      aisle("04", "Data 1+2", "Our final insight, and a toy to plan for a spike.", "home_go_insight_aisle"),
      aisle("05", "AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai")),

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
  observeEvent(input$home_story_data1, nav_select("main_nav", "Data 1"))
  observeEvent(input$home_story_data2, nav_select("main_nav", "Data 2"))
  observeEvent(input$home_go_insight, nav_select("main_nav", "insight"))
  observeEvent(input$home_go_insight_aisle, nav_select("main_nav", "insight"))
  observeEvent(input$home_go_ai,    nav_select("main_nav", "AI"))
}
