# ============================================================
# ai_text.py  (AI 페이지 글. Shiny R/tab_ai.R 과 같은 내용, 글자 그대로)
# 과제 순서 그대로 4칸: Ethics -> What AI did and what you did -> Reflection -> Contribution
# 두 앱의 글을 바꿀 때는 이 파일과 tab_ai.R 을 같이 고치기
# 팀원 글은 받는 대로 TBA 자리에 넣기
# ============================================================

TBA = "(to be added)"   # 팀원 글을 받기 전 자리 표시

ETHICS = "We understand the rules on data and AI use for this project, including following the license and privacy rules of every dataset we used, understanding all of our code, and knowing that presenting AI output as our own work may be academic misconduct. We certify that we have followed all of them. Any violation is our responsibility, and we agree to receive an F in this course if we have not."

SIGNED = "Signed: 김지우, 김다빈, 정세은, 남지원, 안서연"


AI_TABLE = {
  "App": [
    "Shiny",
    "Shiny",
    "Shiny",
    "Shiny",
    "Shiny",
    "Shiny",
    "Shiny",
    "Shiny",
    "Streamlit",
  ],
  "Tab": [
    "Home",
    "PCA: Shoe Search",
    "PCA: Explain PCA",
    "PCA: Our Shoes",
    "Data 1",
    "Data 2",
    "Insight (Final insight + Toy)",
    "AI",
    "All pages",
  ],
  "What AI did": [
    TBA,
    TBA,
    TBA,
    TBA,
    "Wrote first drafts of the notebooks (sampling, emotion extraction with Mistral-7B on Colab, weekly analysis, and the TF-IDF + logistic regression classifier) and of the Shiny code, and explained each statistical step (comparing with the same weeks of the previous year, odds ratios, Holm correction).",
    TBA,
    "Drafted the screen layout and the Toy code, and turned the 2020 results for each period into a dated checklist.",
    TBA,
    "Built every Streamlit page from our Shiny app, including the script that moves the PCA results to Python and the cart character drawn with plotly shapes.",
  ],
  "What we did": [
    TBA,
    TBA,
    TBA,
    TBA,
    "Chose the EOT paper (Attri et al., 2025) as our method. Connected a GPU on Colab ourselves, ran every notebook on Colab and on our own PCs, checked that the numbers matched, and analysed the results. Our first conclusion was too obvious, so we set it aside and discussed with the team which direction the analysis should take. Following the professor's feedback, we spent a long time deciding what the takeaway is, what we learned, and how it can be used, within the data and the assignment rules, and decided to build a toy. After seeing that VADER and the LLM missed most negative reviews, we made our own classifier the main measure and checked it against 48 reviews we labelled by hand with a teammate. We were told that VADER and the LLM, although only baselines, took up too much explanation, so we cut them down so users can read the page easily and at a glance.",
    TBA,
    "Thought hard about how to deliver the final message clearly, put it as the headline, and agreed to use icons and button-style UI that can be read at a glance instead of numbers with little meaning. Suggested putting the same elements on Home and Insight so the site begins and ends with the same message. Asked for the Toy to show one first action instead of an alert level, chose the reference date, and checked that every number in the Toy matches the Data 1 results.",
    TBA,
    "Kept to the course rule of pure Python (no HTML or JavaScript) and set the design direction (dark store theme, orange only for text and borders, no flowcharts). Talked together about which design elements would make our team name, Cart To Chart, feel real: a shoe-cabinet motion in Shiny, and in Streamlit scanned barcodes, a receipt-style table of contents and an opening scene that feels like walking into a store. Clicked through every page locally, made the PCA files from the real photos, and deployed both apps.",
  ],
}

REFLECTION = {
  "Member": [
    "<ea><b9><80><ec><a7><80><ec><9a><b0>",
    "<ea><b9><80><eb><8b><a4><eb><b9><88>",
    "<ec><a0><95><ec><84><b8><ec><9d><80>",
    "<eb><82><a8><ec><a7><80><ec><9b><90>",
    "<ec><95><88><ec><84><9c><ec><97><b0>",
  ],
  "Reflection": [
    "This project taught me that a result is only useful when someone else can understand it quickly. Our first versions had many charts and long text, and teammates who did not build them got lost. Cutting each screen down to one question, one big answer and one chart made the story clearer than adding more analysis did. I also learned that the most interesting first result is not always true: the idea that panic buying made toilet paper reviews angrier did not hold on the full data, and only after comparing the same weeks of 2019 did the real pattern (hobby goods right away, stockpile goods 1-4 months later) appear.\n\nUsing AI changed how I spent my time rather than how much work there was. AI wrote code quickly, but I had to decide what the question was, check that each number matched across the notebooks and both apps, and say no when a draft looked good but did not fit our story. When the LLM and VADER missed most negative reviews, I would not have noticed without our own hand labels. I now see AI as a fast first draft, and the checking and the decisions as my real job.",
    TBA,
    TBA,
    TBA,
    TBA,
  ],
}

CONTRIBUTION = {
  "Member": [
    "<ea><b9><80><ec><a7><80><ec><9a><b0>",
    "<ea><b9><80><eb><8b><a4><eb><b9><88>",
    "<ec><a0><95><ec><84><b8><ec><9d><80>",
    "<eb><82><a8><ec><a7><80><ec><9b><90>",
    "<ec><95><88><ec><84><9c><ec><97><b0>",
  ],
  "Contribution": [
    "Data 1 analysis (review emotion and complaint analysis, classifier), the Insight tab and Toy, the shared design of both apps (Home, layout, dark theme), the whole Streamlit app, deployment of both apps, and team coordination.",
    TBA,
    TBA,
    TBA,
    TBA,
  ],
}
