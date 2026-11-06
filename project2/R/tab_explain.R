# ============================================================
# tab_explain.R  (담당: B 안서연)  - Explain PCA 탭
# ------------------------------------------------------------
# input ID는 모두 explain_ 로 시작
#
# selected$x()  Shoe Search에서 고른 사진 (4,096 벡터)
# selected$K()  Shoe Search의 K
# pca$mean      평균 신발 (Step 1)
# pca$rotation  eigenshoe, 열 하나 = PC 하나 (Step 4)
# pca$scores    카탈로그 점수, pca$meta$category 로 색칠 (Step 3)
# pca$var_ratio PC별 분산 비율 (Step 4)
# get_scores(x, pca, K)    (Step 5)
# reconstruct(x, pca, K)   (Step 6)
# vec_to_matrix(v)         64x64 행렬로 바꿔서 그림
# ============================================================

explain_ui <- function() {
  tabPanel("Explain PCA",
    p("For the photo chosen in Shoe Search, show how PCA finds the match."),
    h4("Step 1. Average shoe"),         plotOutput("explain_mean", height = 200),
    h4("Step 2. Photo − average"),      # TODO
    h4("Step 3. Score map"),            # TODO
    h4("Step 4. Eigenshoes"),           # TODO
    h4("Step 5. Scores"),               # TODO
    h4("Step 6. Rebuild"),              # TODO
    h4("More")                          # TODO: K별 정확도 곡선 (pca$k_accuracy) 등
  )
}

# 4,096 벡터를 흑백 사진으로 그리는 예시 함수 (다른 Step에서도 재사용)
plot_shoe <- function(v, main = "") {
  m <- vec_to_matrix(v)
  image(t(m)[, 64:1], col = gray.colors(256, 0, 1), axes = FALSE, asp = 1, main = main)
}

explain_server <- function(input, output, session, pca, selected) {
  output$explain_mean <- renderPlot(plot_shoe(pca$mean, "Average shoe"))
  # TODO(서연): Step 2~6, More
}
