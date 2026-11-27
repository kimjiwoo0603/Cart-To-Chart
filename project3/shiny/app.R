# ============================================================
# app.R  (담당: 김다빈 - 통합)
# ------------------------------------------------------------
# 이 파일은 "조립"만 한다. 각 탭의 내용은 R/tab_*.R 에 있고,
# Shiny가 R/ 폴더의 파일을 자동으로 불러오므로 source() 는 필요 없다.
#
# 실행: RStudio에서 이 파일을 열고 오른쪽 위 [Run App]
#       (작업 폴더 = project3/shiny, data/pca.rds 가 있어야 함)
# 규칙: app.R 안에 install.packages() 넣지 않기, 경로는 상대경로만
# ============================================================

library(shiny)
library(magick)

pca <- load_pca("data/pca.rds")   # build/build_pca.R 이 만든 파일 (R/pca_helpers.R)

ui <- navbarPage(
  "Cart To Chart",                # 앱 제목 = 팀 이름
  search_ui(),                    # A 정세은   R/tab_search.R
  explain_ui(),                   # B 안서연   R/tab_explain.R
  ourshoes_ui(),                  # C 김지우   R/tab_ourshoes.R
  data1_ui(),                     # D 남지원   R/tab_data1.R
  ai_ui()                         # E 김다빈   R/tab_ai.R
)

server <- function(input, output, session) {
  # Shoe Search에서 고른 사진과 K를 돌려받아 Explain PCA에 넘긴다
  selected <- search_server(input, output, session, pca)
  explain_server(input, output, session, pca, selected)
  ourshoes_server(input, output, session, pca)
  data1_server(input, output, session)
  ai_server(input, output, session)
}

shinyApp(ui, server)
