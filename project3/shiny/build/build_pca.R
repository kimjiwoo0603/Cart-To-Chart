# ============================================================
# build_pca.R  (담당: 김지우)
# ------------------------------------------------------------
# 앱을 띄울 때마다 PCA를 다시 계산하면 느리므로, 로컬에서 "한 번만" 돌려서
# data/pca.rds 로 저장한다. 앱(app.R)은 이 파일을 읽기만 한다.
#
# 실행 방법: RStudio에서 project3/shiny 폴더를 작업 폴더로 두고 전체 실행
#   (setwd("…/project3/shiny") 또는 project3/shiny 폴더의 .Rproj 열기)
#   또는 터미널에서  Rscript build/build_pca.R   (project3/shiny 폴더에서)
#
# 필요한 파일 (사이버캠퍼스 P2_for_students.zip 에서 복사, git에는 안 올림)
#   data/shoes/0001.png ~ 2000.png
#   data/shoes_meta.csv
# ============================================================

source("R/pca_helpers.R")

N_PC <- 100   # 저장할 PC 개수. Shoe Search의 K 슬라이더 최대값(100)과 맞춤.

# ------------------------------------------------------------
# 1. 사진 2,000장 읽기 -> X (2,000 x 4,096)
# ------------------------------------------------------------
meta  <- read.csv("data/shoes_meta.csv")
paths <- file.path("data/shoes", sprintf("%04d.png", meta$id))
stopifnot(all(file.exists(paths)))

X <- t(vapply(paths, read_shoe, numeric(4096)))
rownames(X) <- NULL
cat("X:", nrow(X), "x", ncol(X), "\n")                 # [점검] 2000 x 4096

# ------------------------------------------------------------
# 2. PCA (평균만 빼고, 표준화는 하지 않음: 모든 픽셀이 같은 0~255 단위라서)
# ------------------------------------------------------------
pca_res <- prcomp(X, center = TRUE, scale. = FALSE, rank. = N_PC)

var_ratio <- pca_res$sdev^2 / sum(pca_res$sdev^2)
cat("앞 10개 PC 분산 비율:", round(var_ratio[1:10], 3), "\n")
cat("누적 분산 (K = 10, 20, 50, 100):",
    round(cumsum(var_ratio)[c(10, 20, 50, 100)], 3), "\n")

pca <- list(
  mean      = as.numeric(pca_res$center),
  rotation  = unname(pca_res$rotation[, 1:N_PC]),
  scores    = unname(pca_res$x[, 1:N_PC]),
  sdev      = pca_res$sdev,
  var_ratio = var_ratio,
  meta      = meta
)

# [점검] 점수를 공용 함수로 다시 계산해도 prcomp 결과와 같은지
stopifnot(isTRUE(all.equal(get_scores(X[1, ], pca, 10), pca$scores[1, 1:10])))

# ------------------------------------------------------------
# 3. 기본 K 고르기: 카탈로그 사진마다 "자기 자신을 뺀" 검색을 해서
#    예측 카테고리가 맞은 비율(정확도)을 K = 1~100 에 대해 계산
#    (거리 2종 x 예측 규칙 2종)
# ------------------------------------------------------------
cats <- sort(unique(meta$category))
y    <- match(meta$category, cats)            # 카테고리를 1~4 숫자로

loo_accuracy <- function(K, method) {
  Z <- pca$scores[, 1:K, drop = FALSE]
  D <- if (method == "euclidean") {
    as.matrix(dist(Z))
  } else {
    nz <- Z / sqrt(rowSums(Z^2))
    1 - nz %*% t(nz)
  }
  diag(D) <- Inf                               # 자기 자신 제외
  top5 <- t(apply(D, 1, function(d) order(d)[1:5]))
  lab5 <- matrix(y[top5], ncol = 5)
  nearest <- lab5[, 1]
  counts  <- sapply(seq_along(cats), function(k) rowSums(lab5 == k))
  best    <- apply(counts, 1, function(r) {
    w <- which(r == max(r)); if (length(w) == 1) w else NA
  })
  majority <- ifelse(is.na(best), nearest, best)   # 동점이면 1등 사진의 카테고리
  c(nearest = mean(nearest == y), majority = mean(majority == y))
}

grid <- expand.grid(K = 1:N_PC, method = c("euclidean", "cosine"),
                    stringsAsFactors = FALSE)
acc  <- t(mapply(loo_accuracy, grid$K, grid$method))
k_accuracy <- cbind(grid, acc)
pca$k_accuracy <- k_accuracy

best <- k_accuracy[k_accuracy$method == "euclidean", ]
best <- best[order(-best$majority, best$K), ][1:5, ]
cat("유클리드 + top 5 다수결 정확도가 높은 K:\n"); print(best, row.names = FALSE)

# ------------------------------------------------------------
# 4. 저장
# ------------------------------------------------------------
saveRDS(pca, "data/pca.rds")
cat("저장 완료: data/pca.rds (", round(file.size("data/pca.rds") / 1e6, 1), "MB )\n")
