# ============================================================
# tab_search.R  (담당: A 정세은)  - Shoe Search 탭
# ------------------------------------------------------------
# input ID는 모두 search_ 로 시작 (다른 탭과 안 겹치게)
#
# 공용 함수 (R/pca_helpers.R, README 표 참고)
#   read_shoe(path), prepare_upload(path)      사진 -> 4,096 벡터
#   search_shoe(x, pca, K, exclude_id = , method = , rule = , true_category = )
#     -> matches(top 5 표), best_id, prediction, correct, reconstructed
#   vec_to_matrix(x)                           그림 그릴 때 64x64 행렬로
#
# 과제 요구: Best match(사진 + 평균 신발 + K개 PC로 복원한 사진), top 5,
#            예측 카테고리, 맞았는지 여부. 카탈로그 id로 고르면 그 사진은 검색에서 제외.
# ============================================================

search_ui <- function() {
  tabPanel("Shoe Search",
    sidebarLayout(
      sidebarPanel(
        radioButtons("search_src", "Photo", c("Catalogue", "Self-check", "Upload"), inline = TRUE),
        numericInput("search_cat_id", "Catalogue id", 1, 1, 2000),
        selectInput("search_sc_file", "Self-check photo", sprintf("selfcheck_%02d.png", 1:4)),
        fileInput("search_photo", "Upload", accept = c(".jpg", ".jpeg", ".png")),
        sliderInput("search_K", "Number of PCs (K)", 1, 100, 34)
        # K = 34: 카탈로그 자기 제외 정확도가 가장 높았던 값 (build_pca.R 결과, 75.5%)
      ),
      mainPanel(
        textOutput("search_result")   # TODO(세은): 사진, top 5, 예측, 정답 여부를 보기 좋게
      )
    )
  )
}

search_server <- function(input, output, session, pca) {
  sc_labels <- read.csv("data/selfcheck/labels.csv")

  # 고른 사진 하나를 정리: x(4,096 벡터), 제외할 id, 정답 카테고리
  photo <- reactive({
    if (input$search_src == "Catalogue") {
      req(input$search_cat_id)
      id <- input$search_cat_id
      list(x = read_shoe(file.path("data/shoes", sprintf("%04d.png", id))),
           exclude_id = id,
           truth = pca$meta$category[pca$meta$id == id])
    } else if (input$search_src == "Self-check") {
      f <- input$search_sc_file
      list(x = read_shoe(file.path("data/selfcheck", f)),
           exclude_id = NULL,
           truth = sc_labels$category[sc_labels$photo == f])
    } else {
      req(input$search_photo)
      list(x = prepare_upload(input$search_photo$datapath),
           exclude_id = NULL,
           truth = NULL)               # 업로드 사진은 정답을 모름
    }
  })

  result <- reactive({
    p <- photo()
    search_shoe(p$x, pca, input$search_K, exclude_id = p$exclude_id,
                true_category = p$truth)
  })

  # TODO(세은): 아래 텍스트를 사진·표·그림으로 바꾸기
  output$search_result <- renderText({
    r <- result()
    paste0("Best match: id ", r$best_id, " | Prediction: ", r$prediction,
           " | Correct: ", r$correct,
           " | Top 5: ", paste(r$matches$id, collapse = ", "))
  })

  # Explain PCA 탭이 쓰는 값 (이름 바꾸지 않기)
  list(x = reactive(photo()$x), K = reactive(input$search_K))
}
