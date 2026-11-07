# ============================================================
# tab_ai.R  (담당: E 김다빈)  - AI 탭
# ------------------------------------------------------------
# 과제 템플릿의 형식을 그대로 유지 (윤리 서약 문구, 두 표의 열 이름 바꾸지 않기)
# ============================================================

ai_ui <- function() {
  tabPanel("AI",
    h4("Ethics statement"),
    p("We understand the rules on data and AI use for this project, including following the license and privacy rules",
      "of every dataset we used, understanding all of our code, and knowing that presenting AI output as our own work may be",
      "academic misconduct. We certify that we have followed all of them. Any violation is our responsibility,",
      "and we agree to receive an F in this course if we have not."),
    p("Signed: TODO (every member)"),
    h4("What AI did and what we did"),
    tableOutput("ai_table"),
    h4("Reflection"),
    tableOutput("ai_reflection")
  )
}

ai_server <- function(input, output, session) {
  output$ai_table <- renderTable(data.frame(
    Tab           = c("Shoe Search", "Explain PCA", "Our Shoes", "Data 1"),
    `What AI did` = c("TODO", "TODO", "TODO", "TODO"),
    `What we did` = c("TODO", "TODO", "TODO", "TODO"),
    check.names = FALSE))
  output$ai_reflection <- renderTable(data.frame(
    Member     = c("김지우", "김다빈", "정세은", "남지원", "안서연"),
    Reflection = c("TODO", "TODO", "TODO", "TODO", "TODO")))
}
