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
    App = c(rep("Shiny", 8), rep("Streamlit", 6)),
    Tab = c("Home", "PCA: Shoe Search", "PCA: Explain PCA", "PCA: Our Shoes",
            "Data 1", "Data 2", "Insight (Final insight + Toy)", "AI",
            "Whole app (design and build)", "PCA (Shoe Search, Explain PCA, Our Shoes)", "Data 1", "Data 2", "Insight (Final insight + Toy)", "AI"),
    `What AI did` = c(
      "Drafted the Home layout from our plan (the story banner, the three insight cards shared with the Insight tab, the aisle list and the key terms) and drew the cart logo with shapes.",
      "AI suggested modifications to the existing R Shiny code and assisted with explaining how the code works, debugging errors, and improving the user interface.",
      "Drafted the R code for the new cards and plots, the MathJax formulas for each step, the build scripts that precompute the data, and the experiments for Steps 7 and 8 (model comparison and rotation).",
      "Wrote the code that turns our own phone photos into 64 x 64 grayscale images like the catalogue and searches them, and drafted the shoe-cabinet layout.",
      "Wrote first drafts of the notebooks (sampling, emotion extraction with Mistral-7B on Colab, weekly analysis, and the TF-IDF + logistic regression classifier) and of the Shiny code, and explained each statistical step (comparing with the same weeks of the previous year, odds ratios, Holm correction).",
      "AI suggested data preprocessing and exploratory data analysis (EDA) methods and assisted with refining research questions, exploring analytical approaches, creating visualizations, and writing R Shiny code.",
      "Drafted the screen layout and the Toy code, and turned the 2020 results for each period into a dated checklist.",
      "Turned the four required parts of the assignment into the page layout (Ethics, What AI did and what you did, Reflection, Contribution) and kept the Shiny and Streamlit text identical.",
      "Built every Streamlit page from our Shiny app, including the script that moves the PCA results to Python and the cart character drawn with plotly shapes.",
      "Rewrote the three PCA pages in Python with plotly (shoe pictures, score map, eigenshoes, accuracy charts) and wrote the R script that exports the PCA results and photos to small files, so the app never refits PCA.",
      "Ported the Data 1 charts and the Try it yourself scoring to Python, reading the same CSV files as the Shiny app.",
      "Ported the STL panels, the differencing chart, the ratio chart and the four-indicator tab, using the STL results exported from R.",
      "Ported the final insight and the Toy, and redrew the first-job flowchart with plotly shapes.",
      "Copied the AI tab text from the Shiny app into one Python file so that both apps show the same text."
    ),
    `What we did` = c(
      "Decided that Home should open with our final message and lead visitors through Data 1, Data 2 and Insight in that order. Chose the dark store look with orange only for accents, rewrote the key terms in plain words for first-time viewers, and removed icon rows and flowcharts that made the page busy.",
      "We extended the existing shoe search functionality from Project 2 to help users not only view search results but also understand how PCA is used in the search process and compare search performance. We added visualizations of PC scores and pixel-level contributions, as well as features for comparing accuracy across different numbers of principal components and distance metrics. We also improved usability by organizing the interface into separate functional sections and adjusting image sizes and layouts.",
      "Decided what a first-time viewer needs to understand at each step and in what order, and asked for each explanation to lead with its answer. Sketched the PC score coordinate picture ourselves. Proposed checking \"PC1 is brightness\" with a correlation test and against PC2 to PC6, and proposed the trained models and the rotation test. Checked every interpretation against the actual pictures and numbers, caught the AI's mistakes (wrong tab, flipped arrows, an unfair rotation test), and decided which experiments to keep or put on hold before adding them.",
      "Took photos of our own shoes, named each file by owner and category, and checked that every photo appears correctly in the cabinet. Compared the predicted and true categories to see where real photos fail (for example, sandals read as shoes) and suggested the shoe-cabinet motion so the tab matches our team name.",
      "Chose the EOT paper (Attri et al., 2025) as our method. Connected a GPU on Colab ourselves, ran every notebook on Colab and on our own PCs, checked that the numbers matched, and analysed the results. Our first conclusion was too obvious, so we set it aside and discussed with the team which direction the analysis should take. Following the professor's feedback, we spent a long time deciding what the takeaway is, what we learned, and how it can be used, within the data and the assignment rules, and decided to build a toy. After seeing that VADER and the LLM missed most negative reviews, we made our own classifier the main measure and checked it against 48 reviews we labelled by hand with a teammate. We were told that VADER and the LLM, although only baselines, took up too much explanation, so we cut them down so users can read the page easily and at a glance.",
      "We established the research direction for Data 2 based on the initial research plan from Project 1 and the findings from Data 1. We proposed comparing typical search patterns with search patterns during spike periods to identify the characteristics of product trends. We also developed an integrated analytical framework that connects differences in spike intensity, duration, seasonality, and unusualness across products with the negative review analysis from Data 1 to generate meaningful insights.",
      "Thought hard about how to deliver the final message clearly, put it as the headline, and agreed to use icons and button-style UI that can be read at a glance instead of numbers with little meaning. Suggested putting the same elements on Home and Insight so the site begins and ends with the same message. Asked for the Toy to show one first action instead of an alert level, chose the reference date, and checked that every number in the Toy matches the Data 1 results.",
      "Collected each member's reflection and contribution in their own words, wrote the rows of this table ourselves, and checked that the ethics statement and signatures match the assignment.",
      "Kept to the course rule of pure Python (no HTML or JavaScript) and set the design direction (dark store theme, orange only for text and borders, no flowcharts). Talked together about which design elements would make our team name, Cart To Chart, feel real: a shoe-cabinet motion in Shiny, and in Streamlit scanned barcodes, a receipt-style table of contents and an opening scene that feels like walking into a store. Clicked through every page locally, made the PCA files from the real photos, and deployed both apps.",
      "Ran the export script on the real photos, compared the search results and accuracies with the Shiny app, and kept every chart pure Python.",
      "Compared every number and chart with the Shiny tab, and chose pills and expanders so the same steps read well in Streamlit.",
      "Checked the ratios against the Shiny tab (toilet paper 38x, wipes 43x) and kept the same wording.",
      "Checked that the Toy gives the same first job, dates and checklist as the Shiny app for the same inputs.",
      "Checked that both apps show the same ethics statement, signatures, reflections and contributions."
    ),
    check.names = FALSE)
  output$ai_table <- renderTable(ai_rows, striped = TRUE)

  members <- c("김지우", "김다빈", "정세은", "남지원", "안서연")

  # ---- 각자 소감 (1-2 문단) ----
  output$ai_reflection <- renderTable(data.frame(
    Member = members,
    Reflection = c(
      paste("The biggest lesson of this project was that a result only counts when someone else can understand it quickly. Our first versions had many charts and long paragraphs, and teammates who had not built them got lost. Rebuilding each screen around one question, one big answer and one chart did more for the story than any extra analysis, and feedback from first-time viewers (where the glossary was, why two charts had different axes) showed me how much I had taken for granted. I also learned that the most exciting first result is not always true. The pilot finding that panic buying made toilet paper reviews angrier did not hold on the full data, and the real pattern (hobby goods get complaints about the product right away, stockpile goods about buying it one to four months later) only appeared when I compared each week with the same week a year earlier.",
            "Working with AI changed how I spent my time rather than how much work there was. AI wrote code and drafts quickly, but I had to decide what the question was, check that every number matched across the notebooks and both apps, and say no when a draft looked good but did not fit our story. When the LLM and VADER missed most negative reviews, I only noticed because we had labelled reviews by hand, and that is why I trained our own classifier. Leading the team also taught me that dividing work is easy but connecting it is hard. I now see the checking, the decisions and keeping five people's parts in one story as my real job.",
            sep = "\n\n"),
      "Through this project, I learned that meaningful data analysis requires not only technical skills but also clear research questions and appropriate data preprocessing. In particular, I realized that the way data is processed and structured can significantly influence analytical results. I also learned that while AI can improve analytical efficiency, its suggestions should be critically evaluated based on the research objectives. Working on three consecutive projects taught me the importance of maintaining a consistent research direction and connecting findings across different datasets. Moving forward, I would like to develop my ability to discover meaningful insights from data and communicate them effectively to users.",
      "Through this project, I realized that data analysis is not simply about confirming existing hypotheses but also about discovering unexpected insights from data. Normally, I mainly approached data analysis by formulating hypotheses and testing them. However, this project taught me the importance of discovering new questions through data exploration and refining the direction of analysis accordingly. AI helped me explore analytical approaches and implement new features, but its suggestions did not always fit the existing code structure or the purpose of our analysis. This taught me the importance of independently evaluating AI-generated suggestions and verifying their suitability for the project.\n\nI also learned that connecting findings from different datasets around a clear research question is more effective in generating meaningful insights than conducting multiple analyses independently. Moving forward, I want to go beyond simply presenting analytical results and focus on developing a compelling story that resonates with users, clearly communicates why the analysis matters, and demonstrates how its findings can be applied in real-world situations.",
      paste(
            paste(
              "This project reminded me that the purpose of data analysis is, in the end, to gain insight. When we choose data and run analyses to fit a particular technique, it is easy to lose sight of what we actually learned. I also realized that an insight should not stop at answering my own curiosity. It should also answer what we can actually do with the result. From now on, before choosing a research topic, I want to think first about why the research is needed and how it can contribute to society.",
              "If I continue this analysis, I would like to study time-series analysis first and then look into the following three questions.",
              "Demand recovery after stockpiling: How much did sales of stockpiled products drop after the spike, and how many weeks did they take to return to normal? Knowing this period would help companies avoid over-expanding production and help the government decide when to wind down supply measures.",
              "Demand spikes and prices: When do prices start to rise after demand surges? In 2020, the Korean government banned the hoarding of face masks and limited how many each person could buy. Had the timing of the price response been known in advance, such measures could have been introduced earlier.",
              "Purchase differences by income: Did the timing and amount of essential purchases differ by income? If lower-income households bought later and less, this would provide evidence for deciding whom to support first in a similar crisis."),
            paste(
              "To see when purchases rose after search spikes, I ran a Poisson regression analysis, but after the feedback in our in-person class, Data 2 shifted to time-series analysis. Since I have not yet learned time series, I could not take on a concrete part of that analysis, which I regret.",
              "AI suggested several methods, but deciding which one to use was up to me. So at each step I first checked the pros and cons of each method and chose one at a time, and I asked for another explanation whenever something was unclear. As a result, I can explain in my own words why I chose the final method."),
            sep = "\n\n"),
      "This project taught me that explaining a method is harder than running it. PCA took a few lines of code, but making a score or an eigenshoe clear to a first-time viewer took most of my time. I also learned to test an interpretation before writing it down. \"PC1 is brightness\" looked obvious, but the correlation tests showed that PC1 carries almost all of the brightness without being only brightness.\n\nAI drafted the code, formulas and experiments quickly, but it also made mistakes I had to catch. It edited the wrong tab, flipped the arrows in one figure, and first ran an unfair rotation test. Each fix came from checking the result against the data, so I now treat AI output as a draft that I must verify and understand."
    )), striped = TRUE)

  # ---- 각자 맡은 일 ----
  output$ai_contribution <- renderTable(data.frame(
    Member = members,
    Contribution = c(
      paste("Data 1 analysis: I took over Data 1 and built the review analysis on Jiwon's plan of comparing each product's spring 2020 search spike with the same weeks one year earlier. In notebooks 09-13 I first used an LLM (Mistral-7B, on Colab) and a word dictionary (VADER), then trained our own classifier (TF-IDF + logistic regression on 2018 star ratings, 73,550 word features for 51,680 reviews, so p > n). I checked it against 48 hand-labelled reviews (F1 0.84, against 0.56 for VADER and 0.55 for the LLM) and applied it to 553,604 reviews from 2018 to 2021. I then tested the changes against blankets and cups with logistic regression and a Holm correction over 24 tests, rechecked the pattern in winter 2020, and counted what the complaints were about. Ideas that did not survive the full data, such as angrier toilet paper reviews, were dropped.",
            "Data 1 and Insight tabs: I designed the Data 1 tab in both apps, with a guessing quiz, an Overview with one answer and two matched charts, a five-step analysis with Previous/Next buttons, and Try it yourself, which scores any review with our exported model and shows its emotions and predicted stars. I also made the Insight tab, which joins Data 1 and Data 2 into one message (a search spike is an early warning), and the Toy that turns it into a dated checklist for a product.",
            "Shared design and Streamlit: I set the look of both apps (dark store theme, orange accents, one question per screen) and wrote the shared Shiny components, Home, the Terms tab and the help notes for every chart and formula. I built the whole Streamlit app in pure Python with the same content, and exported the PCA results from R so that it loads quickly.",
            "Team and delivery: I divided the roles, set the schedule, collected feedback from teammates and first-time viewers and applied it to both apps, checked that the numbers matched across the notebooks and both apps, wrote the AI tab, and deployed both apps.",
            sep = "\n\n"),
      "In Project 1, I reviewed related research, organized research hypotheses, wrote and compiled the presentation script, and was responsible for video recording and editing. I also served as the project manager (PM), overseeing the overall presentation and video production process. In Project 2, I was responsible for developing the AI tab. In Project 3, I formulated research questions and designed the exploratory data analysis (EDA) framework for Data 2. I was also responsible for handling high-dimensional data by preprocessing Google Trends data into a time-series format for the comparative analysis of product search patterns.",
      "Enhancement of the PCA-based Shoe Search tab (visualization of PC scores and pixel-level contributions, accuracy comparison across different numbers of principal components and distance metrics), and Data 2 analysis (formulation of research questions, EDA design, and comparative analysis of product search patterns).",
      paste(
            "I set the project's storyline by defining the theme \"search spike → purchase → review\" and three questions: when it comes, whether reviews get worse, and whether this differs by product type. When the analysis leaned too far toward technique or went into too much detail, I steered it back to the original questions and oversaw the overall flow.",
            "Two criteria I set in the Project 2 review analysis became the basis for Project 3. The method of comparing spike periods with \"the same weeks one year earlier\" is used directly in the 2019 vs 2020 graphs in Data 1. The idea of dividing products along two axes, \"shock size × seasonality,\" led to the stockpile, hobby and steady product groups, the intensity and seasonality indicators in Data 2, and the STL decomposition, and it became the frame for the project's overall storyline.",
            "In Project 3, I summarized the limitations of the Project 2 analysis (the rising trend in the 1-star share and classifications that changed with the threshold) and planned how Data 1 could address them. Jiwoo built on this plan, added methods, and completed Data 1. For Data 2, I proposed classifying search spikes as a \"never-seen-before level\" or a \"familiar size,\" and I combined Seeun's and Dabin's ideas into a plan for Data 2 and Insight.",
            "I found that the baking pan and blanket keywords were mixed in the search data and that the weeks were shifted by one, and I reported both issues to the team.",
            "In class and in the final review, I checked the app's structure from the point of view of a first-time user and suggested how to reorganize it. I pointed out that the research flow was hard to grasp at a glance, that the glossary was hard to find at the bottom of Home, and that the two Overview graphs were hard to compare because their y-axis ranges differed. This feedback was quickly reflected in a three-line Why, How and What summary on Home, a separate Terms tab, matched graph axes, and a \"why this graph\" note for each graph.",
            sep = "\n\n"),
      "Explain PCA tab: made every step readable for a first-time viewer with graph notes, math cards, the PC score picture, the PC1 brightness tests and per-category accuracy. Added Step 7 (limits of the distance search and a model comparison) and Step 8 (rotated shoes), rewrote the Home key terms, and wrote the build scripts that precompute their data."
    )), striped = TRUE)
}
