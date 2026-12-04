# ============================================================
# tab_ourshoes.R  (담당: C 김지우)  - Our Shoes 탭
# ------------------------------------------------------------
# input ID는 모두 ourshoes_ 로 시작
# 사진 위치: data/our_shoes/이름_카테고리_번호.jpg  (예: Jiwoo_Sandals_1.jpg)
#   화면: 왼쪽 신발장(사람마다 선반 한 칸)에서 신발을 누르면 오른쪽에 검색 결과
#   카테고리는 Boots, Sandals, Shoes, Slippers 중 하나 (shoes_meta.csv와 같은 철자)
#   사진을 넣거나 빼면 앱을 다시 켤 때 자동으로 반영됨
#
# 과제 요구: (1) 팀원 신발 사진 전부를 이름·카테고리와 함께 보여 주기
#            (2) 위젯으로 하나 고르면 best match, top 5, 맞았는지 보여 주기
# 우리 사진은 카탈로그에 없는 실제 사진이라 prepare_upload()로
# 업로드 사진과 똑같이 64x64 흑백으로 바꾼 뒤 검색한다.
#
# [처음 읽는 사람을 위한 안내]
# 화면: 왼쪽 신발장(문이 열리는 애니메이션) / 오른쪽 검색 결과 (best match, 맞았나, top 5)
# 흐름 (ourshoes_server)
#   1) data/our_shoes 폴더의 사진 이름을 읽어 이름, 카테고리를 꺼냄 (사진만 넣으면 자동 반영)
#   2) 신발을 누르면 picked() 가 그 파일로 바뀜 (reactiveVal = 값을 담아 두는 상자)
#   3) result() 가 그 사진으로 검색 -> 아래 output 들이 결과를 그림
# 신발장에 보이는 그림은 배경을 지운 PNG (www/our_shoes_cut, build/build_shoe_cutouts.R 로 만듦),
# 검색에는 원본 사진을 씀.
# ============================================================

ourshoes_ui <- function() {
  tabPanel("Our Shoes",
    tab_intro("Question: can our app recognize real shoes it has never seen?",
              "Click a shoe in our shoe cabinet. Its photo is converted to 64 x 64 grayscale and searched in the catalogue."),
    layout_columns(col_widths = c(6, 6),
      # 왼쪽: 신발장 (사람마다 선반 한 칸, 신발을 누르면 그 신발로 검색)
      #   문 두 짝은 선반 위에 겹쳐 그린 판. 탭을 열 때마다 CSS 애니메이션으로 양쪽으로 열림 (R/ui_common.R)
      #   문은 uiOutput 밖에 둬서 신발을 눌러 선반을 다시 그릴 때는 문이 다시 닫히지 않음
      card(full_screen = TRUE,
        card_header("Our shoe cabinet"),
        div(class = "cabinet",
          uiOutput("ourshoes_gallery"),
          div(class = "door left"), div(class = "door right"))
      ),
      # 오른쪽: K + 결과
      div(
        toolbar(col_widths = 12,
          sliderInput("ourshoes_K",
            info_label("Number of PCs (K)", "Separate from Shoe Search. Default 34 = the same value."),
            1, 100, 34)
          # K는 이 탭 안에 따로 둠 (Shoe Search 탭과 상관없이 작동). 기본 34 = Shoe Search와 같은 값
        ),
        uiOutput("ourshoes_pred"),           # 예측 결과 한 줄 띠
        card(card_header("Best match"), uiOutput("ourshoes_best")),
        navset_card_tab(title = "Top 5",
          nav_panel("Photos", uiOutput("ourshoes_top5_img")),
          nav_panel("Table", tableOutput("ourshoes_top5"))
        )
      )
    )
  )
}

# 사진 한 장 + 밑에 글자 (갤러리, best match, top 5에서 같이 씀)
#   src는 브라우저 주소 (아래 addResourcePath로 data 폴더를 열어 둔 것)
ourshoes_card <- function(src, caption) {
  div(class = "shoe-tile",
      img(src = src, style = "image-rendering:pixelated;"),
      div(caption))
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

  # (1) 지금 고른 신발 (처음엔 첫 번째 사진). 신발장에서 누르면 바뀜
  picked <- reactiveVal(if (is.null(info)) NULL else info$file[1])
  observeEvent(input$ourshoes_click, picked(input$ourshoes_click))

  # (2) 신발장 선반: 사람마다 한 칸 = 왼쪽 이름표 + 신발들
  #   신발을 누르면 브라우저가 input$ourshoes_click 에 파일 이름을 보냄 (Shiny.setInputValue)
  output$ourshoes_gallery <- renderUI({
    if (is.null(info)) return(p("data/our_shoes/ 에 사진을 넣어 주세요."))
    lapply(split(info, info$name), function(d)
      div(class = "shelf",
        div(class = "plate", d$name[1]),
        lapply(seq_len(nrow(d)), function(i)
          div(class = paste("shoe-slot", if (identical(d$file[i], picked())) "picked"),
              onclick = sprintf("Shiny.setInputValue('ourshoes_click', '%s', {priority: 'event'})", d$file[i]),
              title = "Click to search with this shoe",
              # 신발장에는 배경을 지운 PNG (www/our_shoes_cut). 검색에는 원본 사진을 씀
              img(src = file.path("our_shoes_cut", sub("\\.[^.]+$", ".png", d$file[i]))),
              div(class = "cat", d$category[i])))))
  })

  # 고른 사진으로 검색 (search_shoe는 R/pca_helpers.R)
  result <- reactive({
    req(info, picked())
    row <- info[info$file == picked(), ]
    x <- prepare_upload(file.path("data/our_shoes", row$file))
    search_shoe(x, pca, input$ourshoes_K, true_category = row$category)
  })

  # best match: 내 사진과 가장 가까운 카탈로그 사진을 나란히
  output$ourshoes_best <- renderUI({
    r <- result()
    m <- r$matches[1, ]
    layout_columns(col_widths = c(6, 6),
        ourshoes_card(file.path("our_shoes", picked()), "Our shoe"),
        ourshoes_card(sprintf("shoes/%04d.png", m$id),
                      paste0("id ", m$id, " - ", m$category)))
  })

  # top 5: 사진 5장 + 표 (id, 카테고리, 거리)
  output$ourshoes_top5_img <- renderUI({
    m <- result()$matches
    do.call(layout_column_wrap, c(list(width = "90px", fill = FALSE),
      lapply(seq_len(nrow(m)), function(i)
        ourshoes_card(sprintf("shoes/%04d.png", m$id[i]),
                      paste0(m$rank[i], ". ", m$category[i])))))
  })
  output$ourshoes_top5 <- renderTable(result()$matches, digits = 1)

  # 예측(top 5 중 가장 많은 카테고리)과 정답 여부
  output$ourshoes_pred <- renderUI({
    r <- result()
    truth <- info$category[info$file == picked()]
    # 한 줄 띠: 맞으면 왼쪽 오렌지 줄, 틀리면 회색 줄 (R/ui_common.R)
    result_strip("Prediction", r$prediction, paste("Truth:", truth),
      if (r$correct) "Correct" else "Wrong", ok = r$correct)
  })
}
