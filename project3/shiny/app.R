# ============================================================
# app.R  (통합: 김지우)
# ------------------------------------------------------------
# 이 파일은 "조립"만 한다. 각 탭의 내용은 R/tab_*.R 에 있고,
# Shiny가 R/ 폴더의 파일을 자동으로 불러오므로 source() 는 필요 없다.
# 공통 디자인(색, 글꼴, 카드 모양)은 R/ui_common.R, PCA 공용 함수는 R/pca_helpers.R 에 있다.
#
# [로컬에서 실행하는 법]
#   주의: 이 저장소 폴더에는 data/pca.rds 와 신발 사진(data/shoes)이 없다 (용량이 커서 git 에 안 올림).
#         그래서 여기서 바로 Run App 을 누르면 "gzfile(file, "rb") ... 커넥션을 열 수 없습니다" 에러가 난다.
#   해결: 코드 + 데이터를 모은 배포 폴더를 만들어 그곳에서 실행한다 (deploy_p3.R 이 대신 해 줌).
#
#   PowerShell (한 줄씩):
#     cd "C:\Users\kjw06\Desktop\EWHA\2학년\2학기\빅데이터시각화\팀플\Project 1\데이터셋\Cart-To-Chart\project3\shiny"
#     Set-Alias Rscript "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" -Force
#     git pull
#     Rscript deploy_p3.R copy     # 최신 코드 + P2 폴더의 pca.rds, 신발 사진을 배포 폴더로 복사
#     Rscript deploy_p3.R run      # 배포 폴더에서 앱 실행, 브라우저가 열림 (끝내려면 Ctrl + C)
#
#   RStudio 로 하려면: 위의 copy 까지 한 뒤
#     팀플\Project 3\cart-to-chart-p3-deploy\app.R 을 열고 오른쪽 위 [Run App]
#
#   코드를 고칠 때: 저장소 쪽 R/tab_*.R 을 고친다 (배포 폴더는 복사본이라 다음 copy 때 덮어써짐).
#                  고친 뒤 copy -> run 으로 다시 확인.
#
# [파일 지도] 화면 순서대로
#   Home              R/tab_home.R      첫 화면: 결론 배너, 3칸 카드, 통로 목록
#   PCA > Shoe Search R/tab_search.R    사진 고르기 -> 닮은 신발 찾기
#   PCA > Explain PCA R/tab_explain.R   PCA 를 6단계로 설명 (평균, 점수 지도, eigenshoe, 점수, 복원, K)
#   PCA > Our Shoes   R/tab_ourshoes.R  우리 팀 신발 사진으로 검색 (신발장)
#   Data 1            R/tab_data1.R     리뷰 부정 글 분석 (언제, 무엇에 불만이 늘었나)
#   Data 2            R/tab_data2.R     10년 검색량 STL (2020년 봄이 얼마나 이례적이었나)
#   Insight           R/tab_insight.R   최종 결론 + 토이 Plan for a spike
#   AI                R/tab_ai.R        윤리 서약, AI 와 우리가 한 일, 소감, 맡은 일
#   Terms (오른쪽 끝)   R/tab_terms.R     용어 사전 (PCA / Data 1 / Data 2), 다른 탭의 링크로도 열림
#
# [Shiny 앱의 기본 구조] 탭 파일마다 같은 모양
#   xxx_ui()      화면 설계도 (어디에 무엇을 놓을지). 아래 page_navbar 에 차례로 넣는다.
#   xxx_server()  계산 (입력을 읽고 그래프, 표를 만들어 output 에 넣기). 아래 server 에서 차례로 부른다.
#   input/output 이름은 탭마다 앞에 붙는 말이 다르다 (search_, explain_, data1_ ...) -> 이름이 겹치지 않게.
#
# 규칙: app.R 안에 install.packages() 넣지 않기, 경로는 상대경로만
#       새 R 패키지 쓰지 않기 (shinyapps.io 서버에 없을 수 있음, tidyr 도 안 씀)
# ============================================================

library(shiny)
library(bslib)
library(magick)

# PCA는 build/build_pca.R 에서 미리 한 번만 계산해 저장해 둔 것을 읽기만 한다
# (앱이 켜질 때 1번. 사용자가 무엇을 눌러도 PCA를 다시 계산하지 않음)
pca <- load_pca("data/pca.rds")

# page_navbar: 상단바에 탭을 나열하는 bslib 페이지
#   navset_underline = PCA 탭 안의 밑줄 탭 (Shoe Search -> Explain PCA -> Our Shoes)
#   nav_spacer = 이후 항목을 오른쪽 끝으로 밀기
ui <- page_navbar(
  title = ctc_title,              # 앱 제목 = 팀 이름 Cart To Chart
  window_title = "Cart To Chart",
  id = "main_nav",                # Home의 버튼이 nav_select()로 탭을 바꿀 때 쓰는 이름
  theme = ctc_theme,              # R/ui_common.R
  fillable = FALSE,
  home_ui(pca),                   # 김지우     R/tab_home.R
  # PCA: 상단바 탭 하나 + 안에서 밑줄 탭으로 이동
  nav_panel("PCA",
    terms_link("pca_go_terms"),   # 용어 링크 (R/tab_terms.R): 설명을 읽다가 바로 Terms 탭으로
    navset_underline(id = "pca_nav",
      search_ui(),                # 정세은     R/tab_search.R
      explain_ui(),               # 안서연     R/tab_explain.R
      ourshoes_ui()               # 김지우     R/tab_ourshoes.R
    )
  ),
  data1_ui(),                     # 김지우     R/tab_data1.R (리뷰 감정·불만 분석)
  data2_ui(),                     # 김다빈     R/tab_data2.R
  insight_ui(),                   # 김지우     R/tab_insight.R (Data 1 + Data 2 최종 인사이트 + Plan for a spike)
  ai_ui(),                        # 김지우     R/tab_ai.R
  nav_spacer(),
  terms_ui(),                     # 김지우     R/tab_terms.R (용어 사전, 오른쪽 끝 다크 모드 옆)
  nav_item(input_dark_mode(id = "dark_mode", mode = "dark"))   # 기본 = 다크 모드, 누르면 밝게
)

server <- function(input, output, session) {
  # 처음 접속하면 사용법 안내창을 한 번 띄운다 (닫기 버튼으로 닫음)
  showModal(modalDialog(
    title = tagList(ctc_logo(30), "Welcome to Cart To Chart"),
    tags$ol(
      tags$li("PCA: pick a shoe photo and see how 34 numbers find look-alike shoes."),
      tags$li("Data 1 / Data 2: Amazon reviews and 10 years of Google searches, and what we learned."),
      tags$li("Insight: our final takeaway, plus a toy to plan for a search spike."),
      tags$li("Hover over the ", icon("circle-info"), " icons for short explanations.")
    ),
    easyClose = TRUE, footer = modalButton("Start")
  ))

  home_server(input, output, session)
  # Shoe Search에서 고른 사진과 K를 돌려받아 Explain PCA에 넘긴다
  selected <- search_server(input, output, session, pca)
  explain_server(input, output, session, pca, selected)
  # Explain PCA 의 [Previous]/[Next] 버튼 (R/ui_common.R)
  step_nav_server(input, "explain_steps",
    c("1. Average", "2. Score map", "3. Eigenshoes", "4. Scores", "5. Rebuild", "6. Why K = 34?",
      "7. 75.5% is not good enough!", "8. Rotated shoes"),
    "explain_prev", "explain_next")
  ourshoes_server(input, output, session, pca)
  data1_server(input, output, session)
  data2_server(input, output, session)
  insight_server(input, output, session)
  ai_server(input, output, session)
  terms_server(input, output, session)   # 다른 탭의 "Terms" 링크 -> Terms 탭 열기
}

shinyApp(ui, server)
