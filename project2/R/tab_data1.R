# ============================================================
# tab_data1.R  (담당: D 남지원)  - Data 1 탭
# input/output ID는 모두 data1_ 로 시작
# ============================================================

library(dplyr)
library(ggplot2)

# 데이터 읽기 (앱을 켤 때 한 번만)
data1_reviews <- read.csv("data/weekly_reviews.csv")
data1_reviews$week <- as.Date(data1_reviews$week)


# ---------------- 화면 (UI) ----------------
data1_ui <- function() {
  tabPanel("Data 1",
           tabsetPanel(
             
             # 발견 1 <- RQ1
             tabPanel("Surge timing (RQ1)",
                      sidebarLayout(
                        sidebarPanel(
                          dateRangeInput("data1_f1_base", "Baseline weeks (normal level)",
                                         start = "2020-02-02", end = "2020-02-23"),
                          dateRangeInput("data1_f1_period", "Weeks to search for a surge",
                                         start = "2020-03-01", end = "2020-08-30"),
                          sliderInput("data1_f1_cut", "Surge if reviews are at least (x baseline)",
                                      min = 1.1, max = 2, value = 1.3, step = 0.05)
                        ),
                        mainPanel(
                          h4("Question"),
                          p("When COVID-19 hit in 2020, when did weekly reviews start to surge,",
                            "when did they peak, and how many weeks did the surge last?"),
                          h4("Result in numbers"),
                          h5("Surge start and length"),
                          tableOutput("data1_f1_surge"),
                          h5("Peak week"),
                          tableOutput("data1_f1_peak"),
                          plotOutput("data1_f1_plot"),
                          h4("Why it matters"),
                          p("Only toilet paper and wipes surged (1.42x and 1.49x their February level), both peaking in the week of 8 March 2020.",
                            "The other four products stayed below their February level, so the surge was product-specific, not a general rise in Amazon reviews."),
                          h4("How it helps our next analysis"),
                          p("RQ1 asks how many weeks pass between a search spike and a purchase rise.",
                            "If we find the onset week the same way in Google Trends and in purchases,",
                            "we can line up the three onset weeks and read the search -> purchase -> review lag directly.")
                        )
                      )
             ),
             
             # 발견 2 <- RQ2
             tabPanel("Ratings in the surge (RQ2)",
                      sidebarLayout(
                        sidebarPanel(
                          dateRangeInput("data1_f2_period", "Surge weeks",
                                         start = "2020-03-08", end = "2020-03-29"),
                          helpText("Compared with the same weeks 52 weeks earlier.")
                        ),
                        mainPanel(
                          h4("Question"),
                          p("During the COVID-19 surge, how much did the 1-star share change",
                            "compared with the same weeks a year earlier?"),
                          h4("Result in numbers"),
                          tableOutput("data1_f2_table"),
                          plotOutput("data1_f2_plot"),
                          h4("Why it matters"),
                          p("Toilet paper's 1-star share rose by 5.9%p (11.8% -> 17.6%). The three products whose reviews grew most rose by 3.3-5.9%p,",
                            "while the other three rose by only 1.1-1.6%p. This matches our RQ2 expectation that ratings fall in surge periods,",
                            "but it is an association during COVID-19, not proof of a cause."),
                          h4("How it helps our next analysis"),
                          p("For the emotion analysis in RQ2 (EOT-DETECT), we can sample reviews from the weeks where the 1-star share rose most",
                            "(toilet paper, mid-March to mid-April 2020) to find what customers complained about: price, stock-outs or quality.")
                        )
                      )
             ),
             
             # 발견 3 <- RQ3
             tabPanel("Shock vs seasonal (RQ3)",
                      sidebarLayout(
                        sidebarPanel(
                          sliderInput("data1_f3_cut", "Shock-driven if reviews grew at least (x times)",
                                      min = 1, max = 3, value = 1.5, step = 0.1),
                          sliderInput("data1_f3_years", "Years for seasonality",
                                      min = 2018, max = 2022, value = c(2018, 2021), sep = ""),
                          helpText("Shock size uses the surge weeks chosen in the RQ2 tab.",
                                   "Seasonality = median weekly reviews in Dec-Jan / median in Jun-Sep.")
                        ),
                        mainPanel(
                          h4("Question"),
                          p("If we split products on two axes (shock size and seasonality),",
                            "which group does each product fall into, and does the 1-star change differ by group?"),
                          h4("Result in numbers"),
                          tableOutput("data1_f3_table"),
                          h5("Group summary"),
                          tableOutput("data1_f3_group"),
                          plotOutput("data1_f3_plot"),
                          h4("Why it matters"),
                          p("With the 1.5x cut-off, wipes, toilet paper and puzzles are shock-driven, and their 1-star share rose by 4.6%p on average,",
                            "against 1.4%p for the seasonal group. Puzzles are high on both axes (1.62x shock, 1.86x seasonality),",
                            "so they move to the seasonal group if the cut-off is 1.7."),
                          h4("How it helps our next analysis"),
                          p("RQ3 compares negative emotion between the two groups. We should check that the result still holds",
                            "with puzzles moved to the other group or left out, and keep using year-over-year values in RQ1",
                            "because seasonality is this large.")
                        )
                      )
             )
             
           )
  )
}


# ---------------- 계산 (server) ----------------
data1_server <- function(input, output, session) {
  
  # 발견 2: Console에서 만든 covid, before, both, result와 같은 계산
  data1_f2_data <- reactive({
    start <- input$data1_f2_period[1]
    end   <- input$data1_f2_period[2]
    
    covid <- data1_reviews %>%
      filter(week >= start, week <= end) %>%
      group_by(product_type) %>%
      summarise(reviews_now = sum(review_count),
                star1_now   = mean(share_1star))
    
    before <- data1_reviews %>%
      filter(week >= start - 364, week <= end - 364) %>%   # 52주(364일) 전
      group_by(product_type) %>%
      summarise(reviews_before = sum(review_count),
                star1_before   = mean(share_1star))
    
    left_join(before, covid, by = "product_type") %>%
      mutate(ratio  = reviews_now / reviews_before,
             change = (star1_now - star1_before) * 100) %>%
      arrange(desc(change))
  })
  
  output$data1_f2_table <- renderTable({
    data1_f2_data()
  })
  
  output$data1_f2_plot <- renderPlot({
    ggplot(data1_f2_data(), aes(x = change, y = reorder(product_type, change))) +
      geom_col(fill = "#B57A23") +
      labs(x = "Change in 1-star share (%p)", y = NULL) +
      theme_minimal(base_size = 14)
  })
  
  # 발견 3: Console에서 만든 peak, off, season, f3와 같은 계산
  data1_f3_data <- reactive({
    in_years <- data1_reviews %>%
      mutate(year  = as.numeric(format(week, "%Y")),
             month = as.numeric(format(week, "%m"))) %>%
      filter(year >= input$data1_f3_years[1], year <= input$data1_f3_years[2])
    
    peak <- in_years %>%
      filter(month %in% c(12, 1)) %>%
      group_by(product_type) %>%
      summarise(peak_median = median(review_count))
    
    off <- in_years %>%
      filter(month %in% 6:9) %>%
      group_by(product_type) %>%
      summarise(off_median = median(review_count))
    
    season <- left_join(peak, off, by = "product_type") %>%
      mutate(seasonality = peak_median / off_median)
    
    left_join(data1_f2_data(), season, by = "product_type") %>%   # 발견 2의 ratio, change를 가져옴
      mutate(group = ifelse(ratio >= input$data1_f3_cut, "Shock-driven", "Seasonal")) %>%
      select(product_type, ratio, seasonality, group, change) %>%
      arrange(desc(ratio))
  })
  
  output$data1_f3_table <- renderTable({
    data1_f3_data()
  })
  
  output$data1_f3_group <- renderTable({
    data1_f3_data() %>%
      group_by(group) %>%
      summarise(products    = n(),
                mean_ratio  = mean(ratio),
                mean_change = mean(change))
  })
  
  output$data1_f3_plot <- renderPlot({
    ggplot(data1_f3_data(), aes(x = seasonality, y = ratio, color = group)) +
      geom_hline(yintercept = input$data1_f3_cut, linetype = "dashed") +
      geom_point(size = 4) +
      geom_text(aes(label = product_type), vjust = -1, size = 3.5, show.legend = FALSE) +
      labs(x = "Seasonality (Dec-Jan / Jun-Sep)", y = "Shock size (reviews, x times)", color = NULL) +
      theme_minimal(base_size = 14)
  })
  
  # 발견 1: Console에서 만든 base, idx, surge, peak와 같은 계산
  data1_f1_index <- reactive({
    base <- data1_reviews %>%
      filter(week >= input$data1_f1_base[1], week <= input$data1_f1_base[2]) %>%
      group_by(product_type) %>%
      summarise(baseline = median(review_count))
    
    data1_reviews %>%
      filter(week >= input$data1_f1_period[1], week <= input$data1_f1_period[2]) %>%
      left_join(base, by = "product_type") %>%
      mutate(index = review_count / baseline)
  })
  
  output$data1_f1_surge <- renderTable({
    data1_f1_index() %>%
      filter(index >= input$data1_f1_cut) %>%
      group_by(product_type) %>%
      summarise(onset = format(min(week)),
                weeks_surge = n())
  })
  
  output$data1_f1_peak <- renderTable({
    data1_f1_index() %>%
      group_by(product_type) %>%
      filter(index == max(index)) %>%
      ungroup() %>%
      select(product_type, peak_week = week, peak_index = index) %>%
      mutate(peak_week = format(peak_week)) %>%
      arrange(desc(peak_index))
  })
  
  output$data1_f1_plot <- renderPlot({
    ggplot(data1_f1_index(), aes(x = week, y = index, color = product_type)) +
      geom_line(linewidth = 1) +
      geom_hline(yintercept = input$data1_f1_cut, linetype = "dashed") +
      labs(x = NULL, y = "Weekly reviews / baseline", color = NULL) +
      theme_minimal(base_size = 14)
  })
}
