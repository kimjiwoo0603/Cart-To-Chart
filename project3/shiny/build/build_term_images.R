# ============================================================
# build_term_images.R  (담당: 김지우)
# ------------------------------------------------------------
# Key terms(용어 설명)에 넣을 그림 PNG 6장을 한 번만 만든다.
#   www/terms/ 에 저장 -> 앱은 그림 파일만 보여 줌 (앱 켤 때 다시 그리지 않음)
# 실행: project3/shiny 폴더에서  Rscript build/build_term_images.R
#   (data/pca.rds 가 있어야 함. deploy_p3.R copy 로 만든 배포 폴더에서 실행해도 됨)
# 그림은 base R 그래픽만 사용 (추가 패키지 없음)
# 색: 바탕 #161616(다크 카드색), 글자 흰색, 강조 오렌지 #FF9900
# ============================================================

source("R/pca_helpers.R")
pca <- readRDS("data/pca.rds")
dir.create("www/terms", recursive = TRUE, showWarnings = FALSE)

BG <- "#161616"; INK <- "#EDEDED"; ORANGE <- "#FF9900"; GREY <- "#8A8A8A"

# 그림 파일 하나 열기 (가로 w, 세로 h 픽셀, 바탕 검정, 글자 흰색)
open_png <- function(file, w, h) {
  png(file.path("www/terms", file), width = w, height = h, res = 110, bg = BG)
  par(fg = INK, col.axis = INK, col.lab = INK, col.main = INK, family = "sans")
}

# 64x64 신발 벡터를 그리기 (흑백 사진)
draw_shoe <- function(x, title = "") {
  image(t(vec_to_matrix(x))[, 64:1], col = gray.colors(256, 0, 1), zlim = c(0, 255),
        axes = FALSE, asp = 1, main = title, cex.main = 1.15, font.main = 1)
}
# 고유신발(eigenshoe) 그리기: 빨강 = 양(+)의 가중치, 파랑 = 음(-)의 가중치
draw_eigen <- function(v, title = "") {
  m <- max(abs(v))
  image(t(vec_to_matrix(v))[, 64:1], col = hcl.colors(101, "Blue-Red 3"), zlim = c(-m, m),
        axes = FALSE, asp = 1, main = title, cex.main = 1.15, font.main = 1)
}
# 그림 사이에 큰 기호(+, =) 하나만 쓰는 빈 칸
draw_sign <- function(s) {
  plot.new(); text(.5, .5, s, cex = 2.6, col = ORANGE)
}

# 예시 신발 한 켤레 (Boots 의 첫 번째 사진)
ex <- which(pca$meta$category == "Boots")[1]
z  <- pca$scores[ex, ]
x_ex <- pca$mean + as.numeric(pca$rotation %*% z)  # 100개 PC 로 다시 만든, 원본에 가까운 사진


# ---- 1. PCA: 점들이 가장 길게 퍼진 방향에 새 축을 긋는다 ------------
set.seed(20261201)
a <- rnorm(120); b <- rnorm(120, sd = .35)
xy <- cbind(a * .8 - b * .6, a * .6 + b * .8)          # 대각선으로 길게 퍼진 점구름
open_png("pca_axes.png", 820, 480)
par(mar = c(1, 1, 3, 1))
plot(xy, pch = 19, col = adjustcolor(INK, .45), asp = 1, axes = FALSE, xlab = "", ylab = "",
     xlim = c(-2.6, 3.4), ylim = c(-2.2, 2.4),
     main = "PCA draws new axes through the cloud of points", cex.main = 1.1)
arrows(-2.6 * .8, -2.6 * .6, 2.6 * .8, 2.6 * .6, col = ORANGE, lwd = 4, length = .12)
arrows(.9 * .6, -.9 * .8, -.9 * .6, .9 * .8, col = GREY, lwd = 4, length = .12)
text(2.25, 1.95, "PC1\nlargest spread", col = ORANGE, cex = 1, font = 2)
text(-.95, 1.25, "PC2\nnext largest,\nat a right angle", col = GREY, cex = .9, font = 2)
# 점 하나의 점수(score) = PC1 위로 내린 그림자의 위치
p <- c(1.6, .2); s <- sum(p * c(.8, .6))
points(p[1], p[2], pch = 21, bg = ORANGE, col = INK, cex = 2)
segments(p[1], p[2], s * .8, s * .6, lty = 2, col = INK, lwd = 2)
points(s * .8, s * .6, pch = 4, col = INK, cex = 1.6, lwd = 3)
text(p[1] + .2, p[2] - .3, "one photo", cex = .95, adj = 0)
segments(s * .8, s * .6, 2.5, .9, col = INK, lwd = 1)       # 이름표까지 가는 가는 선
text(2.55, .9, "its PC1 score", cex = .95, adj = 0)
dev.off()


# ---- 2. 신발 = 평균 신발 + 점수 x 고유신발 + ... -------------------
open_png("shoe_recipe.png", 1300, 330)
layout(matrix(1:9, 1), widths = c(3, 1, 3, 1, 3, 1.4, 3, 1, 3))   # 신발 칸은 넓게, 기호 칸은 좁게
par(mar = c(.5, .3, 3.2, .3))
draw_shoe(pca$mean, "average shoe")
draw_sign("+")
draw_eigen(pca$rotation[, 1], sprintf("%.0f x eigenshoe 1", z[1]))
draw_sign("+")
draw_eigen(pca$rotation[, 2], sprintf("%.0f x eigenshoe 2", z[2]))
draw_sign("+ ...")
draw_eigen(pca$rotation[, 34], "... eigenshoe 34")
draw_sign("=")
draw_shoe(reconstruct(x_ex, pca, 34), "rebuilt shoe (K = 34)")
dev.off()


# ---- 3. 점수(score) vs 가중치(weight) -----------------------------
open_png("score_weight.png", 1200, 520)
layout(matrix(1:2, 1), widths = c(1, 1.6))
par(mar = c(1, 1, 4, 1))
v1 <- pca$rotation[, 1]
draw_eigen(v1, "WEIGHTS of PC1\none number per PIXEL (4,096)")
k <- which.max(v1)                                     # 가중치가 가장 큰 픽셀 하나 표시
r <- (k - 1) %/% 64; c0 <- (k - 1) %% 64
points(c0 / 63, 1 - r / 63, pch = 1, cex = 3, lwd = 3, col = ORANGE)
mtext(sprintf("circled pixel: weight = %.3f", v1[k]), side = 1, line = -.2, cex = 1, col = ORANGE)

par(mar = c(5, 2, 4, 1))
cats <- c("Boots", "Shoes", "Sandals", "Slippers")
sc <- pca$scores[, 1]
plot(NA, xlim = range(sc), ylim = c(.5, 4.5), axes = FALSE, xlab = "PC1 score", ylab = "",
     main = "SCORES on PC1\none number per PHOTO (2,000)", cex.main = 1.15, font.main = 1)
axis(1, col = GREY)
for (i in seq_along(cats)) {
  s <- sc[pca$meta$category == cats[i]]
  points(s, jitter(rep(i, length(s)), amount = .25), pch = 19, cex = .5, col = adjustcolor(INK, .35))
  text(min(sc), i + .38, cats[i], adj = 0, cex = 1)
}
points(sc[ex], 1, pch = 21, bg = ORANGE, col = INK, cex = 2)
dev.off()


# ---- 4. K: 점수를 몇 개 쓰느냐에 따라 다시 그린 신발 ----------------
open_png("k_rebuild.png", 1200, 320)
par(mfrow = c(1, 5), mar = c(.5, .5, 3.2, .5))

for (K in c(2, 5, 15, 34, 100)) {
  draw_shoe(reconstruct(x_ex, pca, K),
            sprintf("K = %d  (%.0f%% of variance)", K, 100 * sum(pca$var_ratio[1:K])))
}
dev.off()


# ---- 5. 부정 리뷰 판별기: 글 -> 단어 점수 -> 확률 --------------------
open_png("classifier_flow.png", 1200, 420)
par(mar = c(0, 0, 2.5, 0)); plot.new(); plot.window(c(0, 12), c(0, 4.2))
title("How the classifier reads one review (example numbers)", cex.main = 1.1)
box_at <- function(x0, x1, title, body, col = INK) {
  rect(x0, .5, x1, 3.6, border = col, lwd = 2)
  text((x0 + x1) / 2, 3.25, title, font = 2, col = col)
  text((x0 + x1) / 2, 1.95, body, cex = .85)
}
box_at(.2, 3.6, "1. Review text", "\"Pieces were missing,\nreally disappointed.\nWould not buy again.\"")
box_at(4.2, 7.8, "2. Word scores (TF-IDF)", "missing        0.41\ndisappointed  0.38\nnot buy        0.35\n... 73,550 words")
box_at(8.4, 11.8, "3. Chance of 1-2 stars", "learned from 2018 reviews\nwith star ratings\n\n0.93  ->  negative", ORANGE)
arrows(3.7, 2, 4.1, 2, col = ORANGE, lwd = 3, length = .1)
arrows(7.9, 2, 8.3, 2, col = ORANGE, lwd = 3, length = .1)
dev.off()


# ---- 6. 오즈비(odds ratio): 부정 리뷰 비율이 얼마나 "곱해졌나" -------
open_png("odds_ratio.png", 1200, 520)
par(mfrow = c(1, 2), mar = c(3, 1, 4, 1), oma = c(2.5, 0, 0, 0))
waffle <- function(n_neg, title) {                     # 100칸 중 n_neg 칸을 오렌지로
  g <- expand.grid(x = 1:10, y = 10:1)
  plot(g, pch = 15, cex = 2.6, col = ifelse(seq_len(100) <= n_neg, ORANGE, "#3A3A3A"),
       axes = FALSE, xlab = "", ylab = "", asp = 1, main = title, cex.main = 1, font.main = 1)
  mtext(sprintf("odds = %d / %d = %.2f", n_neg, 100 - n_neg, n_neg / (100 - n_neg)), side = 1, line = 1.5)
}
waffle(25, "Before: 25 of 100 reviews negative")
waffle(36, "During: 36 of 100 reviews negative")
mtext("Odds ratio = 0.56 / 0.33 = 1.7   (1 = no change, above 1 = more negative)",
      side = 1, line = 1, outer = TRUE, col = ORANGE, font = 2)
dev.off()

cat("저장 완료:", list.files("www/terms"), "\n")
