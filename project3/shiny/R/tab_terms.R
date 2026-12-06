# ============================================================
# tab_terms.R  (담당: 김지우, PCA 용어 글: 안서연)  - Terms 탭 (용어 사전)
# ------------------------------------------------------------
# 2026-12-06 첫 방문자 피드백: "용어 정리가 Home 맨 아래에 있어서 찾기 어려움
#   -> PCA 설명을 읽다가도 바로 눌러 볼 수 있게 상단 메뉴에 Terms 탭으로"
# 그래서 Home 맨 아래에 있던 PCA 용어 + Data 1 용어 + Data 2 용어를 이 탭 한 곳에 모았다.
#
# 화면: 맨 위 안내 한 줄 -> 밑줄 탭 3개 (PCA / Data 1 / Data 2) -> 탭마다 접었다 펴는 용어 상자
#   용어 상자 = terms_box(), 용어 하나 = term()  (둘 다 R/ui_common.R)
#
# 용어 글은 아래 목록(terms_pca(), terms_data1(), terms_data2()) 한 곳에만 있다.
#   목록을 함수로 만든 이유: Shiny 는 R/ 파일을 알파벳 순서로 읽어서, 이 파일을 읽을 때는 아직
#   ui_common.R 의 term() 이 없다. 함수로 두면 화면을 만들 때(app.R) 불려서 문제가 없음.
#   Data 1 탭의 Our analysis 아래 용어 상자도 terms_data1() 을 그대로 쓴다 (글이 두 군데서 달라지지 않게).
#   Streamlit 쪽 같은 글: streamlit/app.py 의 TERMS (글을 고치면 같이 고치기)
# 그림은 build/build_term_images.R 로 한 번 만든 www/terms/*.png (앱이 켜질 때 다시 그리지 않음)
# 수식은 MathJax(LaTeX). withMathJax() 는 Explain PCA 탭(R/tab_explain.R)에 있고 페이지 전체에 적용됨
#   R 문자열이라 LaTeX 의 \ 는 \\ 로 씀. 기호: x = 사진, x̄ = 평균 신발, v_j = j번째 PC 방향, λ_j = 그 분산
# input/output ID 는 terms_ 로 시작
# ============================================================

# ---- PCA 용어 (안서연 작성, 김지우 보완): 쉬운 설명 -> 그림 -> 대표 수식 1개 ----
terms_pca <- function() list(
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
)

# ---- Data 1 용어 (리뷰 분석). Data 1 탭 Our analysis 아래에서도 이 목록을 씀 ----
terms_data1 <- function() list(
  "Negative review" = term(
    c("A review that our classifier judges as likely to be a 1-2 star review, using only its words.",
      "It learned which words go with low stars from 2018 reviews, where the star rating gives the answer.",
      "If the chance is above 50%, we count the review as negative.")),
  "Search spike (z)" = paste("How unusual a week's search interest was: the number of standard deviations",
                             "above the same weeks of earlier years. Larger z = bigger surprise jump.",
                             "The spike = the 4 weeks around each product's biggest z in spring 2020."),
  "TF-IDF" = paste("A way to turn text into numbers. A word gets a high score in a review when it appears often",
                   "in that review but rarely in other reviews, so common words like 'the' count for little."),
  "F1" = paste("A single accuracy score for finding negative reviews. It balances two questions: of the reviews",
               "we flagged, how many were really negative, and of the really negative ones, how many we found.",
               "0 = useless, 1 = perfect."),
  "AUC" = paste("Pick one negative and one positive review at random. AUC is the chance that the model",
                "gives the negative one the higher score. 0.5 = coin flip, 1 = always right."),
  "Odds ratio" = term(
    c("Odds compare negative reviews to the rest: 25 negative out of 100 gives odds 25 / 75 = 0.33.",
      "The odds ratio divides the odds after by the odds before. 1 means no change, above 1 means more negative.",
      "In our regression the 'before' is the same weeks one year earlier, and the change in blankets and cups is subtracted out."),
    img = "terms/odds_ratio.png"),
  "Holm correction" = paste("We ran 24 tests at once (6 products x 4 periods), so a few small p-values could appear by luck.",
                            "Holm makes the cut-off stricter depending on how many tests we ran (see Data 1, step 4, for a worked table).")
)

# ---- Data 2 용어 (10년 검색량 STL, 4개 지표) ----
terms_data2 <- function() list(
  "Google Trends index" = paste("Google's search interest for a word, scaled 0-100 within the chosen period (100 = the busiest week).",
                                "It is a relative index, not a count of searches. We average the weekly values into months."),
  "STL (trend + season + remainder)" = term(
    c("STL = Seasonal-Trend decomposition using Loess. It splits each search series into three parts:",
      "Trend = the slow change over years. Season = the pattern that repeats every 12 months (e.g. blankets every winter). Remainder = what is left, the surprise.",
      "Loess draws a smooth curve by fitting many small local lines."),
    formula = "\\[ \\text{searches}_t = \\text{trend}_t + \\text{season}_t + \\text{remainder}_t \\]"),
  "Intensity (x)" = paste("The biggest remainder in March-June 2020 divided by the biggest remainder in any non-2020 month.",
                          "Above 1 means spring 2020 was a bigger surprise than anything else in 11 years."),
  "Months above usual range" = paste("How many months of 2020 had a remainder above the 95th percentile of non-2020 remainders",
                                     "(0-12). The months need not be in a row."),
  "Seasonality (RMS)" = paste("Root mean square of the seasonal part in non-2020 months: the square root of the mean squared",
                              "seasonal values. Larger = bigger yearly ups and downs."),
  "Differencing" = paste("This month minus last month. It removes the slow trend but keeps the season,",
                         "which is why we use STL to see the surprise on its own.")
)

terms_ui <- function() {
  nav_panel("Terms", value = "terms", icon = icon("book-open"),
    tab_intro("New words on this site, in plain English.",
              "Pick a part, then click a word to open it. Each one has a short meaning, and some have a picture and a formula."),
    navset_underline(id = "terms_nav",
      nav_panel("PCA",    div(class = "mt-3", terms_box(terms_pca(), title = "PCA · shoe photos"))),
      nav_panel("Data 1", div(class = "mt-3", terms_box(terms_data1(), title = "Data 1 · Amazon reviews"))),
      nav_panel("Data 2", div(class = "mt-3", terms_box(terms_data2(), title = "Data 2 · 11 years of Google searches")))
    )
  )
}

# 다른 탭에서 "Terms" 링크를 누르면 그 파트의 용어 탭을 바로 연다
#   ids: 링크 id = 열 밑줄 탭 이름. 예) c(pca_go_terms = "PCA")
terms_server <- function(input, output, session) {
  links <- c(home_go_terms = "PCA", pca_go_terms = "PCA", data1_go_terms = "Data 1", data2_go_terms = "Data 2")
  lapply(names(links), function(id) observeEvent(input[[id]], {
    nav_select("main_nav", "terms"); nav_select("terms_nav", links[[id]])
  }))
}

# 작은 링크 한 줄 (탭 오른쪽 위): "New word? See Terms"
terms_link <- function(id) {
  div(class = "terms-link text-end small mt-2", actionLink(id, tagList(icon("book-open"), "New word? See Terms")))
}
