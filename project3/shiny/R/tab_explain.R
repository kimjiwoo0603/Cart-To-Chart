# ============================================================
# tab_explain.R  (담당: B 안서연)  - Explain PCA 탭
# ------------------------------------------------------------
# input/output ID는 모두 explain_ 로 시작
#
# selected$x()  Shoe Search에서 고른 사진 (4,096 벡터)
# selected$K()  Shoe Search의 K
# pca$mean      평균 신발                                   (1. Average)
# pca$scores    카탈로그 점수, pca$meta$category 로 색칠      (2. Score map)
# pca$rotation  eigenvector, 열 하나 = PC 하나 = eigenshoe   (3. Eigenshoes)
# pca$var_ratio PC별 분산 설명 비율                          (3. Eigenshoes, 5. Rebuild)
# get_scores(x, pca, K)    (4. Scores)
# reconstruct(x, pca, K)   (5. Rebuild)
# pca$k_accuracy           (6. Why K = 34?)
# data/category_accuracy.csv  6. 카테고리별 정확도 (build/build_category_accuracy.R 로 미리 계산)
# data/photo_brightness.csv   3. PC1 vs 사진 밝기 (build/build_photo_brightness.R 로 미리 계산)
# data/model_*.csv            7. 거리 방식의 한계와 모델 비교 (build/build_model_compare.R 로 미리 계산)
# data/rotation_*.csv         8. 회전 실험 (build/build_rotation.R 로 미리 계산)
# rotate_vec(), align_vec()   8. 회전·정렬 (R/rotation_helpers.R)
# vec_to_matrix(v)         64x64 행렬로 바꿔서 그림
#
# P3에서 추가 (안서연): 처음 보는 사람도 이해하도록 "의미와 용어"
#   - 단계마다 수식 카드 ("The math", MathJax). withMathJax() 는 이 탭에 있고 Home 탭 용어 박스의 수식도 이것으로 그려짐
#   - 6. Why K = 34?: 카테고리별 정확도 곡선
#   - 그래프마다 카드 아래 "What does this graph show?" 한두 줄 (plot_card footer)
#   - 2. Score map: PC score = PC 축 위의 좌표 (2차원 예시 그림), PC1/PC2 양 끝의 실제 카탈로그 사진 + 해석
#   - 3. Eigenshoes: eigenvector 정의, PC 하나를 골라 "평균 - 2sd / 평균 / 평균 + 2sd" 로 변화 보기 + 해석,
#                    PC1 vs 사진 밝기 상관 검정, PC1~PC6 과 밝기의 상관 비교
#   - 7. 75.5% is not good enough!: 거리 방식의 한계, PC score 로 kNN / LDA / 로지스틱 / MLP 교차검증 비교
#   - 8. Rotated shoes: 회전하면 정확도가 무너짐, 긴 축 정렬 + PCA 다시 계산으로 고치기
# 해석 문장의 근거: 그림을 직접 보고, 카테고리별 평균 점수와 간단한 특징(밝기, 어두운 면적, 높이)과의
#   상관을 확인함 (PC1 vs 밝기 r = -0.94, PC2 vs 높이 r = 0.75). PC4~6은 상관이 모두 0.2 이하라 이름을 붙이지 않음.
#
# [처음 읽는 사람을 위한 안내]
# 질문: PCA 가 신발 사진을 어떻게 숫자 몇 개로 줄이나? 각 PC 는 무슨 뜻인가? 정확도를 더 올릴 수 있나?
# 화면: 왼쪽 단계 목록 8개 + [Previous]/[Next] (버튼 동작은 app.R 의 step_nav_server)
#       단계 제목을 바꾸거나 단계를 더하면 app.R 의 step_nav_server() 목록도 같이 고쳐야 함
#   1. Average      평균 신발 + 고른 사진과의 차이
#   2. Score map    PC score = PC 축 위의 좌표 (예시 그림), PC1-PC2 평면에 2,000장 점 찍기,
#                   양 끝 사진으로 PC1/PC2 의미 보기
#   3. Eigenshoes   eigenshoe(고유벡터) 그림, PC 하나를 바꾸면 신발이 어떻게 변하나,
#                   PC1 vs 밝기 상관 검정, PC1~PC6 중 밝기와 가장 관련 있는 PC
#   4. Scores       고른 사진의 PC 점수 = weight(가중치). eigenshoe 를 얼마나 섞나
#   5. Rebuild      평균 + 점수 x eigenshoe 를 K개 더해 다시 그리기 (K 가 클수록 선명)
#   6. Why K = 34?  K 별 정확도, 카테고리별 정확도, 7단계로 넘어가는 다리 문장
#   7. 75.5% is not good enough!
#                   거리 방식의 한계 (밝기인 PC1 이 거리를 좌우함), 같은 PC score 로 학습한 모델 비교
#                   (5-fold 교차검증, MLP 가 가장 높음), 카테고리별 비교 (Sandals 가 가장 많이 오름)
#                   데이터: data/model_*.csv (build/build_model_compare.R, 약 15~20분)
#   8. Rotated shoes
#                   고른 사진을 회전·정렬한 예시, 각도별 정확도 (지금 PCA / 크기 정규화 / 긴 축 정렬),
#                   정렬 후 PCA 를 다시 계산해야 하는 이유, 한계
#                   데이터: data/rotation_*.csv (build/build_rotation.R, 약 3분), 함수: R/rotation_helpers.R
# score vs weight: 같은 숫자를 두 방향에서 부르는 말. 사진의 좌표 = score, 레시피의 양 = weight.
#
# 이 탭은 Shoe Search 에서 고른 사진과 K 를 그대로 받는다 (selected$x(), selected$K()).
# 그래서 Shoe Search 에서 사진을 바꾸면 여기 그림도 같이 바뀐다.
#
# 이런 걸 바꾸고 싶으면
#   - 그래프 아래 설명 문장  -> explain_ui 안 explain_note("읽는 법", "해석")
#   - 수식 카드             -> explain_ui 안 explain_math(...)
#   - 그래프 자체           -> explain_server 의 output$explain_이름
# ============================================================

library(ggplot2) # 2. Score map, 6. K 정확도 곡선

# 카드 아래 설명 ("What does this graph show?")
#   shows: 그래프가 무엇을 보여주는지 (읽는 법)
#   means: 그래프에서 보이는 것 = 해석 (숫자는 pca.rds 로 확인한 값)
# 제목 다음 줄부터 설명이 나오도록 div 로 나눔
explain_note <- function(shows, means = NULL) {
  tagList(
    div(tags$strong("What does this graph show?")),
    div(shows),
    if (!is.null(means)) div(class = "mt-2", tags$strong("What we see: "), means)
  )
}

# PC별 해석 (3. Eigenshoes 에서 고른 PC 아래에 표시)
explain_pc_meaning <- c(
  "PC1 is mostly about how dark and filled the shoe is. A high PC1 means a dark, low, wide shoe such as a slipper or loafer; a low PC1 means a light, thin shoe such as a white tall boot. Its scores follow overall brightness very closely (correlation -0.94), so PC1 is as much about colour as about shape. This is why bright shoes are sometimes mistaken for slippers.",
  "PC2 is about height. A high PC2 means the shoe covers the ankle or stands on a high heel (ankle boots, wedges, heeled sandals); a low PC2 means a flat, long shoe (ballet flats, moccasins, slides). Boots have the highest average PC2 and slippers the lowest.",
  "PC3 separates long, low shoes with a dark sole and toe (sneaker-like, high PC3) from shoes whose upper rises at the ankle (low PC3). Shoes score highest on average, boots lowest.",
  "PC4 to PC6 capture smaller, local details, such as whether the heel area is open or the top of the foot is covered. They explain only a few percent each and do not match one simple feature, so we do not give them a single name.",
  "PC4 to PC6 capture smaller, local details, such as whether the heel area is open or the top of the foot is covered. They explain only a few percent each and do not match one simple feature, so we do not give them a single name.",
  "PC4 to PC6 capture smaller, local details, such as whether the heel area is open or the top of the foot is covered. They explain only a few percent each and do not match one simple feature, so we do not give them a single name."
)

# 2. Score map 의 양 끝 사진 해석
#   low/high = 글머리 기호(bullet) 두 줄, note = 그 아래 한 줄 (없으면 NULL)
explain_end_meaning <- list(
  PC1 = list(
    low  = "Low PC1 (top row): light, thin shoes, mostly white tall boots.",
    high = "High PC1 (bottom row): dark, low, wide shoes, mostly slippers.",
    note = "PC1 reacts to brightness as much as to shape."),
  PC2 = list(
    low  = "Low PC2 (top row): flat, long shoes such as ballet flats and moccasins.",
    high = "High PC2 (bottom row): shoes that cover the ankle or stand on a high heel, such as ankle boots and wedges.",
    note = NULL)
)

# 단계별 수식 카드 ("The math")
#   수식은 MathJax(LaTeX)로 그린다. explain_ui() 안의 withMathJax() 가 MathJax 를 불러옴
#   R 문자열 안이라 LaTeX 의 \ 는 \\ 로 두 번 쓴다. \[ ... \] = 가운데 줄 수식, \( ... \) = 문장 속 수식
#   표기: n = 2,000 (카탈로그 사진 수), p = 4,096 (픽셀 수), x_i = i번째 사진 벡터, v_j = j번째 eigenvector
#   build/build_pca.R 의 prcomp(X, center = TRUE, scale. = FALSE) 와 pca_helpers.R 의 get_scores(), reconstruct() 와 같은 식
#   (김지우) 화면이 길어지지 않게 처음엔 접어 두고, 누르면 펼쳐짐 (accordion)
# 단계 이름 (왼쪽 목록, Previous/Next 버튼이 같은 이름을 씀. 단계를 바꾸면 여기만 고치면 됨)
explain_steps <- c("1. Average", "2. Score map", "3. Eigenshoes", "4. Scores", "5. Rebuild", "6. Why K = 34?",
                   "7. 75.5% is not good enough!", "8. Rotated shoes")

explain_math <- function(...) {
  accordion(open = FALSE, class = "mb-3",
    accordion_panel("The math (click to open)", icon = icon("square-root-variable"),
      # "\\[ ... \\]" 수식 글자는 fx() 로 감싸서 아래에 한국어 한 줄 도움말을 붙임 (R/ui_common.R)
      lapply(list(...), function(x) if (is.character(x) && startsWith(x, "\\[")) fx(x) else x)))
}

explain_ui <- function() {
  # 레이아웃(김지우): 한 화면에 한 단계만. 왼쪽 단계 목록 또는 아래 [Previous]/[Next] 로 이동
  #   각 단계 = 위 설명 한 단락 + 아래 그래프 카드
  #   단계 제목은 app.R 의 step_nav_server() 목록과 같아야 함 (바꾸면 app.R 도 같이)
  step <- function(title, text, ...) {
    nav_panel(title, div(class = "step-text", text), ...)
  }

  tabPanel("Explain PCA",
    withMathJax(),   # 수식(LaTeX) 표시용
    tab_intro("For the photo chosen in Shoe Search, how does PCA turn 4,096 pixels into a few scores and find the match?"),
    # navset_pill_list: 왼쪽에 세로 단계 목록, 오른쪽에 내용 (widths = 왼쪽 2칸, 오른쪽 10칸)
    navset_pill_list(id = "explain_steps", widths = c(2, 10), well = FALSE,
      step("1. Average", paste(
        "PCA starts from the average shoe, which is the pixel-by-pixel mean of all 2,000 catalogue photos.",
        "Everything after this works on how a photo differs from this average."),
        explain_math(
          p("Each photo is a row of 4,096 pixel values \\(x_i = (x_{i1}, \\dots, x_{i,4096})\\), each between 0 (black) and 255 (white).",
            "The average shoe is the mean of each pixel over the \\(n = 2{,}000\\) catalogue photos:"),
          "\\[ \\bar{x} = \\frac{1}{n} \\sum_{i=1}^{n} x_i \\]",
          p("Centering, the first step of PCA, subtracts this average from every photo:"),
          "\\[ \\tilde{x}_i = x_i - \\bar{x}, \\qquad \\tilde{X} = \\begin{pmatrix} \\tilde{x}_1 \\\\ \\vdots \\\\ \\tilde{x}_n \\end{pmatrix} \\in \\mathbb{R}^{2000 \\times 4096} \\]",
          p("We do not divide by each pixel's standard deviation, because every pixel already has the same unit (0 to 255).",
            "The right-hand picture below is \\(x - \\bar{x}\\) for the photo chosen in Shoe Search.")),
        layout_columns(col_widths = c(4, 8),
          plot_card("Average shoe", plotOutput("explain_mean", height = 220),
            footer = explain_note(
              "Each pixel is the mean brightness of that pixel over the 2,000 catalogue photos (dark = most shoes cover this pixel).",
              paste("The darkest part is the sole and the lower body, where almost every shoe has something.",
                    "The faint shape rising at the back comes from boots only, and the outline is blurry because",
                    "boots, sandals, shoes and slippers are averaged together. No real shoe looks like this."))),
          plot_card("My photo minus the average", plotOutput("explain_diff", height = 220),
            footer = explain_note(
              "Red pixels are brighter than the average shoe, blue pixels are darker, white pixels are the same.",
              paste("Large coloured areas mean this photo is far from a typical shoe. They usually appear around the ankle",
                    "(the photo is taller or lower than average) and over the whole body (the photo is darker or lighter",
                    "than average). These are the two differences that PC1 and PC2 pick up in the next steps."))))),
      step("2. Score map", paste(
        "Every catalogue shoe placed by its first two scores. PC1 and PC2 together explain 46% of the",
        "difference between shoes, so shoes that look alike tend to land close to each other."),
        # 점수 = 새 좌표: 2차원 예시 그림 (픽셀 2개짜리 사진이라고 생각). 수식을 펼치지 않아도 보이게 math 밖에 둠
        plot_card("What is a PC score?",
          p(strong("A PC score is a coordinate."), "The scores say where the photo sits in a new space whose axes are the PCs.",
            "Drop a perpendicular line from the photo onto each PC axis, and the point where it lands is the score on that PC.",
            "Because each axis is one PC direction, this coordinate also says how much of that direction the photo carries.",
            "Far out on the axis means the photo differs from the average shoe strongly in the way that PC describes,",
            "a negative score means it differs the opposite way, and a score near 0 means that PC says little about the photo.",
            "Reading the photo by these new coordinates instead of its pixels is all that PCA does."),
          why_title("What is a PC score? (2-pixel toy)"),
          plotOutput("explain_score_toy", height = 340),
          footer = explain_note(
            paste("A toy example with only 2 pixels \\((x_1, x_2)\\), already centered. Grey dots are other photos, and PC1 points",
                  "the way they spread out most. On the left, the dark dot is projected at right angles onto the PC1 and PC2 axes.",
                  "On the right, the same photo is drawn on the PC axes at its two scores."),
            paste("PCA does not move the photos; it only turns the axes we read them on. The map below is the right-hand",
                  "picture drawn for all 2,000 catalogue shoes, with each dot at its PC1 and PC2 scores. The real catalogue",
                  "works the same way, only with 4,096 pixel axes instead of 2."))),
        explain_math(
          p("The score of catalogue shoe \\(i\\) on PC \\(j\\) is the inner product (dot product) of the centered photo \\(\\tilde{x}_i\\)",
            "and the \\(j\\)-th eigenvector \\(v_j\\) (a list of 4,096 loadings, explained in Step 3).",
            "In other words, multiply the two pixel by pixel and add up all 4,096 products."),
          "\\[ z_{ij} = \\langle \\tilde{x}_i, v_j \\rangle = \\tilde{x}_i^{\\top} v_j = \\sum_{k=1}^{4096} (x_{ik} - \\bar{x}_k)\\, v_{kj} \\]",
          p("Because \\(\\lVert v_j \\rVert = 1\\), this inner product is the length of the projection of \\(\\tilde{x}_i\\) onto the direction \\(v_j\\),",
            "which is how far the photo lies from the average shoe along that PC. It is large and positive when the photo's difference",
            "from the average looks like the eigenshoe, negative when it looks like the opposite, and close to 0 when they are unrelated."),
          p("For all shoes and all PCs at once, with \\(V = (v_1, v_2, \\dots)\\):"),
          "\\[ Z = \\tilde{X} V \\]",
          p("Each dot on the map is one catalogue shoe drawn at \\((z_{i1}, z_{i2})\\), its scores on PC1 and PC2.")),
        plot_card("Catalogue on PC1 and PC2", plotOutput("explain_map", height = 420),
          footer = explain_note(
            paste("One dot is one catalogue shoe, coloured by category; the gold circle is the photo chosen in Shoe Search.",
                  "The % on each axis is how much of the shoe-to-shoe difference that PC explains."),
            paste("Boots stand apart most clearly. They fill the upper part of the map (92% of boots have PC2 above 0),",
                  "while sandals, shoes and slippers overlap in the lower part. Using only PC1 and PC2 and the nearest",
                  "category centre, 82% of boots are placed in the right category, against 36% to 43% for the other three.",
                  "Slippers and shoes lean to the right (high PC1), boots to the left."))),
        # 양 끝 실제 사진
        plot_card("What do the ends of PC1 and PC2 look like?",
          radioButtons("explain_ends_pc", NULL, choices = c("PC1", "PC2"), inline = TRUE),
          plotOutput("explain_ends", height = 300),
          uiOutput("explain_ends_text"),
          footer = explain_note(
            paste("The 5 catalogue shoes with the lowest score (top row) and the highest score (bottom row) on the chosen PC.",
                  "The number under each photo is that shoe's score."),
            paste("The two ends of each PC look clearly different, so each PC is a real visual difference between shoes,",
                  "not noise. PC1 runs from light, thin shoes to dark, wide ones; PC2 runs from flat shoes to ankle-high ones."))),
        # 두 그래프를 이어서 해석
        card(class = "accent",
          card_header("Putting the two together, why do boots stand apart?"),
          card_body(
            p("The ends of PC2 explain it. The highest-PC2 shoes are ankle boots and wedges, shoes whose upper",
              "rises above the ankle. Boots are the only category that almost always does this, so almost all of them",
              "get a high PC2 and move up on the score map. Of the 200 shoes with the highest PC2 (top 10%), 158 are boots;",
              "of the 200 with the lowest PC2, none are boots."),
            p("PC1 adds a second, weaker push to the left, because the lowest-PC1 shoes are white tall boots",
              "(130 of the 200 lowest-PC1 shoes are boots). So boots sit in the upper-left corner, away from the rest."),
            p("Sandals, shoes and slippers are all low and flat. They differ in smaller details (open toes, straps,",
              "a covered heel) that PC1 and PC2 do not capture, so they overlap on the map. Telling them apart needs",
              "more PCs, which is why Shoe Search uses K = 34 instead of 2.")))),
      # 두괄식: 질문 + 한 문장 답을 먼저, 그 뒤에 풀어서 설명
      step("3. Eigenshoes", tagList(
        tags$strong("What is an eigenshoe? An eigenshoe is an eigenvector of the catalogue photos, drawn as a picture."),
        br(),
        paste(
          "An eigenvector is a list of 4,096 numbers, one per pixel, that points in a direction in which shoe photos differ the most.",
          "Because it has one number per pixel, it can be put back into a 64x64 grid and shown as a picture. That picture is the eigenshoe.",
          "Each PC has its own eigenshoe. When a photo's score on a PC is high, the eigenshoe's red pixels get brighter",
          "and its blue pixels get darker.")),
        explain_math(
          p("PCA looks at the covariance matrix of the centered photos, a 4,096 x 4,096 table of how each pair of pixels varies together:"),
          "\\[ S = \\frac{1}{n-1} \\tilde{X}^{\\top} \\tilde{X} \\]",
          p("The eigenvectors \\(v_j\\) of \\(S\\) are the eigenshoes, and the eigenvalues \\(\\lambda_j\\) say how much the scores vary along them:"),
          "\\[ S\\, v_j = \\lambda_j v_j, \\qquad \\lVert v_j \\rVert = 1, \\qquad \\lambda_1 \\ge \\lambda_2 \\ge \\dots \\ge 0 \\]",
          p("PC1 is the direction with the largest variance of scores; each later PC is the largest-variance direction",
            "at right angles to all earlier ones:"),
          "\\[ v_1 = \\arg\\max_{\\lVert v \\rVert = 1} \\operatorname{Var}(\\tilde{X} v), \\qquad v_j^{\\top} v_k = 0 \\ (j \\ne k) \\]",
          p("The % next to each PC is its share of the total variance, and the pictures in 'What does one PC change?'",
            "add or subtract two standard deviations \\(\\sqrt{\\lambda_j}\\) of the scores:"),
          "\\[ \\text{explained}_j = \\frac{\\lambda_j}{\\sum_{k} \\lambda_k}, \\qquad \\bar{x} \\pm 2\\sqrt{\\lambda_j}\\, v_j \\]"),
        plot_card("The first six eigenshoes", plotOutput("explain_eigen", height = 380),
          footer = explain_note(
            paste("Each picture is one eigenvector (its loadings). Red = positive loading, blue = negative, white = close to 0.",
                  "The % is how much of the shoe-to-shoe difference that PC explains."),
            paste("PC1 is almost one colour over the whole shoe, so it changes the whole shoe at once (darker or lighter).",
                  "PC2 has opposite colours at the ankle and at the toe and heel, so it trades height against length.",
                  "From PC3 on the colours break into smaller patches, so later PCs change only parts of the shoe."))),
        # PC 하나를 골라 평균 신발에 더하고 빼 보기
        plot_card("What does one PC change?",
          selectInput("explain_pc", "Pick a PC", choices = paste0("PC", 1:6), width = "200px"),
          plotOutput("explain_pc_change", height = 230),
          p(textOutput("explain_pc_text")),
          footer = explain_note(
            paste("The average shoe with this eigenshoe subtracted (left) or added (right), at 2 standard deviations",
                  "of the catalogue's scores. Moving from left to right is what a higher score on this PC looks like."),
            paste("For PC1 and PC2 the left and right shoes look like different kinds of shoes (a tall light boot vs",
                  "a dark slipper; a flat shoe vs an ankle boot). For PC4 to PC6 the change is small and local,",
                  "which matches their small % of explained difference."))),
        # PC1 과 사진 밝기 (data/photo_brightness.csv, build/build_photo_brightness.R 로 미리 계산)
        plot_card("Is PC1 just brightness?", plotOutput("explain_bright", height = 360),
          footer = tagList(
            explain_note(
              paste("Each dot is one catalogue photo, with its brightness (the mean of its 4,096 pixels, 0 = black, 255 = white)",
                    "against its PC1 score and coloured by category. The black line is the straight-line fit."),
              textOutput("explain_bright_text", container = span)),
            # 위 문장에 나온 두 통계량의 짧은 설명
            div(class = "mt-3 small",
              div("* ", tags$strong("Pearson correlation coefficient (r)"), " : how closely two values move together along a",
                  "straight line, from -1 to 1. Close to 1 or -1 means the dots lie near one line, and 0 means no straight-line",
                  "relation. The sign gives the direction, so r is negative here because a brighter photo gets a lower PC1 score.",
                  "\\( r = \\frac{\\text{cov}(x, y)}{s_x \\, s_y} \\)"),
              div(class = "mt-1", "* ", tags$strong("R squared (\\(R^2\\))"), " : the share of the differences in PC1 scores",
                  "that the straight line on brightness explains, from 0 to 1. With one variable it is simply \\(r^2\\), so",
                  "r = -0.94 gives about 0.89, meaning 89% of the PC1 differences follow brightness and the other 11%",
                  "come from something else, mostly shape.")))),
        # 밝기와의 상관을 PC1 ~ PC6 에서 비교 (PC1 이 가장 큰지 참고로 확인)
        plot_card("Which PC follows brightness?", plotOutput("explain_bright_pcs", height = 300),
          footer = explain_note(
            paste("Each bar is the size of the correlation |r| between photo brightness and the scores on one PC,",
                  "with its 95% confidence interval. The number on each bar is r with its sign."),
            textOutput("explain_bright_pcs_text", container = span))),
        plot_card("How much each PC explains", plotOutput("explain_scree", height = 240),
          footer = explain_note(
            "The bars show the % of the shoe-to-shoe difference each PC explains, and the line shows the running total.",
            paste("PC1 alone explains 30.3% and PC1 + PC2 46%. From PC12 on, each PC adds less than 1%.",
                  "The first 10 PCs explain 69%, the first 34 explain 82%, and all 100 stored PCs 90%,",
                  "so a few dozen scores keep most of the information in 4,096 pixels.")))),
      step("4. Scores", paste(
        "A score says how much of each eigenshoe is in this photo. These K numbers replace the",
        "4,096 pixels and are what Shoe Search compares to find the closest shoes."),
        explain_math(
          p("The photo chosen in Shoe Search, \\(x\\), gets its scores the same way as the catalogue shoes (Step 2), as the inner product",
            "of the centered photo with each eigenvector, using the average and eigenvectors of the catalogue. Only the first \\(K\\) PCs are kept:"),
          "\\[ z_j = \\langle x - \\bar{x}, v_j \\rangle = (x - \\bar{x})^{\\top} v_j, \\quad j = 1, \\dots, K \\qquad \\Longleftrightarrow \\qquad z = V_K^{\\top} (x - \\bar{x}) \\in \\mathbb{R}^{K} \\]",
          p("Shoe Search then measures how far the photo is from each catalogue shoe \\(i\\) using these \\(K\\) numbers",
            "instead of 4,096 pixels (Euclidean distance):"),
          "\\[ d(x, x_i) = \\lVert z - z_i \\rVert = \\sqrt{\\sum_{j=1}^{K} (z_j - z_{ij})^2} \\]"),
        plot_card("My photo as K scores", plotOutput("explain_scores", height = 280),
          footer = explain_note(
            "One bar per PC. Red = positive score, blue = negative score.",
            paste("The first few bars are usually the longest, because the first PCs carry the biggest differences",
                  "between shoes. A long red PC1 bar means a dark, wide shoe; a long red PC2 bar means an ankle-high shoe.",
                  "Two photos with similar bars are what Shoe Search calls look-alikes.")))),
      step("5. Rebuild", paste(
        "Reconstruction rebuilds a photo as the average shoe plus score x eigenshoe, using only the first K PCs.",
        "More PCs give a closer copy of the original."),
        explain_math(
          p("Reconstruction runs the score formula backwards. It starts from the average shoe and adds each eigenshoe",
            "times its score, for the first \\(K\\) PCs:"),
          "\\[ \\hat{x}^{(K)} = \\bar{x} + \\sum_{j=1}^{K} z_j\\, v_j = \\bar{x} + V_K z \\]",
          p("The % under each picture is the share of the catalogue's variance kept by the first \\(K\\) PCs:"),
          "\\[ \\frac{\\lambda_1 + \\dots + \\lambda_K}{\\sum_{k} \\lambda_k} \\]",
          p("With all PCs, \\(\\hat{x}\\) equals the original photo exactly; fewer PCs give a smoother copy.")),
        plot_card("Rebuilding my photo from K PCs", plotOutput("explain_rebuild", height = 240),
          footer = explain_note(
            paste("Left is the original; the others are rebuilt from the first K PCs. The % is how much of the catalogue's",
                  "shoe-to-shoe difference those K PCs explain. Star = K chosen in Shoe Search."),
            paste("Already with 5 PCs (60%) the blurry outline usually shows what kind of shoe it is, because the first PCs",
                  "hold the overall shape and darkness. Going to 34 PCs (82%) sharpens the edges and the darker parts.",
                  "Even 100 PCs (90%) miss fine texture such as laces and patterns, but those details are not needed",
                  "to find the category.")))),
      # K별 정확도 곡선 (pca$k_accuracy)
      step("6. Why K = 34?", paste(
        "We searched every catalogue shoe against the other 1,999 (leaving itself out)",
        "and counted how often the predicted category was right, for each K.",
        "Too few PCs miss shape details; too many add pixel noise to the distance."),
        explain_math(
          p("For each \\(K\\), every catalogue shoe \\(i\\) is searched against the other 1,999 shoes. Its predicted category",
            "\\(\\hat{y}_i^{(K)}\\) is the most common category among its 5 nearest shoes (distance from Step 4).",
            "Accuracy is the share of shoes whose prediction matches the true category \\(y_i\\):"),
          "\\[ \\text{Acc}(K) = \\frac{1}{n} \\sum_{i=1}^{n} \\mathbf{1}\\big[\\hat{y}_i^{(K)} = y_i\\big] \\]",
          p("The best \\(K\\) is the one with the highest accuracy:"),
          "\\[ K^{*} = \\arg\\max_{K \\in \\{1, \\dots, 100\\}} \\text{Acc}(K) = 34 \\]",
          p("The accuracy for one category \\(c\\) (Boots, Sandals, Shoes or Slippers) uses only the \\(n_c = 500\\)",
            "photos of that category. Because every category has 500 photos, \\(\\text{Acc}(K)\\) is the mean of the four:"),
          "\\[ \\text{Acc}_c(K) = \\frac{1}{n_c} \\sum_{i:\\, y_i = c} \\mathbf{1}\\big[\\hat{y}_i^{(K)} = y_i\\big], \\qquad \\text{Acc}(K) = \\frac{1}{4} \\sum_{c} \\text{Acc}_c(K) \\]"),
        h3(class = "text-primary", textOutput("explain_kacc_pct")),
        p(textOutput("explain_kacc_text")),
        plot_card("Overall accuracy by K", plotOutput("explain_kacc", height = 340),
          footer = explain_note(
            paste("Each line is one way of searching (distance x prediction rule). Gold line = K chosen in Shoe Search,",
                  "dashed line = the K with the highest accuracy."),
            paste("With 1 PC the search is right only about 30% of the time, close to guessing among 4 categories (25%).",
                  "Accuracy climbs quickly to about 69% at K = 10 and peaks at 75.5% at K = 34 (Euclidean, top-5 majority),",
                  "then drops slightly (73.6% at K = 100). Cosine distance gives almost the same curve (best 75.3% at K = 44),",
                  "so the number of PCs matters much more than the choice of distance."))),
        # 카테고리별 정확도 (data/category_accuracy.csv, build/build_category_accuracy.R 로 미리 계산)
        plot_card("Accuracy by K for each category", plotOutput("explain_cat_acc", height = 340),
          footer = explain_note(
            paste("The same search as above (Euclidean distance, top-5 majority), with accuracy counted separately for the",
                  "500 photos of each category. Gold line = K chosen in Shoe Search, dashed line = the best overall K."),
            paste("Boots jump from 41% to 81% with only 2 PCs, which matches Step 2, where PC2 (does the shoe rise above the ankle?)",
                  "was enough to pick out boots. The other three categories need many more PCs because they differ in smaller",
                  "details; at K = 34 shoes and slippers reach about 75% and sandals only 58%. More PCs do not help every",
                  "category. Sandals are best at K = 18 (59%) and fall to 49% at K = 100, while slippers keep improving to 79%.",
                  "So K = 34 is the best balance across categories, not the best K for each one."))),
        # 7단계로 넘어가는 다리 문장
        card(class = "accent",
          card_body(
            p(strong("Is 75.5% good enough?"), "It means one catalogue shoe in four still gets the wrong category,",
              "and almost half of the sandals do. Step 7 asks whether a smarter way of using the same scores can do better.")))),

      # 7. 거리 방식의 한계 + PC score 로 모델 학습 (build/build_model_compare.R 로 미리 계산)
      step("7. 75.5% is not good enough!", tagList(
        tags$strong("Can we beat 75.5% with the same 34 scores? Yes, by letting a model learn which scores matter."),
        br(),
        paste(
          "Shoe Search finds the 5 closest shoes by Euclidean distance, which adds up the differences on every PC with the",
          "same weight. It never learns which PCs tell the categories apart. Below we first show where this goes wrong,",
          "then feed the scores into trained models and compare them fairly.")),
        explain_math(
          p("With scores \\(z_i\\), the expected squared distance between two random catalogue shoes splits over the PCs.",
            "Each PC takes a share equal to its variance \\(\\lambda_j\\), whatever it says about the category."),
          "\\[ \\mathbb{E}\\,\\lVert z_a - z_b \\rVert^2 = 2 \\sum_{j=1}^{K} \\lambda_j, \\qquad \\text{share of PC } j = \\frac{\\lambda_j}{\\sum_{k=1}^{K} \\lambda_k} \\]",
          p("How much a PC knows about the category is measured by \\(\\eta^2\\), the share of its score variance explained",
            "by the category means \\(\\bar{z}_{cj}\\) (the \\(R^2\\) of a one-way ANOVA)."),
          "\\[ \\eta_j^2 = \\frac{\\sum_{c} n_c (\\bar{z}_{cj} - \\bar{z}_{j})^2}{\\sum_{i} (z_{ij} - \\bar{z}_{j})^2} \\]",
          p("The neural network (MLP) learns its own weights. Each of 32 hidden units mixes the \\(K\\) standardised scores,",
            "bends the result with a sigmoid \\(\\sigma\\), and the output layer turns the 32 values into probabilities",
            "for the 4 categories."),
          "\\[ h = \\sigma(W_1 z + b_1), \\qquad P(\\text{category} = c \\mid z) = \\operatorname{softmax}(W_2 h + b_2)_c \\]",
          p("All models are compared by 5-fold cross-validation. The photos are split into 5 groups with 100 of each",
            "category. Each group is predicted once by a model trained on the other 4 groups, and the PCA itself is also",
            "recomputed from those 4 groups so the test photos never shape the PCs.")),
        plot_card("Where does the distance look?", plotOutput("explain_dist_share", height = 320),
          footer = explain_note(
            paste("For PC1 to PC10, the grey bar is the share of the Euclidean distance (K = 34) that comes from that PC,",
                  "and the orange bar is how much of that PC is explained by the category (\\(\\eta^2\\))."),
            textOutput("explain_dist_text", container = span))),
        plot_card("Distance vs trained models", plotOutput("explain_model_cv", height = 360),
          footer = explain_note(
            paste("Each line is one way of predicting the category from the first K scores, measured by 5-fold",
                  "cross-validation. The error bars show plus and minus one standard deviation over the 5 folds."),
            textOutput("explain_model_text", container = span))),
        plot_card("Which categories gain?", plotOutput("explain_model_cat", height = 300),
          footer = explain_note(
            "Accuracy for each category at K = 34, for the current search (kNN-5) and the neural network (MLP).",
            textOutput("explain_model_cat_text", container = span))),
        card(class = "accent",
          card_header("What this means"),
          card_body(
            p("The gain does not come from using a model as such. LDA and logistic regression draw straight boundaries",
              "between the categories and do worse than the current search, so the categories are not separated by straight",
              "lines in PC space. The neural network wins because it does two things at once. It learns how much each PC",
              "matters, and it draws curved boundaries."),
            p("Keep the size of the gain in mind. It is about 3 to 4 points overall, while the folds differ by 1 to 2 points.",
              "The network settings were fixed once and not tuned. Cross-validated accuracy for the current search is lower",
              "than the 75.5% in Step 6 because each model sees only 1,600 training photos and its own PCA.")))),

      # 8. 회전된 신발 (build/build_rotation.R 로 미리 계산, 정렬 함수는 R/rotation_helpers.R)
      step("8. Rotated shoes", tagList(
        tags$strong("What if the photo is tilted? PCA on raw pixels breaks down, but lining the shoe up first fixes it."),
        br(),
        paste(
          "Every catalogue photo shows a shoe standing upright, side on. PCA compares pixels at fixed positions, so a",
          "tilted shoe puts its dark pixels in places no catalogue shoe uses. Here we rotate photos on purpose, see how",
          "far accuracy falls, and try a fix that keeps PCA.")),
        plot_card("Rotate, then line up", plotOutput("explain_rot_examples", height = 300),
          footer = explain_note(
            paste("Top row: the photo chosen in Shoe Search rotated by each angle. Bottom row: the same photo after",
                  "lining it up (long axis made horizontal, sole at the bottom, then resized to the same box)."),
            paste("Whatever the angle, the lined-up photos look almost the same. That is why a search on lined-up photos",
                  "does not care how the photo was tilted."))),
        explain_math(
          p("The long axis is found with a small PCA on the positions of the shoe's pixels. Each pixel at column \\(x\\)",
            "and row \\(y\\) gets a weight \\(w = 255 - \\text{pixel value}\\), so dark shoe pixels count and the white",
            "background does not (weights below 30 are set to 0). With the weighted centre \\((\\bar{x}, \\bar{y})\\),"),
          "\\[ C = \\frac{1}{\\sum w} \\begin{pmatrix} \\sum w (x - \\bar{x})^2 & \\sum w (x - \\bar{x})(y - \\bar{y}) \\\\ \\sum w (x - \\bar{x})(y - \\bar{y}) & \\sum w (y - \\bar{y})^2 \\end{pmatrix} \\]",
          p("The first eigenvector \\(e = (e_x, e_y)\\) of \\(C\\) is the direction in which the pixels spread most,",
            "from toe to heel. The photo is rotated by \\(-\\theta\\), with"),
          "\\[ \\theta = \\operatorname{atan2}(e_y, e_x) \\]",
          p("An eigenvector has no fixed sign, so the shoe may end up upside down. The photo is turned a further 180 degrees",
            "if its upper half is heavier than its lower half, because the sole is the darkest part.")),
        plot_card("Accuracy by rotation angle", plotOutput("explain_rot_acc", height = 360),
          footer = explain_note(
            paste("600 catalogue photos were rotated by each angle and searched against the catalogue (K = 34, Euclidean,",
                  "top-5 majority, leaving the photo itself out). The dotted line is guessing among 4 categories (25%)."),
            textOutput("explain_rot_text", container = span))),
        plot_card("Do we need a new PCA after lining up?", plotOutput("explain_rot_refit", height = 300),
          footer = explain_note(
            paste("Both bars line up the catalogue and the rotated photos in the same way. Orange recomputes the PCA",
                  "from the lined-up catalogue; grey keeps the original average shoe and eigenshoes."),
            textOutput("explain_rot_refit_text", container = span))),
        card(class = "accent",
          card_header("Limits of lining up"),
          card_body(
            tags$ul(
              tags$li("Upright photos lose a little (about 2 points at 0 degrees). Standing upright and size were clues too.",
                      "A tall boot is taller than it is long, and lining up lays it down and resizes it like every other shoe."),
              tags$li("Round shoes have no clear long axis, so a small change in the photo can swing the angle a lot."),
              tags$li("The rule that the sole is the darker half can fail, for example for a shoe with a thin, light sole,",
                      "and then the shoe is lined up upside down."),
              tags$li("Rotation never mirrors a photo, so a shoe whose toe points the other way than the catalogue's",
                      "is not handled.")))))
    ),
    # 단계 이동 버튼 (내용 바로 아래)
    #   첫 단계엔 Previous, 마지막 단계엔 Next step 이 안 보임 (R/ui_common.R 의 step_buttons)
    step_buttons("explain_steps", explain_steps, "explain_prev", "explain_next")
  )
}

# 4,096 벡터를 흑백 사진으로 그리는 함수 (여러 단계에서 재사용)
plot_shoe <- function(v, main = "") {
  m <- vec_to_matrix(v)
  image(t(m)[, 64:1], col = gray.colors(256, 0, 1), axes = FALSE, asp = 1, main = main)
}

# 음수/양수가 섞인 벡터를 파랑(-) ~ 흰색(0) ~ 빨강(+)으로 그리는 함수
# - eigenshoe(3. Eigenshoes)와 사진 - 평균(1. Average)에서 재사용
# - zlim을 0 기준 대칭(-lim ~ +lim)으로 잡아야 흰색이 정확히 0이 됨
# - 그리는 방향(t(m)[, 64:1])은 plot_shoe와 똑같이 맞춤
# - lim: 색 범위. 안 주면 그 벡터의 최댓값 기준 (eigenshoe)
#        1. Average 에서는 255로 고정해서 사진끼리 색 진하기를 비교할 수 있게 함
plot_signed <- function(v, main = "", lim = max(abs(v))) {
  m <- vec_to_matrix(v)
  if (lim == 0) lim <- 1 # 전부 0이면 zlim 에러 방지
  cols <- colorRampPalette(c("blue", "white", "red"))(255)
  image(t(m)[, 64:1], col = cols, zlim = c(-lim, lim),
        axes = FALSE, asp = 1, main = main)
}


explain_server <- function(input, output, session, pca, selected) {
  output$explain_mean <- renderPlot({
    par(mar = c(1, 1, 1, 1))
    plot_shoe(pca$mean)
  })

  # 1. Average: 내 사진 / 평균 신발 / 둘의 차이를 나란히
  # selected$x()가 바뀌면(사진을 바꾸면) 자동으로 다시 그려짐
  output$explain_diff <- renderPlot({
    x <- selected$x()
    req(x)                                       # 사진이 아직 없으면 멈춤 (업로드 전 등)
    d <- x - pca$mean                            # 칸별 밝기 차이 (-255 ~ +255)
    par(mfrow = c(1, 3), mar = c(1, 1, 2, 1))
    plot_shoe(x, "My photo")
    plot_shoe(pca$mean, "Average shoe")
    plot_signed(d, "Photo - average", lim = 255) # 255 고정: 사진끼리 비교 가능
  })

  # 2. Score map
  # 카탈로그 2,000장의 PC1, PC2 점수는 변하지 않으니 표를 한 번만 만들어 둠
  score_df <- data.frame(
    PC1      = pca$scores[, 1],
    PC2      = pca$scores[, 2],
    category = pca$meta$category
  )
  pc1_pct <- round(pca$var_ratio[1] * 100, 1)
  pc2_pct <- round(pca$var_ratio[2] * 100, 1)

  # 2. Score map / The math: PC score = PC 축 위의 좌표 (2차원 예시, 실제 데이터 아님)
  #   PC1 은 30도 방향, 예시 사진은 PC1 score 2.0, PC2 score 1.5 가 되게 둠
  output$explain_score_toy <- renderPlot({
    th <- pi / 6
    v1 <- c(cos(th), sin(th)); v2 <- c(-sin(th), cos(th))           # 길이 1, 서로 직각
    set.seed(20261201)
    toy_z <- cbind(rnorm(60, 0, 1.4), rnorm(60, 0, 0.55))            # 다른 사진들의 (PC1, PC2) score
    toy_x <- toy_z %*% rbind(v1, v2)                                  # 픽셀 좌표 (x1, x2)
    z <- c(2.0, 1.5); x <- z[1] * v1 + z[2] * v2                      # 예시 사진
    navy <- "#111111"; orange <- "#FF9900"; lim <- c(-3.2, 3.2)   # (김지우) 남색 대신 검정 (앱 색에 맞춤)
    right_angle <- function(foot, along, toward, s = 0.15)            # 직각 표시
      lines(rbind(foot + s * along, foot + s * along + s * toward, foot + s * toward), col = orange)

    par(mfrow = c(1, 2), mar = c(0.5, 0.5, 2.5, 0.5), xpd = NA, cex = 1.15)
    # 왼쪽: 원래 픽셀 축 위에 PC 축
    plot(NA, xlim = lim, ylim = lim, asp = 1, axes = FALSE, xlab = "", ylab = "",
         main = "Pixel axes, with the PC axes drawn in")
    points(toy_x, pch = 19, col = "gray80", cex = 0.8)
    arrows(lim[1], 0, lim[2], 0, length = 0.08, col = "gray40"); text(lim[2], 0, expression(x[1]), pos = 4, col = "gray40")
    arrows(0, lim[1], 0, lim[2], length = 0.08, col = "gray40"); text(0, lim[2], expression(x[2]), pos = 3, col = "gray40")
    arrows(-3 * v1[1], -3 * v1[2], 3 * v1[1], 3 * v1[2], length = 0.1, lwd = 2, col = navy)
    arrows(-3 * v2[1], -3 * v2[2], 3 * v2[1], 3 * v2[2], length = 0.1, lwd = 2, col = navy)
    text(3.25 * v1[1], 3.25 * v1[2], "PC1", font = 2, col = navy)
    text(3.25 * v2[1], 3.25 * v2[2], "PC2", font = 2, col = navy)
    f1 <- z[1] * v1; f2 <- z[2] * v2                                  # 두 축 위로 내린 수선의 발
    segments(x[1], x[2], f1[1], f1[2], lty = 2, lwd = 2, col = orange)
    segments(x[1], x[2], f2[1], f2[2], lty = 2, lwd = 2, col = orange)
    right_angle(f1, -v1, v2); right_angle(f2, -v2, v1)
    points(rbind(f1, f2), pch = 19, col = orange)
    points(x[1], x[2], pch = 19, cex = 1.8, col = navy)
    text(f1[1], f1[2], "2.0", pos = 4, offset = 0.6, col = orange, font = 2)
    text(f2[1], f2[2], "1.5", pos = 2, offset = 0.6, col = orange, font = 2)

    # 오른쪽: PC 축을 가로·세로로 놓은 새 좌표
    plot(NA, xlim = lim, ylim = lim, asp = 1, axes = FALSE, xlab = "", ylab = "",
         main = "The same photo on the PC axes")
    points(toy_z, pch = 19, col = "gray80", cex = 0.8)
    arrows(lim[1], 0, lim[2], 0, length = 0.1, lwd = 2, col = navy); text(lim[2], 0, "PC1", pos = 4, font = 2, col = navy)
    arrows(0, lim[1], 0, lim[2], length = 0.1, lwd = 2, col = navy); text(0, lim[2], "PC2", pos = 3, font = 2, col = navy)
    segments(z[1], z[2], z[1], 0, lty = 2, lwd = 2, col = orange)
    segments(z[1], z[2], 0, z[2], lty = 2, lwd = 2, col = orange)
    right_angle(c(z[1], 0), c(-1, 0), c(0, 1)); right_angle(c(0, z[2]), c(0, -1), c(1, 0))
    points(rbind(c(z[1], 0), c(0, z[2])), pch = 19, col = orange)
    points(z[1], z[2], pch = 19, cex = 1.8, col = navy)
    text(z[1], 0, "PC1 score = 2.0", pos = 1, offset = 0.7, col = orange, font = 2)
    text(0, z[2], "PC2 score = 1.5", pos = 2, offset = 0.5, col = orange, font = 2)
  })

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
      coord_equal() +      # 가로·세로 눈금 간격을 같게 -> 눈에 보이는 거리 = 실제 거리
      labs(x = paste0("PC1 (", pc1_pct, "%)"),
           y = paste0("PC2 (", pc2_pct, "%)"),
           color = "Category",
           title = "Catalogue on PC1-PC2 (gold = my photo)") +
      theme_minimal(base_size = 14)
  })

  # 2. Score map: PC1/PC2 양 끝 실제 사진
  # 점수가 가장 낮은 5장, 가장 높은 5장. 사진은 앱을 켤 때 한 번만 읽어 둠 (PC 2개 x 10장 = 20장)
  n_end <- 5
  ends <- lapply(1:2, function(i) {
    o   <- order(pca$scores[, i])
    idx <- c(head(o, n_end), rev(tail(o, n_end)))   # 낮은 5장, 높은 5장(가장 높은 것부터)
    list(idx   = idx,
         photo = lapply(pca$meta$id[idx], function(id) read_shoe(sprintf("data/shoes/%04d.png", id))))
  })
  names(ends) <- c("PC1", "PC2")

  output$explain_ends <- renderPlot({
    e <- ends[[input$explain_ends_pc]]
    i <- match(input$explain_ends_pc, c("PC1", "PC2"))
    par(mfrow = c(2, n_end), mar = c(2, 0.5, 2, 0.5), oma = c(0, 4, 0, 0))
    for (j in seq_along(e$idx)) {
      k <- e$idx[j]
      plot_shoe(e$photo[[j]], pca$meta$category[k])
      mtext(round(pca$scores[k, i]), side = 1, line = 0.5, cex = 0.9)
    }
    mtext(c(paste("High", input$explain_ends_pc), paste("Low", input$explain_ends_pc)),
          side = 2, outer = TRUE, at = c(0.25, 0.75), line = 1, font = 2)
  })

  # 양 끝 사진 해석: 낮은 쪽/높은 쪽은 글머리 기호, 덧붙일 말은 그 아래 한 줄
  output$explain_ends_text <- renderUI({
    m <- explain_end_meaning[[input$explain_ends_pc]]
    tagList(
      tags$ul(class = "mb-2", tags$li(m$low), tags$li(m$high)),
      if (!is.null(m$note)) p(m$note)
    )
  })

  # 3. Eigenshoes
  # pca$rotation[, i] = i번째 PC (숫자 4,096개 = 64x64 사진 한 장)
  # 선택한 사진과 상관없으므로 앱을 켤 때 한 번만 그려짐
  output$explain_eigen <- renderPlot({
    par(mfrow = c(2, 3), mar = c(1, 1, 2, 1))    # 2행 3열로 나란히
    for (i in 1:6) {
      pct <- round(pca$var_ratio[i] * 100, 1)    # 0.3035 -> 30.3
      plot_signed(pca$rotation[, i], paste0("PC", i, " (", pct, "%)"))
    }
  })

  # 3. Eigenshoes: 고른 PC 하나를 평균 신발에 빼고 더하기
  # 평균 + c x sd x eigenvector. sd = 카탈로그 점수의 표준편차, c = -2, +2
  # 0~255 밖으로 나가는 값은 잘라서 그림
  output$explain_pc_change <- renderPlot({
    i <- match(input$explain_pc, paste0("PC", 1:6))
    req(i)
    s <- sd(pca$scores[, i])
    r <- pca$rotation[, i]
    clip <- function(v) pmin(pmax(v, 0), 255)
    par(mfrow = c(1, 4), mar = c(1, 1, 2, 1))
    plot_signed(r, paste0(input$explain_pc, " eigenshoe"))
    plot_shoe(clip(pca$mean - 2 * s * r), "Low score (-2 sd)")
    plot_shoe(pca$mean, "Average shoe")
    plot_shoe(clip(pca$mean + 2 * s * r), "High score (+2 sd)")
  })

  # 3. Eigenshoes: PC1 score vs 사진 밝기
  # 밝기는 사진을 다 읽어야 해서 미리 계산한 CSV 를 앱을 켤 때 한 번만 읽음 (없으면 안내 문구)
  bright_path <- "data/photo_brightness.csv"
  bright <- if (file.exists(bright_path)) read.csv(bright_path) else NULL
  if (!is.null(bright)) {
    bright_df <- data.frame(brightness = bright$brightness[match(pca$meta$id, bright$id)],
                            PC1 = pca$scores[, 1], category = pca$meta$category)
    bt <- cor.test(bright_df$PC1, bright_df$brightness)          # Pearson 상관 + 95% 신뢰구간
    r_within <- sapply(split(bright_df, bright_df$category),     # 카테고리 안에서의 상관
                       function(d) cor(d$PC1, d$brightness))
    # PC1 방향과 "모든 픽셀에 같은 가중치 = 순수 밝기 방향"의 cos 유사도 (둘 다 길이 1)
    cos_b <- sum(pca$rotation[, 1] * rep(1 / sqrt(4096), 4096))
    # PC1 ~ PC6 각각과 밝기의 상관 + 95% 신뢰구간. 막대는 크기 |r| 로 비교
    #   신뢰구간이 0 을 지나면 |r| 의 구간은 0 부터 (부호가 정해지지 않으므로)
    bright_pcs <- do.call(rbind, lapply(1:6, function(j) {
      t_ <- cor.test(pca$scores[, j], bright_df$brightness)
      ci <- t_$conf.int
      data.frame(PC = paste0("PC", j), r = unname(t_$estimate),
                 lo = if (ci[1] < 0 && ci[2] > 0) 0 else min(abs(ci)), hi = max(abs(ci)))
    }))
    bright_pcs$PC <- factor(bright_pcs$PC, levels = bright_pcs$PC)
    # PC score 끼리는 상관이 0 이라, 모든 PC 의 r^2 를 더하면 1 (밝기 차이를 PC 들이 나눠 가짐)
    r2_all <- sum(cor(pca$scores, bright_df$brightness)^2)
  }

  output$explain_bright <- renderPlot({
    validate(need(!is.null(bright),
      "data/photo_brightness.csv is missing. Run build/build_photo_brightness.R first."))
    ggplot(bright_df, aes(x = brightness, y = PC1)) +
      geom_point(aes(color = category), alpha = 0.5, size = 1.5) +
      geom_smooth(method = "lm", formula = y ~ x, se = FALSE, color = "black", linewidth = 1) +
      scale_color_manual(values = c(Boots = "#1b9e77", Sandals = "#d95f02",   # 2. Score map 과 같은 색
                                    Shoes = "#7570b3", Slippers = "#e7298a")) +
      labs(x = "Photo brightness (mean of 4,096 pixels)", y = "PC1 score", color = "Category",
           title = paste0("PC1 score vs photo brightness (r = ", sprintf("%.2f", bt$estimate), ")")) +
      theme_minimal(base_size = 14)
  })

  output$explain_bright_text <- renderText({
    req(bright)
    paste0(
      "PC1 follows brightness very closely, with r = ", sprintf("%.2f", bt$estimate),
      " (95% CI ", sprintf("%.2f", bt$conf.int[1]), " to ", sprintf("%.2f", bt$conf.int[2]), "),",
      " so brightness alone explains ", round(100 * bt$estimate^2), "% of the PC1 scores.",
      # 카테고리 안 상관: 소수 둘째 자리에서 모두 같으면 값 하나만, 다르면 범위로
      if (sprintf("%.2f", min(r_within)) == sprintf("%.2f", max(r_within)))
        paste0(" It holds inside every category too (r = ", sprintf("%.2f", min(r_within)), " in each),")
      else
        paste0(" It holds inside every category too (r = ", sprintf("%.2f", min(r_within)), " to ", sprintf("%.2f", max(r_within)), "),"),
      " so it is not just because some categories are darker. But PC1 is not only brightness.",
      " As a direction, PC1 only partly overlaps with pure brightness (the same weight on every pixel).",
      " Their cosine similarity is ", sprintf("%.2f", cos_b), ", negative because a high PC1 means a darker shoe,",
      " and its size means the two directions are about ", round(acos(abs(cos_b)) * 180 / pi), " degrees apart.",
      " PC1 ignores the white background and puts its weight on the shoe body.",
      " The rest of PC1 is shape, which is why boots sit below the line. At the same brightness,",
      " a thin, tall boot gets a lower PC1 than a low, wide shoe."
    )
  })

  output$explain_bright_pcs <- renderPlot({
    validate(need(!is.null(bright),
      "data/photo_brightness.csv is missing. Run build/build_photo_brightness.R first."))
    ggplot(bright_pcs, aes(x = PC, y = abs(r), fill = PC == "PC1")) +
      geom_col(width = 0.6) +
      geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.2) +
      geom_text(aes(y = hi, label = sub("-0.00", "0.00", sprintf("r = %.2f", r), fixed = TRUE)), vjust = -0.6, size = 4.5) +
      scale_fill_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "gray70"), guide = "none") +
      scale_y_continuous(limits = c(0, 1.08), breaks = seq(0, 1, 0.25)) +
      labs(x = NULL, y = "|r| with photo brightness",
           title = "Correlation with photo brightness, PC1 to PC6") +
      theme_minimal(base_size = 14)
  })

  output$explain_bright_pcs_text <- renderText({
    req(bright)
    rest <- bright_pcs[-1, ]
    top2 <- rest[which.max(abs(rest$r)), ]
    paste0(
      "PC1 has by far the largest correlation (|r| = ", sprintf("%.2f", abs(bright_pcs$r[1])), ").",
      " The next is ", top2$PC, " (|r| = ", sprintf("%.2f", abs(top2$r)), "), and PC3 to PC6 are all below ",
      sprintf("%.2f", ceiling(max(abs(bright_pcs$r[3:6])) * 20) / 20), ". The confidence intervals do not overlap,",
      " so brightness is collected almost entirely on PC1. Compare the sizes of r, not p-values,",
      " because with 2,000 photos even a tiny correlation such as ", sprintf("%.2f", bright_pcs$r[3]), " can pass a test.",
      " This result is partly built in. Scores on different PCs are uncorrelated, so the r squared values",
      " of all the PCs add up to ", sprintf("%.0f", r2_all), " (the whole difference in brightness).",
      " PC1 already takes ", round(100 * bright_pcs$r[1]^2), "%, which leaves at most ",
      100 - round(100 * bright_pcs$r[1]^2), "% to share among all the other PCs."
    )
  })

  output$explain_pc_text <- renderText({
    i <- match(input$explain_pc, paste0("PC", 1:6))
    req(i)
    paste0(input$explain_pc, " (", round(pca$var_ratio[i] * 100, 1), "%): ", explain_pc_meaning[i])
  })

  # 3. Eigenshoes: scree plot (PC별 설명 비율 + 누적)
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

  # 4. Scores: 내 사진의 K개 점수
  # 사진(selected$x())이나 K(selected$K())가 바뀌면 다시 그려짐
  output$explain_scores <- renderPlot({
    x <- selected$x()
    K <- selected$K()
    req(x, K)
    z <- get_scores(x, pca, K)                   # 숫자 K개 = 매칭에 쓰는 값
    cols <- ifelse(z >= 0, "#d6604d", "#4393c3") # 양수 빨강, 음수 파랑 (eigenshoe 색과 통일)
    par(mar = c(4, 5, 3, 1))
    barplot(z, names.arg = 1:K, col = cols, border = NA,
            las = 2, cex.names = 0.7,
            xlab = "PC", ylab = "Score",
            main = paste0("My photo as ", K, " numbers (instead of 4,096 pixels)"))
    abline(h = 0, col = "gray40")
  })

  # 6. Why K = 34?: K별 정확도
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
  best <- eu[which.max(eu$majority), ]            # 정확도가 가장 높은 K (데이터로 찾음, 지금은 34)

  # 5. Rebuild: K별 재구성
  # 원본 + K = 5, 10, best K, 100 + 지금 고른 K (겹치면 한 번만)
  output$explain_rebuild <- renderPlot({
    x <- selected$x()
    K <- selected$K()
    req(x, K)
    K_max  <- ncol(pca$rotation)                 # 저장된 PC 개수 (100)
    K_list <- sort(unique(c(5, 10, best$K, K_max, min(K, K_max))))
    cum    <- cumsum(pca$var_ratio) * 100        # K개까지의 누적 설명 비율 (%)

    par(mfrow = c(1, length(K_list) + 1), mar = c(1, 1, 3, 1))
    plot_shoe(x, "Original")
    for (k in K_list) {
      title_k <- paste0("K = ", k, if (k == K) " ★" else "",
                        "\n", round(cum[k]), "%")
      plot_shoe(reconstruct(x, pca, k), title_k)
    }
  })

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
      # (김지우) 기본 청록색 대신 앱 색: 유클리드(우리 기본) = 주황, 코사인 = 회색
      scale_color_manual(values = c(euclidean = "#FF9900", cosine = "gray50")) +
      labs(x = "K (number of PCs)", y = "Accuracy (%)",
           color = "Distance", linetype = "Prediction rule",
           title = "Category accuracy by K (leave-one-out on the catalogue)") +
      theme_minimal(base_size = 14)
  })

  # 6. Why K = 34?: 카테고리별 정확도 곡선
  # data/category_accuracy.csv (K, category, accuracy) 를 앱을 켤 때 한 번만 읽음
  # 파일이 없으면 앱이 멈추지 않고 그래프 자리에 안내 문구만 보여 줌
  cat_acc_path <- "data/category_accuracy.csv"
  cat_acc <- if (file.exists(cat_acc_path)) read.csv(cat_acc_path) else NULL

  output$explain_cat_acc <- renderPlot({
    validate(need(!is.null(cat_acc),
      "data/category_accuracy.csv is missing. Run build/build_category_accuracy.R first."))
    K <- selected$K()
    req(K)
    ggplot(cat_acc, aes(x = K, y = accuracy * 100, color = category)) +
      geom_line(linewidth = 1) +
      geom_vline(xintercept = best$K, linetype = "dashed", color = "gray30") +
      geom_vline(xintercept = K, color = "gold3", linewidth = 1.2) +
      scale_color_manual(values = c(Boots = "#1b9e77", Sandals = "#d95f02",   # 2. Score map 과 같은 색
                                    Shoes = "#7570b3", Slippers = "#e7298a")) +
      scale_y_continuous(limits = c(0, 100)) +
      labs(x = "K (number of PCs)", y = "Accuracy (%)", color = "Category",
           title = "Category accuracy by K (Euclidean, top-5 majority)") +
      theme_minimal(base_size = 14)
  })

  # 숫자 상자용: 고른 K의 정확도만 크게 (김지우 추가)
  output$explain_kacc_pct <- renderText({
    a <- eu$majority[eu$K == selected$K()]
    if (length(a) == 0) "-" else paste0(round(a * 100, 1), "%")
  })

  # 지금 고른 K에서의 정확도를 한 줄로
  output$explain_kacc_text <- renderText({
    K <- selected$K()
    req(K)
    a <- eu$majority[eu$K == K]
    if (length(a) == 0) return("")               # 표에 없는 K면 표시 안 함
    paste0("With K = ", K, ", Euclidean distance + top-5 majority was right for ",
           round(a * 100, 1), "% of catalogue shoes. The best K is ", best$K,
           " (", round(best$majority * 100, 1), "%).")
  })

  # ---------------------------------------------------------------
  # 7. 75.5% is not good enough!  (build/build_model_compare.R 로 미리 계산한 CSV 를 한 번만 읽음)
  # ---------------------------------------------------------------
  read_if <- function(path) if (file.exists(path)) read.csv(path) else NULL
  mdist <- read_if("data/model_distance.csv")
  msum  <- read_if("data/model_summary.csv")
  mcv   <- read_if("data/model_cv.csv")
  mcat  <- read_if("data/model_category.csv")
  model_ready <- !is.null(mdist) && !is.null(msum) && !is.null(mcv) && !is.null(mcat)
  model_msg <- "Step 7 data is missing. Run build/build_model_compare.R first."
  model_cols <- c("kNN-5 (current)" = "#111111", "LDA" = "gray55",
                  "Logistic regression" = "gray75", "MLP (neural network)" = "#FF9900")
  pct <- function(v) sprintf("%.1f%%", 100 * v)
  if (model_ready) {
    ms <- setNames(msum$value, msum$name)
    # K, 모델별 fold 평균과 표준편차
    mcv_sum <- do.call(rbind, lapply(split(mcv, list(mcv$K, mcv$model), drop = TRUE), function(d)
      data.frame(K = d$K[1], model = d$model[1], mean = mean(d$accuracy), sd = sd(d$accuracy))))
    mcv_sum$model <- factor(mcv_sum$model, levels = names(model_cols))
    at34 <- function(m) mcv_sum$mean[mcv_sum$K == 34 & mcv_sum$model == m]
  }

  output$explain_dist_share <- renderPlot({
    validate(need(model_ready, model_msg))
    d <- mdist[mdist$PC <= 10, ]
    long <- rbind(data.frame(PC = d$PC, what = "Share of the distance", value = d$dist_share),
                  data.frame(PC = d$PC, what = "Explained by category (eta squared)", value = d$eta2))
    long$what <- factor(long$what, levels = unique(long$what))
    ggplot(long, aes(x = factor(paste0("PC", PC), levels = paste0("PC", 1:10)), y = 100 * value, fill = what)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.7) +
      scale_fill_manual(values = c("gray65", "#FF9900")) +
      labs(x = NULL, y = "%", fill = NULL, title = "What the distance weighs vs what tells the categories apart") +
      theme_minimal(base_size = 14) + theme(legend.position = "top")
  })

  output$explain_dist_text <- renderText({
    req(model_ready)
    top_eta <- mdist$PC[which.max(mdist$eta2)]
    paste0(
      "PC1 makes up ", pct(mdist$dist_share[1]), " of the distance, but the category explains only ",
      sprintf("%.2f", mdist$eta2[1]), " of it, because PC1 is mostly brightness (Step 3). PC", top_eta,
      " knows the most about the category (", sprintf("%.2f", max(mdist$eta2)), ") yet makes up only ",
      pct(mdist$dist_share[top_eta]), " of the distance. So two shoes of similar brightness can look closer than two",
      " shoes of the same kind. Measured over random pairs, a same-category pair is closer than a different-category pair",
      " only ", round(100 * ms[["auc"]]), "% of the time (50% would mean the distance cannot tell at all).",
      " Simply giving every PC the same spread (standardising the scores) already moves the Step 6 search from ",
      pct(ms[["loo_raw"]]), " to ", pct(ms[["loo_std"]]), ".")
  })

  output$explain_model_cv <- renderPlot({
    validate(need(model_ready, model_msg))
    ggplot(mcv_sum, aes(x = K, y = 100 * mean, color = model)) +
      geom_line(linewidth = 1.1) + geom_point(size = 2.5) +
      geom_errorbar(aes(ymin = 100 * (mean - sd), ymax = 100 * (mean + sd)), width = 2) +
      scale_color_manual(values = model_cols) +
      scale_x_continuous(breaks = sort(unique(mcv_sum$K))) +
      labs(x = "K (number of PC scores used)", y = "Cross-validated accuracy (%)", color = NULL,
           title = "Same scores, different ways to predict the category") +
      theme_minimal(base_size = 14) + theme(legend.position = "top")
  })

  output$explain_model_text <- renderText({
    req(model_ready)
    mlp <- mcv_sum[mcv_sum$model == "MLP (neural network)", ]
    knn <- mcv_sum[mcv_sum$model == "kNN-5 (current)", ]
    gain <- 100 * (mlp$mean - knn$mean[match(mlp$K, knn$K)])
    best_mlp <- mlp[which.max(mlp$mean), ]
    paste0(
      "At K = 34 the current search reaches ", pct(at34("kNN-5 (current)")), ", LDA ", pct(at34("LDA")),
      ", logistic regression ", pct(at34("Logistic regression")), " and the neural network ",
      pct(at34("MLP (neural network)")), ". The neural network is the best at every K, ",
      round(min(gain), 1), " to ", round(max(gain), 1), " points above the current search, and peaks at ",
      pct(best_mlp$mean), " with K = ", best_mlp$K, ". The two straight-line models stay below the current search.")
  })

  output$explain_model_cat <- renderPlot({
    validate(need(model_ready, model_msg))
    d <- mcat[mcat$model %in% c("kNN-5 (current)", "MLP (neural network)"), ]
    d$model <- factor(d$model, levels = c("kNN-5 (current)", "MLP (neural network)"))
    ggplot(d, aes(x = category, y = 100 * accuracy, fill = model)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.7) +
      geom_text(aes(label = round(100 * accuracy)), position = position_dodge(width = 0.75), vjust = -0.4, size = 4.5) +
      scale_fill_manual(values = model_cols[levels(d$model)]) +
      scale_y_continuous(limits = c(0, 105)) +
      labs(x = NULL, y = "Accuracy (%)", fill = NULL, title = "Accuracy by category at K = 34") +
      theme_minimal(base_size = 14) + theme(legend.position = "top")
  })

  output$explain_model_cat_text <- renderText({
    req(model_ready)
    k <- mcat[mcat$model == "kNN-5 (current)", ]; m <- mcat[mcat$model == "MLP (neural network)", ]
    m <- m[match(k$category, m$category), ]
    gain <- m$accuracy - k$accuracy; i <- which.max(gain)
    paste0(
      k$category[i], " gain the most, from ", pct(k$accuracy[i]), " to ", pct(m$accuracy[i]), ".",
      " These are the shoes that Step 6 found hardest, because they differ from shoes and slippers only in small",
      " details. Boots were already easy (", pct(k$accuracy[k$category == "Boots"]), " with the current search)",
      " and stay about the same.")
  })

  # ---------------------------------------------------------------
  # 8. Rotated shoes  (build/build_rotation.R 로 미리 계산한 CSV, 예시 그림은 앱에서 바로 계산)
  # ---------------------------------------------------------------
  rot_acc  <- read_if("data/rotation_accuracy.csv")
  rot_summ <- read_if("data/rotation_summary.csv")
  rot_ready <- !is.null(rot_acc) && !is.null(rot_summ)
  rot_msg <- "Step 8 data is missing. Run build/build_rotation.R first."
  rot_angles <- c(0, 15, 30, 45, 90, 180)
  rot_lab <- c(current = "Current PCA", box = "Resize only, then new PCA",
               align = "Line up and resize, then new PCA")
  rot_get <- function(m, a) rot_acc$accuracy[rot_acc$method == m & rot_acc$angle == a]

  # 지금 고른 사진을 각도별로 회전 (위) / 회전 후 정렬 (아래)
  output$explain_rot_examples <- renderPlot({
    x <- selected$x()
    req(x)
    par(mfrow = c(2, length(rot_angles)), mar = c(0.5, 0.5, 2.2, 0.5))
    for (a in rot_angles) plot_shoe(rotate_vec(x, a), paste0("rotated ", a, "°"))
    for (a in rot_angles) plot_shoe(align_vec(rotate_vec(x, a)), "lined up")
  })

  output$explain_rot_acc <- renderPlot({
    validate(need(rot_ready, rot_msg))
    d <- rot_acc[rot_acc$method %in% names(rot_lab), ]
    d$method <- factor(rot_lab[d$method], levels = rot_lab)
    ggplot(d, aes(x = angle, y = 100 * accuracy, color = method, linetype = method)) +
      geom_hline(yintercept = 25, linetype = "dotted", color = "gray50") +
      geom_line(linewidth = 1.1) + geom_point(size = 2.5) +
      scale_color_manual(values = setNames(c("#111111", "gray55", "#FF9900"), rot_lab)) +
      scale_linetype_manual(values = setNames(c("solid", "dashed", "solid"), rot_lab)) +
      scale_x_continuous(breaks = rot_angles) + scale_y_continuous(limits = c(0, 100)) +
      labs(x = "Rotation of the search photo (degrees)", y = "Category accuracy (%)", color = NULL, linetype = NULL,
           title = "What happens when shoes are rotated? (K = 34)") +
      theme_minimal(base_size = 14) + theme(legend.position = "top")
  })

  output$explain_rot_text <- renderText({
    req(rot_ready)
    al <- rot_acc$accuracy[rot_acc$method == "align"]
    paste0(
      "The current PCA drops from ", pct(rot_get("current", 0)), " upright to ", pct(rot_get("current", 15)),
      " at only 15 degrees and ", pct(rot_get("current", 90)), " at 90 degrees, below guessing. Resizing alone helps",
      " only a little at small angles. After lining up, accuracy stays between ", pct(min(al)), " and ", pct(max(al)),
      " at every angle, so the search no longer cares how the photo was tilted.")
  })

  output$explain_rot_refit <- renderPlot({
    validate(need(rot_ready, rot_msg))
    d <- rot_acc[rot_acc$method %in% c("align", "align_old"), ]
    d$method <- factor(ifelse(d$method == "align", "New PCA on lined-up photos", "Original eigenshoes"),
                       levels = c("New PCA on lined-up photos", "Original eigenshoes"))
    ggplot(d, aes(x = factor(angle), y = 100 * accuracy, fill = method)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.7) +
      scale_fill_manual(values = c("#FF9900", "gray65")) +
      scale_y_continuous(limits = c(0, 100)) +
      labs(x = "Rotation of the search photo (degrees)", y = "Category accuracy (%)", fill = NULL,
           title = "Lined up, with a new PCA or the old one") +
      theme_minimal(base_size = 14) + theme(legend.position = "top")
  })

  output$explain_rot_refit_text <- renderText({
    req(rot_ready)
    rs <- setNames(rot_summ$value, rot_summ$name)
    new_m <- mean(rot_acc$accuracy[rot_acc$method == "align"])
    old_m <- mean(rot_acc$accuracy[rot_acc$method == "align_old"])
    paste0(
      "Yes. With the original eigenshoes accuracy is ", round(100 * (new_m - old_m), 1), " points lower on average (",
      pct(old_m), " against ", pct(new_m), "). The original eigenshoes were made for upright shoes of different sizes.",
      " Lining up changes how the photos differ from each other, and the first 34 original eigenshoes keep only ",
      pct(rs[["var_kept_original"]]), " of that difference, against ", pct(rs[["var_kept_refit"]]),
      " for a PCA recomputed on the lined-up photos. Lining up makes the photos comparable, and the new PCA gives",
      " axes that fit them.")
  })

  # 7, 8단계 "What we see" 글: 빈 span 은 브라우저가 숨김으로 보고 계산을 멈출 수 있어서, 숨겨져 있어도 계산하게 함
  for (id in c("explain_dist_text", "explain_model_text", "explain_model_cat_text", "explain_rot_text", "explain_rot_refit_text"))
    outputOptions(output, id, suspendWhenHidden = FALSE)
}
