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
    p("Signed: 김지우, 김다빈, 정세은, 남지원, 안서연"),
    h4("What AI did and what we did"),
    tableOutput("ai_table"),
    h4("Reflection"),
    tableOutput("ai_reflection")
  )
}

ai_server <- function(input, output, session) {
  output$ai_table <- renderTable(data.frame(
    Tab           = c("Shoe Search", "Explain PCA", "Our Shoes", "Data 1"),
    `What AI did` = c(
      "I mostly use Python, so when I started working on Shoe Search, I wasn’t sure how to connect the photo input to the results in Shiny. AI gave me a first draft to work from. What helped most was being able to ask specific questions as I read it, like which parts of the code run again when someone picks a different photo or changes K. Once I understood that, it was easier to fit the code into our team’s app.",
      "Helped write first draft of the code for Steps 2-6 and the K-accuaracy plot, and explained Shiny and R functions I didn't know (reactive inputs, req(), image() orientation, zlim).",
      "Helped write a first draft of some code parts and explained Shiny functions I didn’t know.",
      "Suggested candidate findings from weekly_reviews.csv and calculated the numbers, explained dplyr and Shiny functions (filter, group_by, summarise, reactive, renderTable) step by step, drafted the “Why it matters” and “Next analysis” sentences, and helped me fix errors in GitHub Desktop and RStudio."
    ),
    `What we did` = c(
      "Adapted the Shoe Search code to work with our team’s `app.R` and shared functions, added an option to switch between two distance metrics, and ran the app in RStudio to check that the search results updated when we changed the photo, K, or distance metric.",
      "Checked the structure of pca.rds so the code fit our data, ran the app after every step to check that each plot changed with the photo and K, and committed and pushed the finished tab.",
      "Planned the tab layout, collected and renamed the 15 team photos, tested all photos (7 of 15 correct) and checked why some were wrong, and deployed the app to shinyapps.",
      "Chose the review data over purchase data because weekly purchase counts were too small, linked the three findings to our Project 1 RQ1 to RQ3, typed and ran every calculation in the Console and checked the results against our Project 1 slides (2.99x, 2.63x, 1.62x), moved the code into tab_data1.R one finding at a time with widgets, and committed and pushed the tab."
    ),
    check.names = FALSE))
  output$ai_reflection <- renderTable(data.frame(
    Member     = c("김지우", "김다빈", "정세은", "남지원", "안서연"),
    Reflection = c(
      "Building the Our Shoes tab taught me more than I expected. Collecting and renaming 15 photos from our team seemed simple, but it took careful work to keep the file names and categories consistent so the app could read them. When I tested the photos, only 7 of 15 were predicted correctly, and all of my white shoes were predicted as Slippers. Looking at them one by one, I realized the model depends heavily on brightness and shape in the grayscale image, so a bright shoe on a plain background can look very different from the training photos. This made me understand that PCA does not \"see\" a shoe the way people do, and that how a photo is taken matters as much as the model itself. Deploying the app to shinyapps was also a new experience, and I learned to check that every file and package works outside my own computer.",
      
      "I was responsible for the AI tab, where I organized our team members' AI usage records and reflections. At first, I was unfamiliar with GitHub Desktop and RStudio, so I used AI to understand how to download the project, organize the data files, and run the Shiny app. I learned that even small mistakes in file locations or code can prevent the app from working properly.\n\nWhile working on the AI tab, I realized that combining everyone's work requires more attention than I expected. I had to make sure each member's response was placed in the correct section and that the original ethics statement remained unchanged. AI helped me understand the code and organize the information, but I still needed to check the results myself. This experience taught me that AI is useful for learning unfamiliar tools, but understanding and verifying the final work is my own responsibility.",
      
      "I was responsible for the Shoe Search tab, where users can find similar shoes by selecting a catalogue ID, choosing a practice photo, or uploading their own image. I displayed the selected photo, the average shoe image, and the image reconstructed using K principal components side by side so users could compare them directly.\n\nWhen the app failed to read a file, I compared the path in the code with the file’s actual location. That was when I uderstood how R finds files: it resolves relative paths from the working directory. I also learned to check whether the input data loaded before looking for errors in the search code.",
      
      "I used AI to learn how to turn our Project 1 data into findings that only use descriptive statistics, and to get unstuck when R or GitHub gave me errors I did not understand. Early on, AI wrote the whole tab in one go before I had asked for it. I realized I could not explain that code in the Q&A, so I deleted it and rebuilt the tab myself, starting from head() in the Console and adding filter, group_by and summarise one step at a time. Typing each line myself helped me see why we used the median for the baseline and why the surge period is compared with the same weeks 52 weeks earlier.",
      
      "I used AI mainly to get a starting point for each step and to understand Shiny functions faster. I first checked what was inside our PCA file and gave that to the AI, so the code matched our data. AI could not run R or see our app, so it could not tell whether its code worked. Running the app after every step and checking each plot was my job. Building the tab one step at a time made it easy to find out where something went wrong.\n\nThe most useful part was asking AI to explain the code line by line after it was finished. Writing code that runs is different from being able to explain it. Some details, like why zlim must be centred at 0 or why accuracy drops when K gets too large, only made sense once I explained them in my own words. I learned that AI saves time on syntax, but I am still responsible for understanding what the code does and why."
    )))
}
