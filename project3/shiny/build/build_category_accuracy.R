# ============================================================
# build_category_accuracy.R  (담당: 안서연)
# ------------------------------------------------------------
# Explain PCA 탭 6단계(Why K = 34?)의 "카테고리별 정확도" 곡선용 표를 미리 계산한다.
# K마다 약 0.6초, K = 1~100 이면 약 1분이라 앱 안에서 계산하지 않고 CSV로 저장해 읽기만 한다.
#
# 규칙은 build/build_pca.R 의 k_accuracy 와 같음 (앱 기본 설정):
#   카탈로그 사진마다 자기 자신을 뺀 나머지 1,999장에서
#   앞 K개 점수의 유클리드 거리로 가장 가까운 5장 -> 다수결 (동점이면 1등 사진의 카테고리)
#   -> 그 사진의 실제 카테고리와 같으면 정답
# 카테고리별 정확도 = 그 카테고리 사진(각 500장) 중 정답 비율
#
# 실행: project3/shiny 폴더에서  Rscript build/build_category_accuracy.R
#   필요: data/pca.rds (build_pca.R 결과)
#   결과: data/category_accuracy.csv  (K, category, accuracy) 400행, git에 올림(.gitignore 예외)
# pca.rds 를 다시 만들면 이 스크립트도 다시 실행한다.
# ============================================================

pca  <- readRDS("data/pca.rds")
cats <- sort(unique(pca$meta$category))
y    <- match(pca$meta$category, cats)           # 카테고리를 1~4 숫자로
K_max <- ncol(pca$scores)                         # 저장된 PC 개수 (100)

# K 하나에 대해 사진마다 예측 카테고리(1~4)를 돌려줌
predict_loo <- function(K) {
  Z <- pca$scores[, 1:K, drop = FALSE]
  D <- as.matrix(dist(Z))                         # 2,000 x 2,000 유클리드 거리
  diag(D) <- Inf                                  # 자기 자신 제외
  top5 <- t(apply(D, 1, function(d) order(d)[1:5]))
  lab5 <- matrix(y[top5], ncol = 5)
  counts <- sapply(seq_along(cats), function(k) rowSums(lab5 == k))
  best <- apply(counts, 1, function(r) {
    w <- which(r == max(r)); if (length(w) == 1) w else NA
  })
  ifelse(is.na(best), lab5[, 1], best)            # 동점이면 1등 사진의 카테고리
}

rows <- lapply(1:K_max, function(K) {
  correct <- predict_loo(K) == y
  data.frame(K = K, category = cats, accuracy = as.numeric(tapply(correct, y, mean)))
})
out <- do.call(rbind, rows)

# [점검] 카테고리 4개의 평균 = 전체 정확도 (카테고리마다 500장으로 같으므로) = build_pca.R 의 값
eu <- pca$k_accuracy[pca$k_accuracy$method == "euclidean", ]
overall <- tapply(out$accuracy, out$K, mean)
stopifnot(isTRUE(all.equal(as.numeric(overall), eu$majority[match(1:K_max, eu$K)])))

write.csv(out, "data/category_accuracy.csv", row.names = FALSE)
cat("저장 완료: data/category_accuracy.csv (", nrow(out), "행 )\n")
print(reshape(out[out$K %in% c(1, 2, 10, 34, 100), ], idvar = "K", timevar = "category",
              direction = "wide"), row.names = FALSE, digits = 3)
