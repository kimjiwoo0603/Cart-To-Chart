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

library(ggplot2) # Step 3 score map

explain_ui <- function() {
  # 레이아웃(김지우): 6단계를 한 줄로 길게 내리지 않고, 단계 성격에 맞게 배치
  #   Step 1-2  : 카드 두 장 나란히 (평균 -> 차이)
  #   Step 3    : 큰 카드 한 장 (점수 지도, 전체화면 가능)
  #   Step 4    : 카드 안 탭 (eigenshoe 그림 / 분산 비율)
  #   Step 5-6  : 카드 두 장 나란히 (점수 -> 복원)
  #   Why K=34  : 왼쪽 숫자 상자 + 오른쪽 그래프
  # 출력 ID와 설명 문장은 그대로 (내용 담당: 안서연)
  tabPanel("Explain PCA",
    tab_intro("Question: for the photo chosen in Shoe Search, how does PCA turn 4,096 pixels into a few scores and find the match?",
              "Follow Steps 1 to 6 from left to right, top to bottom."),

    layout_columns(col_widths = c(5, 7),
      plot_card("Step 1. Average shoe", plotOutput("explain_mean", height = 220),
        footer = "The pixel-by-pixel mean of all catalogue photos."),
      plot_card("Step 2. Photo - average", plotOutput("explain_diff", height = 220),
        footer = paste("PCA works on how a photo differs from the average shoe.",
                       "Red = brighter than average, blue = darker than average, white = same."))
    ),

    plot_card("Step 3. Score map", plotOutput("explain_map", height = 420),
      footer = paste("Every catalogue shoe placed by its PC1 and PC2 scores, coloured by category.",
                     "The gold circle is the photo chosen in Shoe Search.")),

    navset_card_tab(title = "Step 4. Eigenshoes", full_screen = TRUE,
      nav_panel("Eigenshoes", plotOutput("explain_eigen", height = 380)),
      nav_panel("Variance explained", plotOutput("explain_scree", height = 300)),
      footer = paste("Each PC is a 64x64 'shoe pattern'. Red pixels get brighter and blue pixels",
                     "get darker when a photo's score on that PC is high.",
                     "The % is how much of the shoe-to-shoe difference that PC explains.")
    ),

    layout_columns(col_widths = c(6, 6),
      plot_card("Step 5. Scores", plotOutput("explain_scores", height = 260),
        footer = paste("How much of each eigenshoe is in this photo. These K numbers replace the",
                       "4,096 pixels and are what Shoe Search compares to find the closest shoes.",
                       "Red = positive score, blue = negative score.")),
      plot_card("Step 6. Rebuild", plotOutput("explain_rebuild", height = 260),
        footer = paste("Average shoe + scores x eigenshoes, using only the first K PCs.",
                       "More PCs = closer to the original. The % is how much of the catalogue's",
                       "shoe-to-shoe difference those K PCs explain. Star = K chosen in Shoe Search."))
    ),

    # K별 정확도 곡선 (pca$k_accuracy)
    layout_columns(col_widths = c(3, 9),
      value_box("Accuracy at chosen K", textOutput("explain_kacc_pct"),
        p(textOutput("explain_kacc_text")),
        showcase = icon("bullseye"),
        theme = value_box_theme(bg = "#FF9900", fg = "#232F3E")),
      plot_card("Accuracy by K", plotOutput("explain_kacc", height = 360),
        footer = paste("We searched every catalogue shoe against the other 1,999 (leaving itself out)",
                       "and counted how often the predicted category was right, for each K.",
                       "Too few PCs miss shape details; too many add pixel noise to the distance.",
                       "Gold line = K chosen in Shoe Search, dashed line = best K."))
    )
  )
}

# 4,096 벡터를 흑백 사진으로 그리는 예시 함수 (다른 Step에서도 재사용)
plot_shoe <- function(v, main = "") {
  m <- vec_to_matrix(v)
  image(t(m)[, 64:1], col = gray.colors(256, 0, 1), axes = FALSE, asp = 1, main = main)
}

# 음수/양수가 섞인 벡터를 파랑(-) ~ 흰색(0) ~ 빨강(+)으로 그리는 함수
# - eigenshoe(Step 4)와 사진 - 평균(Step2)에서 재사용
# - zlim을 0 기준 대칭(-lim ~+lim)으로 잡아야 흰색이 정확히 0이 됨
# - 그리는 방향(t(m)[, 64:1])은 plot_shoe와 똑같이 맞춤
# - lim: 색 범위. 안 주면 그 벡터의 최댓값 기준 (eigenshoe)
#        Step 2에서는 255로 고정해서 사진끼리 색 진하기를 비교할 수 있게 함 
plot_signed <- function(v, main = "", lim = max(abs(v))) {
  m <- vec_to_matrix(v)
  lim <- max(abs(v))
  if (lim == 0) lim <- 1 # 전부 0이면 zlim 에러 방지
  cols <- colorRampPalette(c("blue", "white", "red"))(255)
  image(t(m)[, 64:1], col = cols, zlim = c(-lim, lim),
        axes = FALSE, asp = 1, main = main)
}



explain_server <- function(input, output, session, pca, selected) {
  output$explain_mean <- renderPlot(plot_shoe(pca$mean, "Average shoe"))
  
  # Step 2: 사진 - 평균
  # 내 사진 / 평균 신발 / 둘의 차이를 나란히
  # selected$x()가 바뀌면(사진을 바꾸면) 자동으로 다시 그려짐
  output$explain_diff <- renderPlot({
    x <- selected$x()
    req(x)                                       # 사진이 아직 없으면 멈춤 (업로드 전 등)
    d <- x - pca$mean                            # 칸별 밝기 차이 (-255 ~ +255)
    par(mfrow = c(1, 3), mar = c(1, 1, 2, 1))
    plot_shoe(x, "My photo")
    plot_shoe(pca$mean, "Average shoe")
    plot_signed(d, "Photo − average", lim = 255) # 255 고정: 사진끼리 비교 가능
  })
  
  # Step 3: Score map
  # 카탈로그 2,000장의 PC1, PC2 점수는 변하지 않으니 표를 한 번만 만들어 둠
  score_df <- data.frame(
    PC1      = pca$scores[, 1],
    PC2      = pca$scores[, 2],
    category = pca$meta$category
  )
  pc1_pct <- round(pca$var_ratio[1] * 100, 1)
  pc2_pct <- round(pca$var_ratio[2] * 100, 1)
  
  output$explain_map <- renderPlot({
    x <- selected$x()
    req(x)
    me    <- get_scores(x, pca, 2)               # 내 사진의 PC1, PC2 점수 (숫자 2개)
    me_df <- data.frame(PC1 = me[1], PC2 = me[2])
    
    ggplot(score_df, aes(x = PC1, y = PC2, color = category)) +
      geom_point(alpha = 0.5, size = 1.5) +                       # 카탈로그 2,000장
      geom_point(data = me_df, aes(x = PC1, y = PC2),             # 내 사진
                 inherit.aes = FALSE, shape = 21, size = 6,
                 fill = "gold", color = "black", stroke = 1.5) +
      scale_color_manual(values = c(Boots = "#1b9e77", Sandals = "#d95f02",
                                    Shoes = "#7570b3", Slippers = "#e7298a")) +
      coord_equal() +      # 가로·세로 눈금 간격을 같게 → 눈에 보이는 거리 = 실제 거리
      labs(x = paste0("PC1 (", pc1_pct, "%)"),
           y = paste0("PC2 (", pc2_pct, "%)"),
           color = "Category",
           title = "Catalogue on PC1–PC2 (gold = my photo)") +
      theme_minimal(base_size = 14)
  })
  
  # Step 5: 내 사진의 K개 점수 
  # 사진(selected$x())이나 K(selected$K())가 바뀌면 다시 그려짐
  output$explain_scores <- renderPlot({
    x <- selected$x()
    K <- selected$K()
    req(x, K)
    z <- get_scores(x, pca, K)                   # 숫자 K개 = 매칭에 쓰는 값
    cols <- ifelse(z >= 0, "#d6604d", "#4393c3") # 양수 빨강, 음수 파랑 (Step 4 색과 통일)
    par(mar = c(4, 5, 3, 1))
    barplot(z, names.arg = 1:K, col = cols, border = NA,
            las = 2, cex.names = 0.7,
            xlab = "PC", ylab = "Score",
            main = paste0("My photo as ", K, " numbers (instead of 4,096 pixels)"))
    abline(h = 0, col = "gray40")
  })
  
  # Step 6: K별 재구성 
  # 원본 + K = 5, 10, 34, 100 + 지금 고른 K (겹치면 한 번만)
  output$explain_rebuild <- renderPlot({
    x <- selected$x()
    K <- selected$K()
    req(x, K)
    K_max  <- ncol(pca$rotation)                 # 저장된 PC 개수 (100)
    K_list <- sort(unique(c(5, 10, 34, 100, min(K, K_max))))
    cum    <- cumsum(pca$var_ratio) * 100        # K개까지의 누적 설명 비율 (%)
    
    par(mfrow = c(1, length(K_list) + 1), mar = c(1, 1, 3, 1))
    plot_shoe(x, "Original")
    for (k in K_list) {
      title_k <- paste0("K = ", k, if (k == K) " ★" else "",
                        "\n", round(cum[k]), "%")
      plot_shoe(reconstruct(x, pca, k), title_k)
    }
  })
  
  # Step 4: eigenshoes
  # pca$rotation[, i] = i번째 PC (숫자 4,096개 = 64x64 사진 한 장)
  # 선택한 사진과 상관없으므로 앱을 켤 때 한 번만 그려짐
  output$explain_eigen <- renderPlot({
    par(mfrow = c(2, 3), mar = c(1, 1, 2, 1))    # 2행 3열로 나란히
    for (i in 1:6) {
      pct <- round(pca$var_ratio[i] * 100, 1)    # 0.3035 -> 30.3
      plot_signed(pca$rotation[, i], paste0("PC", i, " (", pct, "%)"))
    }
  })
  
  # Step 4: scree plot (PC별 설명 비율 + 누적) 
  output$explain_scree <- renderPlot({
    n   <- 20
    pct <- pca$var_ratio[1:n] * 100              # PC 하나하나의 %
    cum <- cumsum(pca$var_ratio)[1:n] * 100      # 앞에서부터 더한 누적 %
    par(mar = c(4, 4, 2, 1))
    b <- barplot(pct, names.arg = 1:n, ylim = c(0, 100), col = "steelblue",
                 xlab = "PC", ylab = "Variance explained (%)",
                 main = "How much each PC explains (first 20 PCs)")
    lines(b, cum, type = "b", pch = 19, col = "darkorange")   # 누적 선
    legend("right", legend = c("Each PC", "Cumulative"),
           fill = c("steelblue", NA), border = c("black", NA),
           col = c(NA, "darkorange"), lty = c(NA, 1), pch = c(NA, 19), bty = "n")
  })
  
  # More: K별 정확도 곡선 
  # pca$k_accuracy: K(1~100) x method(거리 방식 2가지)마다
  #   nearest  = 1등 사진 카테고리로 예측했을 때 정확도
  #   majority = top 5 다수결로 예측했을 때 정확도
  # 미리 계산된 값이라 앱에서는 그리기만 함 (빠름)
  acc <- pca$k_accuracy
  acc_long <- rbind(                              # 선 그래프용으로 세로로 쌓기
    data.frame(K = acc$K, method = acc$method, rule = "Top-5 majority",
               accuracy = acc$majority * 100),
    data.frame(K = acc$K, method = acc$method, rule = "Best match only",
               accuracy = acc$nearest * 100)
  )
  eu   <- acc[acc$method == "euclidean", ]        # 우리 앱 기본: 유클리드 + 다수결
  best <- eu[which.max(eu$majority), ]            # 정확도가 가장 높은 K (데이터로 찾음)
  
  output$explain_kacc <- renderPlot({
    K <- selected$K()
    req(K)
    ggplot(acc_long, aes(x = K, y = accuracy, color = method, linetype = rule)) +
      geom_line(linewidth = 1) +
      geom_vline(xintercept = best$K, linetype = "dashed", color = "gray30") +
      geom_vline(xintercept = K, color = "gold3", linewidth = 1.2) +
      annotate("text", x = best$K, y = best$majority * 100,
               label = paste0("  best K = ", best$K, " (", round(best$majority * 100, 1), "%)"),
               hjust = 0, vjust = -0.8, size = 4.5) +
      labs(x = "K (number of PCs)", y = "Accuracy (%)",
           color = "Distance", linetype = "Prediction rule",
           title = "Category accuracy by K (leave-one-out on the catalogue)") +
      theme_minimal(base_size = 14)
  })
  
  # 지금 고른 K에서의 정확도를 한 줄로
  # 숫자 상자용: 고른 K의 정확도만 크게 (김지우 추가)
  output$explain_kacc_pct <- renderText({
    a <- eu$majority[eu$K == selected$K()]
    if (length(a) == 0) "-" else paste0(round(a * 100, 1), "%")
  })

  output$explain_kacc_text <- renderText({
    K <- selected$K()
    req(K)
    a <- eu$majority[eu$K == K]
    if (length(a) == 0) return("")               # 표에 없는 K면 표시 안 함
    paste0("With K = ", K, ", Euclidean distance + top-5 majority was right for ",
           round(a * 100, 1), "% of catalogue shoes. Best: K = ", best$K,
           " (", round(best$majority * 100, 1), "%).")
  })
}
