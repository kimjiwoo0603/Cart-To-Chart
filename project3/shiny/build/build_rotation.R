# ============================================================
# build_rotation.R  (담당: 안서연)
# ------------------------------------------------------------
# Explain PCA 8단계(Rotated shoes)의 "회전 각도별 정확도"를 미리 계산한다.
# 사진 정렬과 PCA 재계산에 약 3분이 걸려 앱 안에서 계산하지 않고 CSV로 저장해 읽기만 한다.
#
# 방법 (K = 34, 유클리드 거리 top-5 다수결, 자기 자신은 후보에서 뺌)
#   current  : 지금 PCA(pca.rds). 검색 사진만 회전
#   box      : 크기·위치 정규화만 한 카탈로그로 PCA 다시 -> 회전한 검색 사진도 정규화
#   align    : 긴 축 정렬 + 정규화한 카탈로그로 PCA 다시 -> 회전한 검색 사진도 정렬
#   align_old: 긴 축 정렬은 같지만 PCA 는 다시 하지 않고 pca.rds 의 평균·eigenshoe 를 씀
# 검색 사진 = 카탈로그 2,000장 중 600장 (시간 때문에), 각도 0, 15, 30, 45, 90, 180도
#
# 실행: project3/shiny 폴더에서  Rscript build/build_rotation.R
#   필요: data/shoes/0001.png ~ 2000.png, data/shoes_meta.csv, data/pca.rds
#   결과: data/rotation_accuracy.csv (method, angle, accuracy)
#         data/rotation_summary.csv  (name, value): K = 34 가 담는 정렬된 사진의 분산 비율
#   두 파일 모두 git에 올림(.gitignore 예외)
# ============================================================

source("R/pca_helpers.R")       # read_shoe(), vec_to_matrix()
source("R/rotation_helpers.R")  # rotate_vec(), normalize_box(), align_vec()

pca  <- readRDS("data/pca.rds")
meta <- read.csv("data/shoes_meta.csv")
stopifnot(identical(pca$meta$id, meta$id))
X <- t(vapply(file.path("data/shoes", sprintf("%04d.png", meta$id)), read_shoe, numeric(4096)))
cats <- sort(unique(meta$category)); y <- match(meta$category, cats)
K <- 34
angles <- c(0, 15, 30, 45, 90, 180)

set.seed(20261201)
qi <- sort(sample(nrow(X), 600))

# 정확도: 검색 사진 점수 Zq (600 x K) 와 카탈로그 점수 Zc (2,000 x K)
accuracy <- function(Zc, Zq) {
  mean(vapply(seq_along(qi), function(j) {
    d <- sqrt(colSums((t(Zc) - Zq[j, ])^2)); d[qi[j]] <- Inf
    lab <- y[order(d)[1:5]]; tb <- tabulate(lab, length(cats)); w <- which(tb == max(tb))
    (if (length(w) == 1) w else lab[1]) == y[qi[j]]
  }, logical(1)))
}
project <- function(M, center, V) sweep(M, 2, center) %*% V

# 카탈로그 준비
XB <- t(apply(X, 1, normalize_box))
XA <- t(apply(X, 1, align_vec))
pcB <- prcomp(XB, center = TRUE, scale. = FALSE, rank. = K)
pcA <- prcomp(XA, center = TRUE, scale. = FALSE, rank. = K)
V0  <- pca$rotation[, 1:K]
Zc <- list(current   = pca$scores[, 1:K],
           box       = pcB$x,
           align     = pcA$x,
           align_old = project(XA, pca$mean, V0))

rows <- list()
for (a in angles) {
  Q  <- t(sapply(qi, function(i) rotate_vec(X[i, ], a)))
  QB <- t(apply(Q, 1, normalize_box))
  QA <- t(apply(Q, 1, align_vec))
  acc <- c(current   = accuracy(Zc$current,   project(Q,  pca$mean,  V0)),
           box       = accuracy(Zc$box,       project(QB, pcB$center, pcB$rotation)),
           align     = accuracy(Zc$align,     project(QA, pcA$center, pcA$rotation)),
           align_old = accuracy(Zc$align_old, project(QA, pca$mean,  V0)))
  rows[[length(rows) + 1]] <- data.frame(method = names(acc), angle = a, accuracy = round(unname(acc), 4))
  cat(a, "deg:", round(100 * acc, 1), "\n")
}
out <- do.call(rbind, rows)
write.csv(out, "data/rotation_accuracy.csv", row.names = FALSE)

# 정렬된 사진의 분산 중 K = 34 개 축이 담는 몫: 다시 계산한 PCA vs 원래 eigenshoe
tot <- sum(apply(XA, 2, var))
summ <- data.frame(
  name  = c("var_kept_refit", "var_kept_original"),
  value = round(c(sum(pcA$sdev[1:K]^2) / tot,
                  sum(apply(project(XA, colMeans(XA), V0), 2, var)) / tot), 4))
write.csv(summ, "data/rotation_summary.csv", row.names = FALSE)
cat("저장 완료: data/rotation_accuracy.csv, data/rotation_summary.csv\n")
print(summ)
