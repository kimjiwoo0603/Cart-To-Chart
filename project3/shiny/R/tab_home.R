# ============================================================
# tab_home.R  (담당: 김지우)  - Home 탭 (첫 화면)
# ------------------------------------------------------------
# 1) 최종 결론 배너  2) 흐름 3줄 (Why / How / What we got)
# 3) 3칸 카드 (Data 1 -> Data 2 -> Insight), 버튼으로 탭 이동  4) 통로 목록 5줄 (바코드)
# 5) Terms 탭으로 가는 링크 한 줄 (용어 설명은 R/tab_terms.R 로 옮김)
# input/output ID는 모두 home_ 으로 시작
#
# [처음 읽는 사람을 위한 안내]
# 화면 위에서 아래로 (home_ui)
#   1) 큰 배너: 최종 결론 한 문장 + 그림 (그림 함수 ins_hero_art 는 R/tab_insight.R 에 있음)
#   2) 흐름 3줄: 왜 -> 어떻게 -> 무엇을 얻었나 (wh_row)
#   3) 3칸 카드: Data 1 -> Data 2 -> Insight (ins_cards(go = TRUE), 역시 tab_insight.R)
#   4) 통로 목록: 번호 + 제목 + 질문 + 바코드. 줄을 누르면 그 탭으로 이동
#   5) Terms 탭 링크 (누르면 이동: R/tab_terms.R 의 terms_server)
#
# 버튼이 움직이는 원리 (home_server)
#   observeEvent(input$버튼이름, nav_select("main_nav", "탭이름"))
#   = "이 버튼이 눌리면, 위쪽 메뉴(main_nav)에서 그 탭을 연다"
#   main_nav 는 app.R 의 page_navbar(id = "main_nav") 이름.
#
# 이런 걸 바꾸고 싶으면
#   - 결론 문장          -> home_ui 안 배너 부분 (Insight 탭 Final insight 문장과 같게 유지)
#   - 통로 줄 글자        -> home_ui 안 aisle("번호", "제목", "질문", "버튼이름") 부분
#   - 버튼이 여는 탭       -> 아래 home_server 의 nav_select
# ============================================================

# 흐름 한 줄: 왼쪽 작은 주황 이름표 (Why / How / What we got) + 오른쪽 한 문장
wh_row <- function(label, text) div(class = "wh-row", div(class = "wh-label", label), div(class = "wh-text", text))

home_ui <- function(pca) {
  # Home = 이 사이트가 말하려는 이야기 한 편 (2026-12-03 개편)
  #   1) 배너: 최종 결론 한 문장 (Insight 탭 Final insight 와 같은 문장, 그림도 같은 ins_hero_art)
  #   2) 3칸 카드: 리뷰가 나빠지는 때(Data 1) -> 검색 급증(Data 2) -> 미리 준비(Insight), 칸마다 버튼
  #      (2026-12-03 지우 요청: Insight 탭의 3칸을 Home 에도, 순서는 메뉴와 같게 Data 1 -> Data 2 -> Insight)
  #   3) 통로 목록 5줄 (PCA, Data 1, Data 2, Insight, AI), 줄을 누르면 해당 탭으로
  # 통로(aisle) 한 줄: 번호 + 제목 + 질문 + 바코드 + 화살표. 줄 전체가 버튼(actionLink)
  #   바코드에 마우스를 올리면 빨간 스캔선이 지나감 (ui_common.R 의 barcode() + CSS)
  aisle <- function(no, title, question, link_id) {
    actionLink(link_id, class = "aisle-row", label = tagList(
      span(class = "no", no),
      div(div(class = "ttl", title), div(class = "q", question)),
      barcode(as.integer(no)),
      span(class = "go", icon("arrow-right"))))
  }
  nav_panel("Home", value = "home",
    div(class = "ins-hero mt-4",
      div(class = "ins-art", ins_hero_art()),
      div(class = "ins-text",
        div(class = "home-eyebrow", "Cart To Chart"),
        div(class = "ins-l1", "An unusual search spike is an"),
        div(class = "ins-l2", "early warning."),
        div(class = "ins-l3", "Check quality now. Prepare stock and delivery for the next ",
            span(class = "accent-text", "1-4 months.")),
        p(class = "mt-3 mb-0 text-body-secondary",
          "What shoppers put in their carts, turned into charts. For sellers and inventory planners.")),
      div(class = "ins-bubble", "Stay ahead of the next spike!")),

    # 한눈에 보는 흐름 3줄: 왜 했나 -> 어떻게 했나 -> 무엇을 얻었나 (2026-12-06 첫 방문자 피드백)
    #   결론 배너만으로는 처음 보는 사람이 연구의 흐름을 잡기 어려워서, 배너 바로 아래 짧게 요약
    #   글을 바꾸면 Streamlit app.py 의 why_how_what() 도 같이 바꾸기
    div(class = "why-how mt-4",
      wh_row("Why",
             "In spring 2020, searches for some home products jumped overnight. Does a spike mean trouble for sellers, and when?"),
      wh_row("How",
             "We matched 553,604 Amazon reviews with Google searches and counted negative reviews with our own classifier (Data 1). Then we checked 11 years of searches with STL to see how unusual the spike was (Data 2)."),
      wh_row("What we got",
             "Hobby goods get quality complaints right away; stockpile goods get stock and delivery complaints 1-4 months later. So a spike is an early warning, and the Insight tab turns it into a plan.")),

    # 3칸 카드 (Insight 탭의 Final insight 와 같은 것, R/tab_insight.R 의 ins_cards). 칸마다 그 탭으로 가는 버튼
    h4(class = "mt-5 mb-2", "How we know, in three steps"),
    ins_cards(go = TRUE),

    # 통로 목록 5줄 (PCA 포함, 전처럼 유지): 줄을 누르면 해당 탭으로 이동
    card(class = "mt-4",
      card_header("Aisles"),
      aisle("01", "PCA", "How can 34 numbers describe a shoe photo and find look-alikes?", "home_go_pca"),
      aisle("02", "Data 1", "When searches for a product spiked in 2020, did its reviews turn more negative, and why?", "home_go_data1"),
      aisle("03", "Data 2", "Was the 2020 search spike really unusual? 11 years of Google searches, split by STL.", "home_go_data2"),
      aisle("04", "Insight", "Our final insight, and a toy to plan for a spike.", "home_go_insight_aisle"),
      aisle("05", "AI", "What did AI do, what did we do, and what did we learn?", "home_go_ai")),

    # 용어 설명은 상단 메뉴 Terms 탭으로 옮김 (R/tab_terms.R, 2026-12-06 첫 방문자 피드백). 여기는 링크 한 줄만
    div(class = "home-more mt-4 mb-4",
      "New to PCA, eigenshoes, odds ratios or STL? ",
      actionLink("home_go_terms", tagList("All terms are in the ", strong("Terms"), " tab ", icon("arrow-right"))))
  )
}

# 버튼을 누르면 page_navbar(id = "main_nav") 의 해당 탭으로 이동
# (탭 이름 = 각 tabPanel 의 제목. 제목을 바꾸면 여기도 같이 바꾸기)
home_server <- function(input, output, session) {
  observeEvent(input$home_go_pca, {
    nav_select("main_nav", "PCA"); nav_select("pca_nav", "Shoe Search")
  })
  observeEvent(input$home_go_data1, nav_select("main_nav", "Data 1"))
  observeEvent(input$home_go_data2, nav_select("main_nav", "Data 2"))
  observeEvent(input$home_story_data1, nav_select("main_nav", "Data 1"))
  observeEvent(input$home_story_data2, nav_select("main_nav", "Data 2"))
  observeEvent(input$home_go_insight, nav_select("main_nav", "insight"))
  observeEvent(input$home_go_insight_aisle, nav_select("main_nav", "insight"))
  observeEvent(input$home_go_ai,    nav_select("main_nav", "AI"))
}
