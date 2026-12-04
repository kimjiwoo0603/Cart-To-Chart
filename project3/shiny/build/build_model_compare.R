# ============================================================
# build_model_compare.R  (담당: 안서연)
# ------------------------------------------------------------
# Explain PCA 7단계(75.5% is not good enough!)의 표를 미리 계산한다.
# 모델 학습과 교차검증에 약 15~20분(fold 하나에 약 3분)이 걸려 앱 안에서 계산하지 않고 CSV로 저장해 읽기만 한다.
#
# 1. 거리 방식의 한계 (pca.rds, K = 34)
#    dist_share : 무작위 두 사진의 유클리드 거리^2 에서 PC j 가 차지하는 몫 = 분산_j / 분산 합
#    eta2       : PC j 점수의 분산 중 카테고리로 설명되는 몫 (lm(score ~ category) 의 R^2)
#    auc        : 같은 카테고리 쌍의 거리가 다른 카테고리 쌍보다 작을 확률 (0.5 = 구별 못 함)
#    loo_raw / loo_std : 자기 제외 kNN-5 정확도, 점수 그대로 / PC 마다 분산 1 로 표준화
# 2. PC score 를 입력으로 한 모델 비교 (5-fold 층화 교차검증)
#    fold 마다 학습 사진으로만 PCA 를 다시 계산 (시험 사진 정보가 섞이지 않게)
#    kNN-5 (지금 앱 방식), LDA, 다항 로지스틱, MLP (은닉층 1개, 32개, decay 0.5)
#    MLP 설정은 한 번 정한 값이고 튜닝하지 않음
#
# 실행: project3/shiny 폴더에서  Rscript build/build_model_compare.R
#   필요: data/shoes/0001.png ~ 2000.png, data/shoes_meta.csv, data/pca.rds
#   패키지: MASS, nnet (R 기본 설치에 들어 있음)
#   결과 (모두 git에 올림, .gitignore 예외)
#     data/model_distance.csv  (PC, dist_share, eta2)          34행
#     data/model_summary.csv   (name, value)                   auc, loo_raw, loo_std
#     data/model_cv.csv        (K, model, fold, accuracy)      K 5개 x 모델 4개 x fold 5개
#     data/model_category.csv  (model, category, accuracy)     K = 34, 모델 4개 x 카테고리 4개
# ============================================================

suppressMessages({ library(MASS); library(nnet) })
source("R/pca_helpers.R")   # read_shoe()

pca  <- readRDS("data/pca.rds")
meta <- read.csv("data/shoes_meta.csv")
stopifnot(identical(pca$meta$id, meta$id))
g <- factor(meta$category); y <- as.integer(g); cats <- levels(g)

# kNN-5 (앱과 같은 규칙: 다수결, 동점이면 1등 사진의 카테고리). self = 후보에서 뺄 자기 자신 번호
knn5 <- function(Ztr, ytr, Zte, self = NULL) {
  vapply(seq_len(nrow(Zte)), function(i) {
    d <- sqrt(colSums((t(Ztr) - Zte[i, ])^2)); if (!is.null(self)) d[self[i]] <- Inf
    lab <- ytr[order(d)[1:5]]; tb <- tabulate(lab, length(cats)); w <- which(tb == max(tb))
    if (length(w) == 1) w else lab[1]
  }, integer(1))
}

# ---------------- 1. 거리 방식의 한계 ----------------
K <- 34
Z <- pca$scores[, 1:K]
lam  <- apply(Z, 2, var)
eta2 <- vapply(1:K, function(j) summary(lm(Z[, j] ~ g))$r.squared, numeric(1))
write.csv(data.frame(PC = 1:K, dist_share = round(lam / sum(lam), 4), eta2 = round(eta2, 4)),
          "data/model_distance.csv", row.names = FALSE)

set.seed(20261201)
pr <- cbind(sample(2000, 20000, TRUE), sample(2000, 20000, TRUE)); pr <- pr[pr[, 1] != pr[, 2], ]
d <- sqrt(rowSums((Z[pr[, 1], ] - Z[pr[, 2], ])^2)); same <- y[pr[, 1]] == y[pr[, 2]]
auc <- mean(outer(d[same], sample(d[!same], 3000), "<"))
self <- seq_len(nrow(Z))
loo_raw <- mean(knn5(Z, y, Z, self) == y)
loo_std <- mean(knn5(scale(Z), y, scale(Z), self) == y)
write.csv(data.frame(name = c("auc", "loo_raw", "loo_std"), value = round(c(auc, loo_raw, loo_std), 4)),
          "data/model_summary.csv", row.names = FALSE)
cat(sprintf("1. AUC %.3f, LOO kNN raw %.3f, standardised %.3f\n", auc, loo_raw, loo_std))

# ---------------- 2. 모델 비교 (5-fold CV) ----------------
X <- t(vapply(file.path("data/shoes", sprintf("%04d.png", meta$id)), read_shoe, numeric(4096)))
set.seed(20261201)
fold <- integer(2000)
for (c_ in seq_along(cats)) { idx <- which(y == c_); fold[idx] <- sample(rep(1:5, length.out = length(idx))) }
Ks <- c(10, 20, 34, 50, 100)
models <- c("kNN-5 (current)", "LDA", "Logistic regression", "MLP (neural network)")
cv <- list(); hit34 <- matrix(0, length(cats), length(models))
t0 <- Sys.time()
for (f in 1:5) {
  tr <- fold != f; te <- fold == f
  pc <- prcomp(X[tr, ], center = TRUE, scale. = FALSE, rank. = max(Ks))
  Ztr_all <- pc$x; Zte_all <- sweep(X[te, ], 2, pc$center) %*% pc$rotation
  for (k in Ks) {
    Ztr <- Ztr_all[, 1:k]; Zte <- Zte_all[, 1:k]
    # LDA / 로지스틱 / MLP 는 PC 마다 학습 사진 기준으로 표준화해서 넣음 (kNN 은 앱처럼 그대로)
    mu <- colMeans(Ztr); sdv <- apply(Ztr, 2, sd)
    dtr <- data.frame(sweep(sweep(Ztr, 2, mu), 2, sdv, "/"), y = g[tr])
    dte <- data.frame(sweep(sweep(Zte, 2, mu), 2, sdv, "/"))
    pred <- list(
      knn5(Ztr, y[tr], Zte),
      as.integer(predict(lda(y ~ ., dtr), dte)$class),
      as.integer(predict(multinom(y ~ ., dtr, maxit = 1000, decay = 0.01, trace = FALSE), dte)),
      { set.seed(f * 100 + k)
        fit <- nnet(y ~ ., dtr, size = 32, decay = 0.5, maxit = 1000, MaxNWts = 1e5, trace = FALSE)
        as.integer(factor(predict(fit, dte, type = "class"), levels = cats)) })
    for (m in seq_along(models)) {
      cv[[length(cv) + 1]] <- data.frame(K = k, model = models[m], fold = f, accuracy = round(mean(pred[[m]] == y[te]), 4))
      if (k == 34) hit34[, m] <- hit34[, m] + tabulate(y[te][pred[[m]] == y[te]], length(cats))
    }
  }
  cat("fold", f, "done,", round(as.numeric(Sys.time() - t0, units = "secs")), "s\n")
}
cv <- do.call(rbind, cv)
write.csv(cv, "data/model_cv.csv", row.names = FALSE)
n_c <- as.vector(table(g))
write.csv(data.frame(model = rep(models, each = length(cats)), category = rep(cats, length(models)),
                     accuracy = round(as.vector(hit34 / n_c), 4)),
          "data/model_category.csv", row.names = FALSE)
cat("저장 완료: data/model_distance.csv, model_summary.csv, model_cv.csv, model_category.csv\n")
print(round(100 * tapply(cv$accuracy, list(cv$K, cv$model), mean), 1))
