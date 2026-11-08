# ============================================================
# tab_ourshoes.R  (담당: C 김지우)  - Our Shoes 탭
# ------------------------------------------------------------
# input ID는 모두 ourshoes_ 로 시작
# 사진 위치: data/our_shoes/이름_카테고리_번호.jpg  (예: Jiwoo_Sandals_1.jpg)
#   카테고리는 Boots, Sandals, Shoes, Slippers 중 하나 (shoes_meta.csv와 같은 철자)
#   사진을 넣거나 빼면 앱을 다시 켤 때 자동으로 반영됨
#
# 과제 요구: (1) 팀원 신발 사진 전부를 이름·카테고리와 함께 보여 주기
#            (2) 위젯으로 하나 고르면 best match, top 5, 맞았는지 보여 주기
# 우리 사진은 카탈로그에 없는 실제 사진이라 prepare_upload()로
# 업로드 사진과 똑같이 64x64 흑백으로 바꾼 뒤 검색한다.
# ============================================================

ourshoes_ui <- function() {
  tabPanel("Our Shoes",
    p("Can our app recognize real shoes it has never seen?"),
    h4("Our shoes"),
    uiOutput("ourshoes_gallery"),
    hr(),
    sidebarLayout(
      sidebarPanel(
        uiOutput("ourshoes_pick"),
        sliderInput("ourshoes_K", "Number of PCs (K)", 1, 100, 34)
        # K는 이 탭 안에 따로 둠 (Shoe Search 탭과 상관없이 작동). 기본 34 = Shoe Search와 같은 값
      ),
      mainPanel(
        uiOutput("ourshoes_best"),
        h4("Top 5"),
        uiOutput("ourshoes_top5_img"),
        tableOutput("ourshoes_top5"),
        h4(textOutput("ourshoes_pred"))
      )
    )
  )
}

# 사진 한 장 + 밑에 글자 (갤러리, best match, top 5에서 같이 씀)
#   src는 브라우저 주소 (아래 addResourcePath로 data 폴더를 열어 둔 것)
ourshoes_card <- function(src, caption) {
  div(style = "display:inline-block; margin:6px; text-align:center;",
      img(src = src, height = 128, style = "image-rendering:pixelated;"),
      br(), caption)
}

ourshoes_server <- function(input, output, session, pca) {
  # 파일 이름에서 이름, 카테고리 꺼내기: Jiwoo_Sandals_1.jpg -> Jiwoo, Sandals
  files <- list.files("data/our_shoes", pattern = "\\.(jpe?g|png)$", ignore.case = TRUE)
  info  <- if (length(files) == 0) NULL else {
    parts <- strsplit(tools::file_path_sans_ext(files), "_")
    data.frame(file = files,
               name = sapply(parts, `[`, 1),
               category = sapply(parts, `[`, 2))
  }

  # data 폴더 안 사진을 img()로 보여 주려면 브라우저 주소가 필요함
  #   data/shoes/0001.png      -> "shoes/0001.png"
  #   data/our_shoes/xxx.jpg   -> "our_shoes/xxx.jpg"
  addResourcePath("shoes", "data/shoes")
  if (!is.null(info)) addResourcePath("our_shoes", "data/our_shoes")

  # (1) 갤러리: 사람마다 한 줄
  output$ourshoes_gallery <- renderUI({
    if (is.null(info)) return(p("data/our_shoes/ 에 사진을 넣어 주세요."))
    lapply(split(info, info$name), function(d)
      div(lapply(seq_len(nrow(d)), function(i)
        ourshoes_card(file.path("our_shoes", d$file[i]),
                      paste(d$name[i], "-", d$category[i])))))
  })

  # (2) 신발 고르는 위젯
  output$ourshoes_pick <- renderUI({
    req(info)
    selectInput("ourshoes_file", "Choose a shoe",
                setNames(info$file, paste(info$name, info$category, sep = " - ")))
  })

  # 고른 사진으로 검색 (search_shoe는 R/pca_helpers.R)
  result <- reactive({
    req(info, input$ourshoes_file)
    row <- info[info$file == input$ourshoes_file, ]
    x <- prepare_upload(file.path("data/our_shoes", row$file))
    search_shoe(x, pca, input$ourshoes_K, true_category = row$category)
  })

  # best match: 내 사진과 가장 가까운 카탈로그 사진을 나란히
  output$ourshoes_best <- renderUI({
    r <- result()
    m <- r$matches[1, ]
    div(h4("Best match"),
        ourshoes_card(file.path("our_shoes", input$ourshoes_file), "Our shoe"),
        ourshoes_card(sprintf("shoes/%04d.png", m$id),
                      paste0("id ", m$id, " - ", m$category)))
  })

  # top 5: 사진 5장 + 표 (id, 카테고리, 거리)
  output$ourshoes_top5_img <- renderUI({
    m <- result()$matches
    lapply(seq_len(nrow(m)), function(i)
      ourshoes_card(sprintf("shoes/%04d.png", m$id[i]),
                    paste0(m$rank[i], ". id ", m$id[i])))
  })
  output$ourshoes_top5 <- renderTable(result()$matches, digits = 1)

  # 예측(top 5 중 가장 많은 카테고리)과 정답 여부
  output$ourshoes_pred <- renderText({
    r <- result()
    truth <- info$category[info$file == input$ourshoes_file]
    paste0("Prediction: ", r$prediction, " | Truth: ", truth, " | ",
           if (r$correct) "Correct" else "Wrong")
  })
}
