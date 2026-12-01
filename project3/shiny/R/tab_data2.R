# ============================================================
# tab_data2.R  (담당: 김다빈)  - Data 2 탭 (EDA)
# ------------------------------------------------------------
# 과제: Project 2에서 안 쓴 데이터셋으로 EDA, "What did you learn"
# input/output ID는 모두 data2_ 로 시작
# 아래는 빈 틀(예시). 데이터를 정하면 내용만 바꾸면 됨.
#   tab_intro()  탭 맨 위 질문 카드      (R/ui_common.R)
#   plot_card()  그래프 카드 + 전체화면  (R/ui_common.R)
# ============================================================

data2_ui <- function() {
  nav_panel("Data 2",
    tab_intro("Question: (what do we want to learn from this dataset?)",
              "What we learned: (one-sentence takeaway)"),
    layout_sidebar(
      sidebar = sidebar(title = "Options",
        helpText("Inputs for this tab go here.")
      ),
      plot_card("Figure 1", plotOutput("data2_plot1"),
                footer = "What this figure shows in one sentence.")
    )
  )
}

data2_server <- function(input, output, session) {
  output$data2_plot1 <- renderPlot({
    plot.new(); text(0.5, 0.5, "Data 2 coming soon", col = "grey50", cex = 1.3)
  })
}
