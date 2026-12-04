# ============================================================
# tab_ai.R  (담당: 김지우)  - AI 탭
# ------------------------------------------------------------
# 과제 순서 그대로 4칸: Ethics -> What AI did and what you did -> Reflection -> Contribution
# 윤리 서약 문구는 바꾸지 않기.
# 팀원 글은 받는 대로 TBA 자리에 넣기.
# Streamlit 의 ai_text.py 와 글자 그대로 같게 유지 (한쪽 고치면 다른 쪽도)
#
# [처음 읽는 사람을 위한 안내]
# 글만 있는 탭. 화면(ai_ui)은 제목 + 표 자리, 표 내용은 ai_server 의 data.frame 에 있다.
# 팀원 글 넣는 법: ai_server 에서 해당 줄의 TBA 를 "글" 로 바꾸기 (따옴표 안, 줄 끝 쉼표 유지).
#   Member 순서 = 김지우, 김다빈, 정세은, 남지원, 안서연 (Reflection, Contribution 같은 순서)
# ============================================================

TBA <- "(to be added)"   # 팀원 글을 받기 전 자리 표시

ai_ui <- function() {
  tabPanel("AI",
    h4("Ethics"),
    p("We understand the rules on data and AI use for this project, including following the license and privacy rules",
      "of every dataset we used, understanding all of our code, and knowing that presenting AI output as our own work may be",
      "academic misconduct. We certify that we have followed all of them. Any violation is our responsibility,",
      "and we agree to receive an F in this course if we have not."),
    p("Signed: 김지우, 김다빈, 정세은, 남지원, 안서연"),
    h4("What AI did and what you did"),
    p(class = "text-muted", "A short summary for each tab, for both apps."),
    tableOutput("ai_table"),
    h4("Reflection"),
    tableOutput("ai_reflection"),
    h4("Contribution"),
    tableOutput("ai_contribution")
  )
}

ai_server <- function(input, output, session) {
  # ---- 탭별 표: App / Tab / What AI did / What we did ----
  ai_rows <- data.frame(
    App = c(rep("Shiny", 8), "Streamlit"),
    Tab = c("Home", "PCA: Shoe Search", "PCA: Explain PCA", "PCA: Our Shoes",
            "Data 1", "Data 2", "Insight (Final insight + Toy)", "AI",
            "All pages"),
    `What AI did` = c(
      TBA, TBA, TBA, TBA,
      "Wrote first drafts of the notebooks (sampling, emotion extraction with Mistral-7B on Colab, weekly analysis, and the TF-IDF + logistic regression classifier) and of the Shiny code, and explained each statistical step (comparing with the same weeks of the previous year, odds ratios, Holm correction).",
      TBA,
      "Drafted the screen layout and the Toy code, and turned the 2020 results for each period into a dated checklist.",
      TBA,
      "Built every Streamlit page from our Shiny app, including the script that moves the PCA results to Python and the cart character drawn with plotly shapes."
    ),
    `What we did` = c(
      TBA, TBA, TBA, TBA,
      "Chose the EOT paper (Attri et al., 2025) as our method. Connected a GPU on Colab ourselves, ran every notebook on Colab and on our own PCs, checked that the numbers matched, and analysed the results. Our first conclusion was too obvious, so we set it aside and discussed with the team which direction the analysis should take. Following the professor's feedback, we spent a long time deciding what the takeaway is, what we learned, and how it can be used, within the data and the assignment rules, and decided to build a toy. After seeing that VADER and the LLM missed most negative reviews, we made our own classifier the main measure and checked it against 48 reviews we labelled by hand with a teammate. We were told that VADER and the LLM, although only baselines, took up too much explanation, so we cut them down so users can read the page easily and at a glance.",
      TBA,
      "Thought hard about how to deliver the final message clearly, put it as the headline, and agreed to use icons and button-style UI that can be read at a glance instead of numbers with little meaning. Suggested putting the same elements on Home and Insight so the site begins and ends with the same message. Asked for the Toy to show one first action instead of an alert level, chose the reference date, and checked that every number in the Toy matches the Data 1 results.",
      TBA,
      "Kept to the course rule of pure Python (no HTML or JavaScript) and set the design direction (dark store theme, orange only for text and borders, no flowcharts). Talked together about which design elements would make our team name, Cart To Chart, feel real: a shoe-cabinet motion in Shiny, and in Streamlit scanned barcodes, a receipt-style table of contents and an opening scene that feels like walking into a store. Clicked through every page locally, made the PCA files from the real photos, and deployed both apps."
    ),
    check.names = FALSE)
  output$ai_table <- renderTable(ai_rows, striped = TRUE)

  members <- c("김지우", "김다빈", "정세은", "남지원", "안서연")

  # ---- 각자 소감 (1-2 문단) ----
  output$ai_reflection <- renderTable(data.frame(
    Member = members,
    Reflection = c(
      paste("This project taught me that a result is only useful when someone else can understand it quickly. Our first versions had many charts and long text, and teammates who did not build them got lost. Cutting each screen down to one question, one big answer and one chart made the story clearer than adding more analysis did. I also learned that the most interesting first result is not always true: the idea that panic buying made toilet paper reviews angrier did not hold on the full data, and only after comparing the same weeks of 2019 did the real pattern (hobby goods right away, stockpile goods 1-4 months later) appear.",
            "Using AI changed how I spent my time rather than how much work there was. AI wrote code quickly, but I had to decide what the question was, check that each number matched across the notebooks and both apps, and say no when a draft looked good but did not fit our story. When the LLM and VADER missed most negative reviews, I would not have noticed without our own hand labels. I now see AI as a fast first draft, and the checking and the decisions as my real job.",
            sep = "\n\n"),
      TBA, TBA, TBA, TBA
    )), striped = TRUE)

  # ---- 각자 맡은 일 ----
  output$ai_contribution <- renderTable(data.frame(
    Member = members,
    Contribution = c(
      "Data 1 analysis (review emotion and complaint analysis, classifier), the Insight tab and Toy, the shared design of both apps (Home, layout, dark theme), the whole Streamlit app, deployment of both apps, and team coordination.",
      TBA, TBA, TBA, TBA
    )), striped = TRUE)
}
