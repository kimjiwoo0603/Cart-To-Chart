# ============================================================
# tab_ourshoes.R  (담당: C 김지우)  - Our Shoes 탭
# ------------------------------------------------------------
# input ID는 모두 ourshoes_ 로 시작
# 사진 위치: data/our_shoes/이름_카테고리_번호.jpg  (예: Jiwoo_Sandals_1.jpg)
#   카테고리는 Boots, Sandals, Shoes, Slippers 중 하나 (shoes_meta.csv와 같은 철자)
# 업로드 사진과 같은 변환(prepare_upload) 후 검색
# ============================================================

ourshoes_ui <- function() {
  tabPanel("Our Shoes",
    p("Can our app recognize real shoes it has never seen?"),
    uiOutput("ourshoes_pick"),
    textOutput("ourshoes_result")      # TODO(지우): 사진 갤러리, best match, top 5, 정답 여부
  )
}

ourshoes_server <- function(input, output, session, pca) {
  files <- list.files("data/our_shoes", pattern = "\\.(jpe?g|png)$", ignore.case = TRUE)
  info  <- if (length(files) == 0) NULL else {
    parts <- strsplit(tools::file_path_sans_ext(files), "_")
    data.frame(file = files,
               name = sapply(parts, `[`, 1),
               category = sapply(parts, `[`, 2))
  }

  output$ourshoes_pick <- renderUI({
    if (is.null(info)) return(p("data/our_shoes/ 에 사진을 넣어 주세요."))
    selectInput("ourshoes_file", "Shoe", setNames(info$file, paste(info$name, info$category)))
  })

  output$ourshoes_result <- renderText({
    req(info, input$ourshoes_file)
    row <- info[info$file == input$ourshoes_file, ]
    x <- prepare_upload(file.path("data/our_shoes", row$file))
    r <- search_shoe(x, pca, input$search_K, true_category = row$category)
    paste0("Prediction: ", r$prediction, " | Truth: ", row$category, " | Correct: ", r$correct)
  })
}
