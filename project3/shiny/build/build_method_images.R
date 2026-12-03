# ============================================================
# build_method_images.R  (담당: 김지우)
# ------------------------------------------------------------
# Data 1 > Our analysis > 2. Measuring 의 세 방법 카드 밑에 넣을 순서도 PNG 3장
#   www/methods/ 에 저장 -> 앱은 그림 파일만 보여 줌
# 실행: project3/shiny 폴더에서  Rscript build/build_method_images.R
# 그림은 base R 그래픽만 사용 (추가 패키지 없음), 색은 build_term_images.R 과 같음
# 내용은 실제로 한 일 그대로:
#   VADER = notebooks/12 (compound <= -0.05 면 부정)
#   LLM   = notebooks/10 (Attri et al. 2025 프롬프트, Mistral-7B-Instruct-v0.2, Colab, 8개씩 묶어 생성)
#   분류기 = notebooks/13 (TF-IDF 73,550열 + 로지스틱 회귀, 확률 > 0.5 면 부정)
# ============================================================

dir.create("www/methods", recursive = TRUE, showWarnings = FALSE)
BG <- "#161616"; INK <- "#EDEDED"; ORANGE <- "#FF9900"; GREY <- "#8A8A8A"

# 위에서 아래로 상자 4개 + 화살표. steps = list(c(제목, 설명), ...), 마지막 상자는 오렌지
flow <- function(file, steps) {
  png(file.path("www/methods", file), width = 440, height = 600, res = 110, bg = BG)
  par(mar = c(0, 0, 0, 0), fg = INK, family = "sans")
  plot.new(); plot.window(c(0, 10), c(0, 10))
  n <- length(steps); h <- 10 / n
  for (i in seq_len(n)) {
    y1 <- 10 - (i - 1) * h - .25; y0 <- y1 - h + .75
    col <- if (i == n) ORANGE else INK
    rect(.15, y0, 9.85, y1, border = col, lwd = 2)
    text(5, y1 - .5, steps[[i]][1], font = 2, col = col, cex = .95)
    text(5, (y0 + y1 - .5) / 2 - .1, steps[[i]][2], cex = .72, col = if (i == n) ORANGE else GREY)
    if (i < n) arrows(5, y0 - .05, 5, y0 - .45, col = ORANGE, lwd = 3, length = .08)
  }
  dev.off()
}

flow("vader.png", list(
  c("1. Split into words", "\"Returned it. Two pieces were not in the box.\""),
  c("2. Look up each word", "dictionary of 7,500 words, e.g. great +3.1,\nmissing -1.2, damaged -1.9  (here: none found)"),
  c("3. Add up and squash", "rules for 'not', 'but', '!' and CAPS,\nthen scale the sum to -1 ... +1 (compound)"),
  c("4. Decide", "compound <= -0.05  ->  negative\nhere 0.00  ->  not negative")))

flow("llm.png", list(
  c("1. Write the instructions", "task + 8 Plutchik emotions + rules\n(prompt from Attri et al. 2025)"),
  c("2. Add the review", "one review pasted under the instructions"),
  c("3. Mistral-7B writes an answer", "Mistral-7B-Instruct-v0.2 on Google Colab GPU,\n8 reviews at a time, nothing is trained"),
  c("4. Read the answer", "each emotion + the exact words that caused it\nanger, disgust, fear or sadness  ->  negative")))

flow("classifier.png", list(
  c("1. Learn from 2018 reviews", "51,680 reviews with stars: 1-2 = negative,\n4-5 = positive"),
  c("2. Turn words into numbers", "TF-IDF: 73,550 word and word-pair columns\n(more columns than reviews, p > n)"),
  c("3. Weight and add up", "logistic regression with a penalty:\nscore = intercept + sum(TF-IDF x weight)"),
  c("4. Decide", "chance = 1 / (1 + e^-score)\nchance > 50%  ->  negative")))

cat("저장 완료:", list.files("www/methods"), "\n")
