# ============================================================
# tab_search.R  (담당: 정세은)  - PCA > Shoe Search 탭
# ------------------------------------------------------------
# [처음 읽는 사람을 위한 안내]
# 질문: 사진 한 장을 PC 점수 34개로 바꾸면, 비슷한 신발을 찾고 카테고리를 맞힐 수 있나?
#
# 화면 (search_ui)
#   위 입력줄: 사진 출처(Catalogue / Self-check / Upload), 사진 고르기, K(쓸 PC 개수), 거리 방식, [Search]
#   아래 밑줄 탭 3개
#     Search results        고른 사진 / 가장 닮은 사진 / K개로 다시 그린 사진 + top 5
#     PC score explanation  어떤 PC 점수가 닮았다는 판단에 크게 기여했나
#     Accuracy comparison   K, 거리 방식을 바꾸면 정확도가 어떻게 변하나 (버튼을 눌러야 계산)
#
# 계산 (search_server)의 흐름
#   photo()   고른 사진을 4,096 숫자로 (사진이 바뀌면 자동으로 다시)
#   result()  eventReactive: [Search] 를 눌렀을 때만 검색 (search_shoe, R/pca_helpers.R)
#             -> 입력을 바꿀 때마다 계산하지 않아서 빠름 (교수님 피드백: eventReactive)
#   evaluation()  eventReactive: 정확도 비교 버튼을 눌렀을 때만 계산
#   맨 끝 list(x = ..., K = ...) 를 돌려줌 -> app.R 이 Explain PCA 탭에 넘김 (같은 사진, 같은 K)
#
# 이런 걸 바꾸고 싶으면
#   - 기본 K, 입력 이름      -> search_ui 의 toolbar 부분
#   - 결과 문장              -> search_server 의 output$search_prediction
#   - 비교할 K 목록          -> evaluation <- eventReactive(...) 안
# ============================================================

# Shoe Search tab. Requires R/pca_helpers.R and the original shoe data.
# Keep all input/output IDs prefixed with search_.

# ============================================================
# 1. UI: 화면의 구성과 입력/출력 공간
# UI는 화면의 설계도이고, 아래 search_server가 실제 작동을 담당한다.
# shiny::는 shiny 패키지의 함수를 지정한다는 뜻이다.
# app.R에서 library(shiny)를 실행한다면 접두사를 생략할 수도 있다.
# 입력 ID와 출력 ID에 search_를 붙여 다른 탭과 이름이 겹치지 않게 한다.
# ============================================================
search_ui <- function() {
  shiny::tabPanel("Shoe Search",
    # tab_intro: 탭 맨 위 질문 카드 (R/ui_common.R)
    tab_intro("Question: can 34 PCA scores find shoes that look like a chosen photo, and guess its category?",
              "Pick a photo above and press Search."),

    # toolbar: 입력창을 화면 위에 가로 한 줄로 (R/ui_common.R)
    toolbar(col_widths = c(3, 4, 3, 2),
        # 사진 출처 3가지 중 하나를 고르고, 고른 출처에 필요한 입력창만 아래에 보인다.
        # 서버에서는 input$search_src로 현재 선택값을 읽는다.
        div(
          shiny::selectInput("search_src",
            info_label("Photo source", "Catalogue searches exclude the selected shoe itself. Upload: one shoe on a plain background (JPG/PNG)."),
            c("Catalogue", "Self-check", "Upload")),
          # conditionalPanel: 선택한 출처에 필요한 입력창만 화면에 표시한다.
          shiny::conditionalPanel("input.search_src == 'Catalogue'",
            shiny::numericInput("search_cat_id", "Catalogue id", 1, min = 1, max = 2000, step = 1)),
          shiny::conditionalPanel("input.search_src == 'Self-check'",
            shiny::selectInput("search_sc_file", "Self-check photo", choices = character(0))),
          shiny::conditionalPanel("input.search_src == 'Upload'",
            shiny::fileInput("search_photo", "Upload a shoe photo", accept = c(".jpg", ".jpeg", ".png"))),
          shiny::uiOutput("search_notice")
        ),
        # K는 검색에 사용할 앞쪽 PC의 개수이다. 현재 기본값은 34이다.
        # 원본 사진의 4096개 픽셀값을 앞 K개 PC 점수로 요약해서 비교한다.
        # K가 크다고 검색 정확도가 반드시 좋아지는 것은 아니다.
        shiny::sliderInput("search_K",
          info_label("Number of PCs (K)",
            "Each photo (4,096 pixels) is summarised by its first K PC scores. K = 34 gave the best leave-one-out accuracy."),
          min = 1, max = 100, value = 34),
        # 화면에는 Euclidean/Cosine을 표시하고, 계산에는 euclidean/cosine 문자열을 전달한다.
        shiny::selectInput("search_method",
          info_label("Distance",
            "Euclidean = straight-line distance between score vectors. Cosine = 1 - cosine similarity (compares direction only)."),
          choices = c("Euclidean" = "euclidean", "Cosine" = "cosine"),
          selected = "euclidean"),
        # 검색 버튼: 이 버튼을 눌러야 검색을 다시 계산한다 (서버의 eventReactive)
        shiny::actionButton("search_go", "Search", icon = shiny::icon("magnifying-glass"),
          class = "btn-primary w-100")
    ),

    # 아래 결과 화면: 밑줄 탭 3개 (검색 결과 / PC 점수 설명 / 설정별 정확도 비교)
    # Output 함수들은 결과가 들어갈 빈 공간을 만든다.
    # plotOutput은 renderPlot, tableOutput은 renderTable, uiOutput은 renderUI와 같은 ID로 연결된다.
    navset_underline(id = "search_view",
      # (1) 검색 결과
      nav_panel("Search results", value = "results",
        shiny::br(),
        shiny::uiOutput("search_prediction"),
        # layout_columns: 카드 세 장을 한 줄에 나란히 (평균 신발은 Explain PCA 1단계에 있음)
        layout_columns(col_widths = c(4, 4, 4),
          plot_card("Selected photo", shiny::plotOutput("search_selected", height = "200px")),
          plot_card("Best match",     shiny::plotOutput("search_best", height = "200px")),
          plot_card("Rebuilt photo",
                    shiny::plotOutput("search_rebuilt", height = "200px"))
        ),
        # navset_card_tab: 같은 Top 5 결과를 사진/표 두 가지로 보기
        navset_card_tab(title = why_label("Top 5 closest shoes", chart_why[["Top 5 closest shoes"]]), full_screen = TRUE,
          nav_panel("Photos", div(class = "axis-note", chart_axes[["Top 5 closest shoes"]]),
                    shiny::plotOutput("search_top5_photos", height = "190px")),
          nav_panel("Table",
            shiny::uiOutput("search_distance_note"),
            shiny::tableOutput("search_top5"))
        ),
        shiny::p(class = "text-body-secondary small",
          "Prediction uses the most frequent category in the top 5. Ties use the nearest shoe among tied categories.")
      ),

      # (2) PC 점수 설명: 고른 PC 하나에 대해 픽셀별 기여도를 그림으로
      nav_panel("PC score explanation", value = "explanation",
        shiny::br(),
        layout_columns(col_widths = c(3, 9),
          div(
            shiny::numericInput("search_explain_pc",
              info_label("Principal component", "Which PC to explain (1 = PC1). Uses the photo chosen above."),
              1, min = 1, max = 1, step = 1),
            shiny::uiOutput("search_pc_score")
          ),
          layout_columns(col_widths = c(6, 6),
            plot_card("Selected photo", shiny::plotOutput("search_explain_photo", height = "250px")),
            plot_card("Pixel contributions",
              shiny::plotOutput("search_pc_contributions", height = "250px"),
              # 색 막대: 파랑 = 음수, 흰색 = 0, 빨강 = 양수
              shiny::div(style = paste0(
                "height:12px; border:1px solid rgba(128,128,128,.4);",
                "background:linear-gradient(to right,#2166ac,#ffffff,#b2182b);")),
              shiny::div(style = "display:flex; justify-content:space-between; font-size:.85rem;",
                shiny::span("Negative"), shiny::span("0"), shiny::span("Positive")))
          )
        ),
        shiny::p(class = "text-body-secondary small",
          "Pixel contribution = (pixel intensity - catalogue mean) x PC weight.",
          "The sum of all contributions is the PC score.")
      ),

      # (3) 설정별 정확도 비교: 버튼을 눌렀을 때만 계산 (Self-check 사진 사용)
      nav_panel("Accuracy comparison", value = "accuracy",
        shiny::br(),
        div(class = "d-flex align-items-center gap-3 mb-2",
          shiny::actionButton("search_run_evaluation", "Compare settings",
            icon = shiny::icon("table"), class = "btn-primary"),
          shiny::span(class = "text-body-secondary small",
            "Compare presets on the same labelled Self-check photos using Top 5 majority vote.",
            "Unclassified photos count toward the total.")),
        shiny::uiOutput("search_evaluation_summary"),
        card(card_header("All settings"),
          div(style = "overflow-x:auto;", shiny::tableOutput("search_evaluation")))
      )
    )
  )
}

# ============================================================
# 2. 서버: 입력값을 읽고 검색한 뒤 화면에 결과를 보낸다.
# input: 사용자가 고른 사진, K, 거리 방식
# output: 화면으로 보낼 사진, 표, 예측 문구
# session: 현재 접속자의 선택창 등을 업데이트할 때 사용
# pca: app.R에서 미리 불러온 PCA 데이터. 여기서 PCA를 새로 학습하지 않는다.
# ============================================================
search_server <- function(input, output, session, pca) {
  # Labels are optional: do not crash the entire app on an empty labels.csv.
  # 2-1. Self-check의 정답 카테고리를 읽는다.
  # file.path는 폴더 이름과 파일 이름을 연결해 경로를 만든다.
  label_path <- file.path("data", "selfcheck", "labels.csv")
  # tryCatch: 파일이 없거나 비어 있거나 형식이 틀려도 대응할 수 있게 한다.
  # 실패하면 NULL로 두고 검색은 허용하되 정답 여부는 확인 불가로 표시한다.
  # 단, 과제에서 정답 여부까지 확인하려면 정상 labels.csv가 필요하다.
  sc_labels <- tryCatch({
    if (!file.exists(label_path) || is.na(file.size(label_path)) || file.size(label_path) == 0)
      stop("Missing or empty labels")
    z <- utils::read.csv(label_path, stringsAsFactors = FALSE)
    if (!all(c("photo", "category") %in% names(z))) stop("Invalid label columns")
    z
  }, error = function(e) NULL)
  # 실제 폴더에서 PNG/JPG/JPEG 파일 이름을 찾는다.
  # 그 목록으로 Self-check 선택창을 채운다.
  sc_files <- list.files(file.path("data", "selfcheck"),
                         pattern = "\\.(png|jpe?g)$", ignore.case = TRUE)
  shiny::updateSelectInput(session, "search_sc_file", choices = sc_files)
  # 2-2. PCA 데이터 검사
  # mean: 평균 사진의 4096개 픽셀값
  # rotation: 사진을 PC 점수로 바꾸는 주성분 기준(고유벡터)
  # scores: 카탈로그 사진들의 PC 점수
  # meta: 신발의 id와 category
  # 누락된 항목, 크기 불일치, 중복 ID, 결측/무한값을 검사한다.
  required <- c("mean", "rotation", "scores", "meta")
  if (!all(required %in% names(pca)) ||
      !all(c("id", "category") %in% names(pca$meta)))
    stop("PCA data must contain mean, rotation, scores, and meta with id/category columns.")
  if (length(pca$mean) != 4096L || nrow(pca$rotation) != 4096L ||
      nrow(pca$scores) != nrow(pca$meta) || nrow(pca$meta) < 6L ||
      anyDuplicated(pca$meta$id) || anyNA(pca$meta$category))
    stop("Invalid PCA dimensions, catalogue ids, or categories. Restore the original pca.rds.")
  if (any(!is.finite(pca$mean)) || any(!is.finite(pca$rotation)) ||
      any(!is.finite(pca$scores))) stop("PCA data contains non-finite values.")
  # 실제 저장된 PC 개수를 넘지 않도록 K의 최댓값을 맞춘다.
  # min(34, max_k)는 PC가 34개보다 적을 때도 기본값이 범위를 넘지 않게 한다.
  max_k <- min(ncol(pca$rotation), ncol(pca$scores))
  if (!is.finite(max_k) || max_k < 1) stop("PCA data contains no usable PCs.")
  if (length(max_k) == 1L && is.finite(max_k) && max_k >= 1)
    shiny::updateSliderInput(session, "search_K", max = max_k, value = min(34, max_k))

  shiny::updateNumericInput(session, "search_explain_pc", max = max_k)

  # Self-check 정답 파일이 없으면 화면에 안내 문구를 보낸다.
  output$search_notice <- shiny::renderUI({
    if (identical(input$search_src, "Self-check") && is.null(sc_labels))
      shiny::helpText("Self-check labels.csv is invalid. Matching is available, but correctness cannot be checked.")
  })

  # Cache successfully decoded catalogue/self-check images within this session.
  # ==========================================================
  # 3. 사진 읽기와 캐시
  # cache는 현재 접속자가 이미 읽은 사진 숫자값을 보관하는 임시 저장소이다.
  # K를 바꿀 때 같은 사진 파일을 반복해서 읽는 일을 줄인다.
  # ==========================================================
  image_cache <- new.env(parent = emptyenv())
  # path는 이 함수가 전달받는 사진 경로이다.
  # upload=FALSE이면 준비된 사진, TRUE이면 사용자 업로드 사진을 처리한다.
  read_photo <- function(path, upload = FALSE) {
    # 파일의 존재 여부와 크기를 먼저 확인한다.
    # validate(need(조건, 안내문)): 조건이 틀리면 해당 출력을 중단하고 안내한다.
    size <- file.info(path)$size
    shiny::validate(shiny::need(file.exists(path) && !is.na(size) && size > 0,
      paste("Photo is missing or empty:", basename(path),
            "Restore this file from the original course ZIP, then restart the app.")))
    # 동일한 파일을 찾기 위해 정리한 경로를 캐시의 이름표(key)로 사용한다.
    key <- normalizePath(path, winslash = "/", mustWork = FALSE)
    if (!upload && exists(key, envir = image_cache, inherits = FALSE))
      return(get(key, envir = image_cache, inherits = FALSE))
    # read_shoe: 준비된 64x64 사진을 4096개 숫자로 읽는다.
    # prepare_upload: 업로드 사진을 흰 배경/흑백/64x64로 맞춘 뒤 읽는다.
    # 변환 계산은 pca_helpers.R의 공용 함수가 수행한다.
    x <- tryCatch(if (upload) prepare_upload(path) else read_shoe(path), error = function(e) NULL)
    shiny::validate(shiny::need(!is.null(x) && length(x) == 4096L && all(is.finite(x)),
      paste("Cannot decode photo:", basename(path),
            "Use a valid JPG/PNG. For course photos, restore the original file.")))
    # 성공적으로 읽은 카탈로그/Self-check 사진을 캐시에 보관한다.
    # 마지막 줄 x가 이 함수의 반환값이다.
    if (!upload) assign(key, x, envir = image_cache)
    x
  }

  # ==========================================================
  # 4. 선택 사진을 공통 형태로 정리
  # reactive는 관련 입력이 바뀌면 다시 계산되는 값을 만든다.
  # 값을 사용할 때는 photo()처럼 괄호를 붙인다.
  # 세 입력 방식 모두 x, exclude_id, truth라는 이름으로 반환한다.
  # x: 사진 숫자 벡터 / exclude_id: 검색에서 제외할 ID / truth: 실제 정답
  # ==========================================================
  photo <- shiny::reactive({
    # req는 필요한 입력이 아직 없으면 그 입력이 생길 때까지 계산을 멈춘다.
    shiny::req(input$search_src)
    if (input$search_src == "Catalogue") {
      shiny::req(input$search_cat_id)
      id <- input$search_cat_id
      shiny::validate(shiny::need(is.finite(id) && id == floor(id) && id >= 1 && id <= 2000,
                                  "Enter a whole catalogue id from 1 to 2000."))
      # sprintf("%04d.png", id): 1을 0001.png, 25를 0025.png로 만든다.
      path <- file.path("data", "shoes", sprintf("%04d.png", as.integer(id)))
      shiny::validate(shiny::need(file.exists(path), paste("Photo not found:", path)))
      truth <- pca$meta$category[pca$meta$id == id]
      # 카탈로그 사진은 자기 자신을 검색 대상에서 제외한다.
      # 제외하지 않으면 같은 사진이 거리 0으로 검색되어 비교 의미가 줄어든다.
      list(x = read_photo(path), exclude_id = id,
           truth = if (length(truth)) as.character(truth[1]) else NULL)
    } else if (input$search_src == "Self-check") {
      shiny::validate(shiny::need(length(sc_files) > 0, "Add the original self-check photos to data/selfcheck."))
      shiny::req(input$search_sc_file)
      path <- file.path("data", "selfcheck", input$search_sc_file)
      shiny::validate(shiny::need(file.exists(path), "The selected self-check photo is missing."))
      # Self-check의 실제 카테고리는 labels.csv에서 사진 이름으로 찾는다.
      # 카탈로그에 없는 사진이므로 exclude_id는 NULL이다.
      truth <- if (!is.null(sc_labels)) sc_labels$category[sc_labels$photo == input$search_sc_file] else NULL
      list(x = read_photo(path), exclude_id = NULL,
           truth = if (length(truth)) as.character(truth[1]) else NULL)
    } else {
      shiny::req(input$search_photo)
      # 업로드는 실제 정답을 제공받지 않으므로 truth=NULL이다.
      # 따라서 일치 검색은 하되 정답 여부는 확인 불가로 표시한다.
      list(x = read_photo(input$search_photo$datapath, upload = TRUE), exclude_id = NULL, truth = NULL)
    }
  })

  # ==========================================================
  # 5. 검색 계산
  # 사진, K, 거리 방식이 바뀌면 관련 검색 결과를 다시 계산한다.
  # result()를 여러 출력이 함께 사용하므로 같은 결과를 공유한다.
  # ==========================================================
  predict_category <- function(matches) {
    categories <- if ("category" %in% names(matches)) matches$category else
      pca$meta$category[match(matches$id, pca$meta$id)]
    categories <- as.character(utils::head(categories, 5L))
    categories <- categories[!is.na(categories) & nzchar(categories)]
    if (!length(categories)) return(NA_character_)
    votes <- table(categories)
    tied <- names(votes)[votes == max(votes)]
    categories[which(categories %in% tied)[1L]]
  }

  # eventReactive: [Search] 버튼을 눌렀을 때만 다시 계산한다.
  #   슬라이더를 움직이는 동안 매번 계산하지 않아서 빠르다.
  #   ignoreNULL = FALSE: 앱을 처음 켰을 때는 버튼을 안 눌러도 기본값(id 1, K 34)으로 한 번 계산
  result <- shiny::eventReactive(input$search_go, ignoreNULL = FALSE, {
    p <- photo()
    shiny::req(input$search_K)
    shiny::validate(shiny::need(input$search_K >= 1 && input$search_K <= max_k,
      "Choose K within the available PC range."))
    shiny::req(input$search_method)
    shiny::validate(shiny::need(input$search_method %in% c("euclidean", "cosine"),
      "Choose Euclidean or Cosine distance."))
    # 코사인은 PC 점수 벡터의 방향을 비교한다.
    # 벡터가 전부 0이면 방향이 정의되지 않으므로 먼저 검사한다.
    # 검색 가능한 카탈로그 중 유효한 방향을 가진 사진도 5개 이상 필요하다.
    if (input$search_method == "cosine") {
      # A zero score vector has no defined direction; do not rank NaN distances.
      z <- get_scores(p$x, pca, as.integer(input$search_K))
      catalogue_scores <- pca$scores[, seq_len(as.integer(input$search_K)), drop = FALSE]
      eligible <- if (is.null(p$exclude_id)) rep(TRUE, nrow(catalogue_scores)) else
        !(pca$meta$id %in% p$exclude_id)
      shiny::validate(shiny::need(sum(z^2) > 0,
        "Cosine distance is undefined for this photo at the selected K. Increase K or choose Euclidean."))
      shiny::validate(shiny::need(sum(rowSums(catalogue_scores^2)[eligible] > 0) >= 5L,
        "Fewer than five catalogue photos have defined cosine distances. Increase K or choose Euclidean."))
    }
    # 공용 검색 함수에 사진, PCA 데이터, K, 제외 ID, 정답, 거리 방식을 전달한다.
    # 내부 흐름: 평균 빼기 -> PC 점수 -> 거리 -> 가까운 5개 -> 예측/복원
    # 반환값 r에는 matches, best_id, prediction, correct, reconstructed가 있다.
    # Euclidean은 점수 공간의 직선 거리, Cosine은 1-코사인 유사도이다.
    # 두 방식 모두 작을수록 가까우나 서로 다른 방식의 거리값을 직접 비교하면 안 된다.
    # withProgress: 계산하는 동안 화면 오른쪽 아래에 진행 막대를 보여 준다
    r <- shiny::withProgress(message = "Searching 2,000 shoes...", value = 0.5, {
      search_shoe(p$x, pca, as.integer(input$search_K),
                  exclude_id = p$exclude_id, true_category = p$truth,
                  method = input$search_method)
    })
    # Top 5 다수결 예측 (동점이면 동점 카테고리 중 가장 가까운 신발)
    r$prediction <- predict_category(r$matches)
    # 실제 정답과 비교한다. 정답이 없으면 맞음/틀림 대신 NA(알 수 없음)이다.
    r$correct <- if (is.null(p$truth)) NA else r$prediction == p$truth
    # 결과에 쓴 K와 사진 정답도 같이 저장 (버튼을 누른 순간의 값으로 그림 제목·정답 표시)
    r$K <- as.integer(input$search_K)
    r$truth <- p$truth
    r$x <- p$x
    r$src <- input$search_src
    # showNotification: 검색이 끝나면 짧은 알림 (앱을 처음 켤 때는 띄우지 않음)
    if (input$search_go > 0)
      shiny::showNotification(paste("Done: top 5 found with K =", r$K), duration = 3)
    r
  })

  # ==========================================================
  # 6. 검색 결과를 화면에 표시
  # 거리 선택에 따라 설명 문구도 바꾼다.
  # Cosine 거리 0은 방향이 같다는 뜻이며 원본 사진이 같다는 뜻은 아니다.
  # ==========================================================
  output$search_distance_note <- shiny::renderUI({
    shiny::req(input$search_method)
    explanation <- if (input$search_method == "cosine") {
      "Cosine distance = 1 - cosine similarity: compares the direction of the first K PC score vectors. Smaller is closer; 0 means the same direction."
    } else {
      "Euclidean distance: straight-line distance between the first K PC score vectors. Smaller is closer; 0 means identical scores."
    }
    shiny::p(class = "text-body-secondary", explanation,
      "Distances from different metrics or K values should not be compared directly.")
  })

  # 예측 카테고리, 실제 카테고리, 정답 여부, Best match ID를 표시한다.
  # renderUI는 제목/문단 등을 조합한 화면 요소를 만들어 uiOutput에 넣는다.
  output$search_prediction <- shiny::renderUI({
    r <- result()
    truth <- r$truth
    prediction <- as.character(r$prediction)
    correct_text <- if (is.null(truth) || !length(truth) || is.na(truth[1]) || !nzchar(truth[1])) {
      "Correctness: unknown (no reference category)."
    } else {
      paste0("Actual category: ", truth[1], " | ",
             if (length(prediction) && !is.na(prediction[1]) && prediction[1] == truth[1]) "Correct" else "Incorrect")
    }
    # result_strip: 예측 결과를 한 줄 띠로 (R/ui_common.R). 틀리면 회색 줄
    result_strip("Predicted category", paste(prediction, collapse = ", "),
      correct_text, paste("Best match: catalogue id", r$best_id),
      ok = !isFALSE(r$correct))
  })

  # Draw the same vector orientation used by the team's common helper.
  # 6-1. 사진을 그리는 공통 함수: 반복되는 그리기 작업을 한곳에 모았다.
  draw_shoe <- function(x, title) {
    # 4096개 숫자를 64x64 행렬로 되돌린다.
    m <- vec_to_matrix(as.numeric(x))
    # 복원값은 0~255 밖으로 나갈 수 있어 화면 표시 전에 범위를 제한한다.
    # 0은 검정, 255는 흰색이다.
    m <- pmax(pmin(m, 255), 0)
    graphics::plot.new()
    graphics::plot.window(xlim = c(0, 1), ylim = c(0, 1), asp = 1, xaxs = "i", yaxs = "i")
    # gray는 0~1 값으로 회색을 만드므로 255로 나눈다.
    # 행렬의 위치에 맞춰 흑백 이미지를 그리고 제목과 테두리를 추가한다.
    graphics::rasterImage(as.raster(matrix(grDevices::gray(as.vector(m) / 255),
                                         nrow = nrow(m), ncol = ncol(m))), 0, 0, 1, 1,
                          interpolate = FALSE)
    graphics::title(main = title, cex.main = 0.95)
    graphics::box(col = "#dddddd")
  }

  # 6-2. 아래 네 renderPlot은 UI의 같은 ID를 가진 plotOutput에 그림을 보낸다.
  # par(mar=...)는 그림 여백이고, on.exit(par(old))는 그리기 설정을 되돌린다.
  # Selected: 사용자가 고른 원본 사진.
  output$search_selected <- shiny::renderPlot({
    r <- result()
    old <- graphics::par(mar = c(0.5, 0.5, 2, 0.5)); on.exit(graphics::par(old))
    draw_shoe(r$x, r$src)
  }, res = 96)
  # Best match: 가장 가까운 카탈로그 사진을 best_id로 찾아 표시한다.
  output$search_best <- shiny::renderPlot({
    r <- result()
    path <- file.path("data", "shoes", sprintf("%04d.png", as.integer(r$best_id)))
    old <- graphics::par(mar = c(0.5, 0.5, 2, 0.5)); on.exit(graphics::par(old))
    draw_shoe(read_photo(path), paste("Catalogue id", r$best_id))
  }, res = 96)
  # Rebuilt: 선택 사진을 앞 K개 PC로 복원한 사진이다.
  # Best match를 수정한 사진이 아니라 선택 사진의 PCA 복원 결과이다.
  output$search_rebuilt <- shiny::renderPlot({
    r <- result()
    old <- graphics::par(mar = c(0.5, 0.5, 2, 0.5)); on.exit(graphics::par(old))
    draw_shoe(r$reconstructed, paste("K =", r$K))
  }, res = 96)

  # 6-3. Top 5를 표로 보여준다.
  # head(..., 5)는 앞 5행, match는 ID에 맞는 카테고리를 찾는다.
  # 기존 rank 열과 새 Rank 열이 중복되지 않게 정리한다.
  # digits=4는 표의 소수점 표시 자릿수이며 거리 계산 자체를 바꾸지 않는다.
  output$search_top5 <- shiny::renderTable({
    matches <- as.data.frame(result()$matches, stringsAsFactors = FALSE)
    shiny::validate(shiny::need("id" %in% names(matches), "Search results must contain an id column."))
    matches <- utils::head(matches, 5)
    if (!"category" %in% names(matches))
      matches$category <- pca$meta$category[match(matches$id, pca$meta$id)]
    matches <- matches[, c("id", "category", setdiff(names(matches), c("id", "category", "rank", "Rank"))), drop = FALSE]
    cbind(Rank = seq_len(nrow(matches)), matches)
  }, digits = 4, striped = TRUE, bordered = TRUE, spacing = "s", rownames = FALSE)

  # 6-4. Top 5 사진을 순위대로 나란히 그린다.
  # for 반복문으로 각 ID의 사진을 읽고 같은 draw_shoe 함수를 적용한다.
  output$search_top5_photos <- shiny::renderPlot({
    matches <- utils::head(as.data.frame(result()$matches), 5)
    shiny::validate(shiny::need(nrow(matches) > 0, "No matching shoes found."))
    old <- graphics::par(mfrow = c(1, nrow(matches)), mar = c(1, 1, 3, 1))
    on.exit(graphics::par(old))
    for (i in seq_len(nrow(matches))) {
      # sprintf("%04d.png", id): 1을 0001.png, 25를 0025.png로 만든다.
      path <- file.path("data", "shoes", sprintf("%04d.png", as.integer(matches$id[i])))
      shiny::validate(shiny::need(file.exists(path), paste("Photo not found:", path)))
      draw_shoe(read_photo(path), paste0("#", i, " | id ", matches$id[i]))
    }
  })

  # Explain how the selected photo projects onto a single PC.
  pc_contributions <- shiny::reactive({
    pc <- shiny::req(input$search_explain_pc)
    shiny::validate(shiny::need(
      is.finite(pc) && pc == floor(pc) && pc >= 1 && pc <= max_k,
      "Choose a whole PC number within the available range."
    ))
    values <- (as.numeric(photo()$x) - pca$mean) * pca$rotation[, pc]
    list(pc = pc, values = values, score = sum(values))
  })

  output$search_pc_score <- shiny::renderUI({
    contribution <- pc_contributions()
    result_strip(sprintf("PC%d score", contribution$pc), sprintf("%.1f", contribution$score))
  })

  output$search_explain_photo <- shiny::renderPlot({
    old <- graphics::par(mar = c(3, 1, 1, 1))
    on.exit(graphics::par(old))
    draw_shoe(photo()$x, "")
  }, res = 96)

  output$search_pc_contributions <- shiny::renderPlot({
    contribution <- pc_contributions()
    pixels <- vec_to_matrix(as.numeric(contribution$values))
    limit <- max(abs(pixels))
    scaled <- if (limit > 0) pixels / limit else pixels
    palette <- grDevices::colorRampPalette(c("#2166ac", "#ffffff", "#b2182b"))(201L)
    colors <- matrix(palette[round(100 * scaled) + 101L], nrow(pixels), ncol(pixels))
    old <- graphics::par(mar = c(3, 1, 1, 1))
    on.exit(graphics::par(old))
    graphics::plot.new()
    graphics::plot.window(c(0, 1), c(0, 1), asp = 1, xaxs = "i", yaxs = "i")
    graphics::rasterImage(as.raster(colors), 0, 0, 1, 1, interpolate = FALSE)
    graphics::rect(0, 0, 1, 1, border = "#dddddd")
    graphics::mtext(sprintf("Color range: %+.2g to %+.2g", -limit, limit),
                    side = 1, line = 1, cex = 0.8)
  }, res = 96)

  # Evaluate preset settings only when requested, using one shared set of photos.
  evaluation <- shiny::eventReactive(input$search_run_evaluation, {
    shiny::validate(shiny::need(!is.null(sc_labels),
      "Add a valid data/selfcheck/labels.csv with photo and category columns."))
    labels <- split(trimws(as.character(sc_labels$category)), sc_labels$photo)
    labels <- lapply(labels, function(values) unique(values[!is.na(values) & nzchar(values)]))
    filenames <- intersect(sc_files, names(labels)[lengths(labels) == 1L])
    photos <- lapply(filenames, function(filename) {
      tryCatch(read_photo(file.path("data", "selfcheck", filename)),
               shiny.silent.error = function(error) NULL)
    })
    usable <- !vapply(photos, is.null, logical(1))
    truth <- vapply(labels[filenames[usable]], function(values) values[1L], character(1))
    photos <- photos[usable]
    total <- length(photos)
    shiny::validate(shiny::need(total > 0L,
      "No readable Self-check photos have an unambiguous category label."))

    baseline_k <- min(34L, max_k)
    settings <- expand.grid(
      K = sort(unique(pmin(c(5L, 10L, 20L, 34L, 50L), max_k))),
      Distance = c("euclidean", "cosine"),
      stringsAsFactors = FALSE
    )
    settings$Baseline <- settings$K == baseline_k & settings$Distance == "euclidean"
    settings$Correct <- integer(nrow(settings))
    settings$Unclassified <- integer(nrow(settings))

    # withProgress: 설정 10개를 차례로 계산하는 동안 진행 막대 표시
    shiny::withProgress(message = "Comparing settings...", value = 0, {
    for (row in seq_len(nrow(settings))) {
      shiny::incProgress(1 / nrow(settings))
      k <- settings$K[row]
      method <- settings$Distance[row]
      if (method == "cosine") {
        catalogue <- pca$scores[, seq_len(k), drop = FALSE]
        enough_neighbors <- sum(rowSums(catalogue^2) > 0) >= 5L
      }
      predictions <- vapply(photos, function(pixels) {
        if (method == "cosine" &&
            (!enough_neighbors || sum(get_scores(pixels, pca, k)^2) == 0)) {
          return(NA_character_)
        }
        result <- search_shoe(pixels, pca, k, exclude_id = NULL,
                              true_category = NULL, method = method)
        predict_category(result$matches)
      }, character(1))
      settings$Correct[row] <- sum(predictions == truth, na.rm = TRUE)
      settings$Unclassified[row] <- sum(is.na(predictions))
    }
    })

    settings$Total <- total
    settings <- settings[order(-settings$Correct, settings$Unclassified,
                               !settings$Baseline), ]
    settings$Accuracy <- sprintf("%.1f%%", 100 * settings$Correct / total)
    settings$Baseline <- ifelse(settings$Baseline, "Yes", "")
    list(
      table = settings[, c("K", "Distance", "Baseline", "Correct", "Total",
                            "Accuracy", "Unclassified")],
      skipped = length(sc_files) - total,
      total = total
    )
  })

  output$search_evaluation_summary <- shiny::renderUI({
    results <- evaluation()
    comparison <- results$table
    baseline <- comparison[comparison$Baseline == "Yes", , drop = FALSE]
    best <- comparison[comparison$Correct == max(comparison$Correct), , drop = FALSE]
    describe <- function(rows) {
      sprintf("K=%d · %s · %d/%d (%s)", rows$K, rows$Distance,
              rows$Correct, rows$Total, rows$Accuracy)
    }
    shiny::tagList(
      shiny::p(sprintf("Evaluated %d photo(s). Skipped %d with missing or conflicting labels or unreadable files.",
                       results$total, results$skipped)),
      layout_columns(col_widths = c(6, 6),
        result_strip("Baseline", describe(baseline), ok = FALSE),
        # 동점 1등이 여러 개면 첫 번째만 크게, 나머지는 개수만 (전체는 아래 표)
        result_strip(if (nrow(best) == 1L) "Best on Self-check" else "Joint best on Self-check",
                     describe(best[1, , drop = FALSE]),
                     if (nrow(best) > 1L) paste0("+", nrow(best) - 1L, " more tied (see table)")))
    )
  })

  output$search_evaluation <- shiny::renderTable({
    shiny::req(!is.null(sc_labels))
    evaluation()$table
  }, striped = TRUE, rownames = FALSE)

  # Contract used by Explain PCA; do not rename these fields.
  # ==========================================================
  # 7. 다른 탭과 연결
  # 선택 사진 x와 K를 반응형 값으로 반환한다.
  # app.R에서 이 반환값을 selected로 받아 Explain PCA 탭에 전달한다.
  # 사진이나 K를 바꾸면 Explain PCA도 같은 선택을 사용할 수 있다.
  # 이름 x와 K는 탭 사이 약속이므로 유지한다.
  # ==========================================================
  list(x = shiny::reactive(photo()$x), K = shiny::reactive(input$search_K))
}
