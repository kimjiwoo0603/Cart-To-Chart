# ============================================================
# tab_data1.R  (담당: 김지우)  - Data 1 탭: 리뷰 텍스트 감정·불만 분석
# ------------------------------------------------------------
# 질문: 구글 검색이 갑자기 몰린 품목은 리뷰에서 불만이 늘었나? 언제, 무엇에?
# 데이터: Amazon Reviews 2023 (6개 품목, 2018-07 ~ 2021-12, 리뷰 553,604건)
#         + 서연님 Google Trends 검색 급증 구간 (spikes.csv)
# 계산은 notebooks/11~13 에서 미리 끝내고, 앱은 결과 CSV만 읽는다 (빠름).
#   11: LLM(Mistral-7B) 감정·원인 추출 1,200건
#   12: VADER 감성 사전, 급증 구간 리뷰 21,666건
#   13: 별점으로 학습한 부정 글 분류기, 리뷰 553,604건 (주 측정기)
# input/output ID는 모두 data1_ 로 시작
# 화면 구성 (밑줄 탭 4개):
#   Your guess / Overview / Our analysis (6단계, 왼쪽 목록 + Previous/Next) / Try it yourself / Plan for a spike
#   Your guess, Try it yourself, Plan for a spike = 사용자 참여형 (맞혀 보기, 리뷰 써 보기, 대비 계획 만들어 보기)
# ============================================================

library(dplyr)
library(ggplot2)

# ---- 0. 데이터 읽기 (앱을 켤 때 한 번만) ----------------------
d1_read <- function(f) read.csv(file.path("data", f), encoding = "UTF-8")

d1_weekly   <- d1_read("eot_weekly.csv")             # 품목 x 주: 부정 글 비율 (4주 이동)
d1_windows  <- d1_read("eot_windows.csv")            # 품목별 봄 검색 급증 4주
d1_phases   <- d1_read("eot_phases.csv")             # 급증 전·중·후 구간별 비교
d1_reg      <- d1_read("eot_phase_regression.csv")   # 구간별 회귀 오즈비
d1_winter   <- d1_read("eot_winter.csv")             # 2020년 겨울 재확인
d1_content  <- d1_read("eot_post_content.csv")       # 급증 후 5~16주 리뷰 내용
d1_complain <- d1_read("eot_complaints.csv")         # 급증 4주 불만 유형 (12번)
d1_quotes   <- d1_read("eot_vader_quotes.csv")       # 실제 리뷰 인용문
d1_perf     <- d1_read("eot_clf_perf.csv")           # 측정기 성능
d1_words    <- d1_read("eot_clf_words.csv")          # 분류기가 고른 단어
d1_llm      <- d1_read("eot_rates.csv")              # LLM 감정 비율 (11번)
d1_model    <- d1_read("eot_clf_model.csv")          # 분류기 전체: 단어 73,550개의 idf, 계수 (+ 첫 줄 절편)
d1_star_perf <- d1_read("eot_star_perf.csv")        # 별점 예측 성능 (시험 20%)
d1_star_mae    <- round(d1_star_perf$value[d1_star_perf$metric == "star_mae"], 2)
d1_star_within <- round(100 * d1_star_perf$value[d1_star_perf$metric == "star_within1"])
d1_nrc      <- d1_read("eot_nrc_emotion.csv")        # NRC 감정 사전 (Mohammad & Turney): 단어 4,463개 x Plutchik 8감정

# 이름표: 코드 이름 -> 화면 이름
d1_names <- c(TOILET_PAPER = "Toilet paper", SURFACE_CLEANING_WIPE = "Wipes",
              PUZZLES = "Puzzles", BAKING_PAN = "Baking pan",
              BLANKET = "Blanket", DRINKING_CUP = "Cup")
d1_group <- c(TOILET_PAPER = "Stockpile", SURFACE_CLEANING_WIPE = "Stockpile",
              PUZZLES = "Stay-home hobby", BAKING_PAN = "Stay-home hobby",
              BLANKET = "Steady", DRINKING_CUP = "Steady")
# 선택 상자용: 화면 이름 = 코드 이름
d1_choices <- setNames(names(d1_names), paste0(d1_names, "  (", d1_group, ")"))

# 주별 데이터 정리: 날짜, 연도, 그 해의 몇 번째 날(2019년과 2020년을 같은 x축에 겹치기 위해)
d1_weekly <- d1_weekly |>
  mutate(week = as.Date(week),
         year = format(week, "%Y"),
         day  = as.numeric(format(week, "%j")))
d1_windows <- d1_windows |>
  mutate(spike_start = as.Date(spike_start), spike_end = as.Date(spike_end))

# ---- 직접 쓴 리뷰 점수 매기기 (Try it yourself) ----------------
# 노트북 13 의 TF-IDF + 로지스틱 회귀를 R 로 그대로 계산 (sklearn 결과와 소수점 4자리까지 같음 확인)
#   1) 소문자로 바꾸고 두 글자 이상 단어로 자르기 (sklearn 기본 규칙과 같음)
#   2) 한 단어 + 붙어 있는 두 단어 묶음
#   3) 학습 때 본 단어만 남기고 TF-IDF = (1 + log 횟수) x idf, 길이 1로 맞추기
#   4) 부정 확률 = 1 / (1 + exp(-(절편 + 합(TF-IDF x 계수))))
#   5) 예상 별점 = 절편 + 합(TF-IDF x 별점 계수)  (같은 단어로 학습한 릿지 회귀, 1~5로 자름)
# 반환: 부정일 확률 p, 예상 별점 star, 단어별 기여(TF-IDF x 계수, +면 부정 쪽, -면 긍정 쪽)
d1_intercept      <- d1_model$coef[1]
d1_intercept_star <- d1_model$coef_star[1]
d1_model          <- d1_model[-1, ]
d1_score <- function(text) {
  low   <- tolower(text)
  tok   <- regmatches(low, gregexpr("\\b\\w\\w+\\b", low, perl = TRUE))[[1]]
  grams <- c(tok, if (length(tok) > 1) paste(head(tok, -1), tail(tok, -1)))
  tf    <- table(grams)
  hit   <- d1_model[d1_model$term %in% names(tf), ]
  if (nrow(hit) == 0) return(list(p = plogis(d1_intercept), star = d1_intercept_star, words = hit))
  w <- (1 + log(as.numeric(tf[hit$term]))) * hit$idf
  w <- w / sqrt(sum(w^2))
  hit$contrib <- w * hit$coef
  list(p = plogis(d1_intercept + sum(hit$contrib)),
       star = min(5, max(1, d1_intercept_star + sum(w * hit$coef_star))),
       words = hit[order(-abs(hit$contrib)), ])
}

# ---- 직접 쓴 리뷰의 감정 (NRC 감정 사전) -----------------------
# 사전에서 단어를 찾아 감정별로 센다 (Plutchik 8감정 + 긍정/부정 단어)
# 간단한 부정어 처리: not, never, don't 등 바로 뒤 1~2단어는 세지 않음 ("not happy" -> joy 로 안 셈)
# 반환: emotions(8감정 표), pos/neg(긍정·부정 단어), negated(부정어 때문에 뺀 단어)
d1_emotion_order <- c("anger", "disgust", "fear", "sadness", "surprise", "anticipation", "trust", "joy")
d1_negators <- c("not", "no", "never", "don't", "dont", "didn't", "doesn't", "isn't", "wasn't",
                 "won't", "can't", "cannot", "aren't", "weren't", "hardly")
d1_emotions <- function(text) {
  low <- tolower(text)
  tok <- regmatches(low, gregexpr("[a-z']+", low))[[1]]
  # 앞 1~2단어 안에 부정어가 있으면 TRUE
  negated <- sapply(seq_along(tok), function(i) any(tok[max(1, i - 2):max(1, i - 1)] %in% d1_negators) && i > 1)
  hit  <- d1_nrc[d1_nrc$word %in% tok[!negated], ]
  skip <- intersect(tok[negated], d1_nrc$word)
  list(emotions = data.frame(
         emotion = factor(d1_emotion_order, levels = rev(d1_emotion_order)),
         n = sapply(d1_emotion_order, function(e) sum(hit$emotion == e)),
         words = sapply(d1_emotion_order, function(e) paste(hit$word[hit$emotion == e], collapse = ", "))),
       pos = hit$word[hit$emotion == "positive"],
       neg = hit$word[hit$emotion == "negative"],
       negated = skip)
}

# 예시 리뷰 3개 (버튼을 누르면 입력창에 넣고 바로 채점)
d1_examples <- c(
  Complaint = "Two pieces were missing and the box was damaged. I was angry and disappointed, what a waste. I returned it.",
  Praise    = "Love this puzzle! Great quality, the pieces fit perfectly and my kids had so much fun.",
  Mixed     = "I was happy with how evenly the pan bakes, but the coating started peeling after a month. Disappointed.")

# 2단계 회귀 설명용 짧은 예시 3개 (부정 확률이 아주 낮음 / 중간 / 아주 높음)
d1_reg_examples <- c(
  "Fun puzzle for the family, nice quality.",
  "Great puzzle, but one piece was missing.",
  "The puzzle was fine but two pieces were missing.")

# 구간 이름 (화면용)
d1_phase_names <- c(pre8 = "8 weeks before", spike4 = "Spike (4 weeks)",
                    post5_16 = "5-16 weeks after", post17_30 = "17-30 weeks after")

# 색: 2019 = 회색, 2020 = 오렌지 (앱 전체 포인트 색)
d1_col <- c("2019" = "#9AA3AD", "2020" = "#FF9900")

# ---- ggplot 공통 모양: 다크 모드면 글자를 밝게 --------------------
# dark: TRUE/FALSE (input$dark_mode 가 "dark" 인지)
d1_theme <- function(dark) {
  ink  <- if (dark) "#E5E5E5" else "#222222"
  grid <- if (dark) "#2A2A2A" else "#E6E6E6"
  theme_minimal(base_size = 17) +
    theme(plot.background  = element_rect(fill = "transparent", color = NA),
          panel.background = element_rect(fill = "transparent", color = NA),
          text = element_text(color = ink), axis.text = element_text(color = ink),
          panel.grid.major = element_line(color = grid), panel.grid.minor = element_blank(),
          legend.position = "top", plot.title.position = "plot",
          strip.text = element_text(color = ink, face = "bold", hjust = 0))
}


# ---- Overview 카드 도우미 ----
# 그룹 하나의 결론 카드: 품목, 1년 전 -> 2020 부정 비율, 언제, 무엇에 + 작은 주별 그래프
d1_story_card <- function(group, product, before, after, when, about, plot_id, accent) {
  card(class = if (accent) "accent" else "muted-accent",
    card_header(group),
    card_body(
      div(class = "d1-big", span(class = "text-body-secondary", product, " negative reviews  "),
          before, span(class = "d1-arrow", " -> "), span(class = "accent-text", after)),
      div(class = "d1-tags",
          span(class = "d1-tag", strong("When "), when),
          span(class = "d1-tag", strong("About "), about)),
      plotOutput(plot_id, height = 170),
      p(class = "small text-body-secondary mb-0", paste("Dark band = search spike (4 weeks), light band = 5-16 weeks after.",
                                                  if (!accent) "Dashed line = the week 2020 was furthest above 2019."))))
}
# 방법 한 단계: 아이콘 + 굵은 한 줄 + 작은 한 줄
d1_step <- function(icon_name, title, note) {
  div(class = "d1-step", icon(icon_name), div(strong(title), div(class = "small text-body-secondary", note)))
}
# 분석 단계 이름 (Our analysis 왼쪽 목록, Previous/Next 버튼이 같은 이름을 씀)
d1_steps <- c("1. Question & data", "2. Measuring", "3. When?", "4. How much?", "5. About what?", "6. What we learned")
# 단계 맨 위 "무엇을 했나" 글 (문단 여러 개)
d1_how <- function(...) {
  div(class = "step-text", strong(class = "accent-text", "How we did it"), lapply(list(...), function(x) p(class = "mb-1", x)))
}
# 단계 맨 아래 "무엇을 배웠나" 카드: 굵은 한 줄(main) + 작은 근거 점 목록(...)
d1_learned <- function(main, ...) {
  more <- list(...)
  card(class = "accent", card_header("What we learned"),
       card_body(div(class = "d1-one", main),
                 if (length(more) > 0) tags$ul(class = "small mb-0 text-body-secondary", lapply(more, tags$li))))
}
# 큰 단어 칸: 아이콘 + 작은 이름표 + 큰 단어 + 작은 설명 (Overview, What we learned 에서 사용)
d1_key <- function(icon_name, label, big, small = NULL) {
  card(card_body(div(class = "d1-key", icon(icon_name),
    div(div(class = "k-label", label), div(class = "k-big", big),
        if (!is.null(small)) div(class = "k-small", small)))))
}
# 참고 자료 한 줄: 저자(연도). 제목(링크, 새 탭으로 열림). 어디에 썼는지
d1_ref <- function(cite, title, url, used) {
  tags$li(class = "mb-2", paste0(cite, ". "),
          tags$a(href = url, target = "_blank", rel = "noopener", title),
          span(class = "small text-body-secondary", paste0(" - ", used)))
}
# 참고 자료 목록 (주소는 2026-12-03 에 검색으로 확인)
d1_refs <- function() card(
  card_header("References and data sources (links open in a new tab)"),
  card_body(layout_columns(col_widths = c(6, 6),
    div(strong("Papers and methods"),
      tags$ul(class = "mt-2 mb-0",
        d1_ref("Attri et al. (2025), Findings of EMNLP",
               "Why We Feel What We Feel: Joint Detection of Emotions and Their Opinion Triggers in E-commerce",
               "https://aclanthology.org/2025.findings-emnlp.295",
               "the LLM emotion and cause extraction we followed"),
        d1_ref("Hutto & Gilbert (2014), ICWSM",
               "VADER: A Parsimonious Rule-Based Model for Sentiment Analysis of Social Media Text",
               "https://doi.org/10.1609/icwsm.v8i1.14550",
               "the word-dictionary measure we compared against"),
        d1_ref("Mohammad & Turney (2013)", "NRC Word-Emotion Association Lexicon (EmoLex)",
               "https://saifmohammad.com/WebPages/NRC-Emotion-Lexicon.htm",
               "emotion words in Try it yourself"),
        d1_ref("Holm (1979)", "Holm-Bonferroni method (overview)",
               "https://en.wikipedia.org/wiki/Holm%E2%80%93Bonferroni_method",
               "correction for running 24 tests at once (6 products x 4 periods)"))),
    div(strong("Data and tools"),
      tags$ul(class = "mt-2 mb-0",
        d1_ref("Hou et al. (2024)", "Amazon Reviews 2023",
               "https://amazon-reviews-2023.github.io",
               "all reviews of the six products"),
        d1_ref("Google", "Google Trends",
               "https://trends.google.com/trends/",
               "weekly search interest, used to find each spike"),
        d1_ref("Mistral AI", "Mistral-7B-Instruct-v0.2",
               "https://huggingface.co/mistralai/Mistral-7B-Instruct-v0.2",
               "the LLM, run on Google Colab"),
        d1_ref("scikit-learn", "TfidfVectorizer",
               "https://scikit-learn.org/1.8/modules/generated/sklearn.feature_extraction.text.TfidfVectorizer.html",
               "turning reviews into word columns for the classifier"))))))
# 품목 그룹 한 칸: 아이콘 + 이름 + 상품 + 핵심 단어 태그
d1_group_tile <- function(icon_name, name, products, words) {
  div(class = "d1-group", icon(icon_name),
      div(strong(name), div(class = "small text-body-secondary", products),
          div(class = "d1-tags mt-1 mb-0", lapply(words, function(w) span(class = "d1-tag", w)))))
}
# 측정 방법 카드: 큰 번호 + 이름 + 한 줄 설명 + 예시 화면 + 결과 (best = 우리가 고른 방법)
# img = www/methods 의 순서도 (build/build_method_images.R 로 만듦)
d1_method <- function(num, name, kind, how, screen, result, img, best = FALSE) {
  card(class = paste("d1-method", if (best) "accent" else "muted-accent"),
    card_body(
      div(class = "d1-method-head", span(class = "d1-num", num), div(strong(name), div(class = "small text-body-secondary", kind))),
      p(class = "small mt-2", how),
      screen,
      tags$img(src = img, class = "d1-flow", alt = paste(name, "steps")),
      p(class = if (best) "mb-0 mt-2 accent-text fw-bold" else "mb-0 mt-2 fw-bold", result)))
}
# 예시 화면 (입력 -> 처리 -> 결과), 글자는 고정폭
d1_screen <- function(...) div(class = "d1-screen", ...)
# 작은 주별 그래프: 2019(회색) vs 2020(오렌지), 급증 4주 = 진한 띠, 급증 후 5~16주 = 옅은 띠
# peak = TRUE 이면 2020년이 2019년보다 가장 많이 높았던 주에 점선과 이름표를 그림
d1_mini_plot <- function(pt, dark, peak = FALSE) {
  d  <- d1_weekly |> filter(product_type == pt, year %in% c("2019", "2020"))
  w  <- d1_windows[d1_windows$product_type == pt, ]
  x1 <- as.numeric(format(w$spike_start, "%j"))
  # 2020 각 주와 날짜가 가장 가까운 2019 주를 짝지어 차이 계산
  d20 <- d[d$year == "2020", ];  d19 <- d[d$year == "2019", ]
  gap <- 100 * (d20$neg_rate4 - sapply(d20$day, function(x) d19$neg_rate4[which.min(abs(d19$day - x))]))
  top <- which.max(gap)
  g <- ggplot(d, aes(day, neg_rate4 * 100, color = year)) +
    annotate("rect", xmin = x1, xmax = x1 + 27, ymin = -Inf, ymax = Inf, fill = "#FF9900", alpha = .22) +
    annotate("rect", xmin = x1 + 28, xmax = x1 + 111, ymin = -Inf, ymax = Inf, fill = "#FF9900", alpha = .08) +
    geom_line(linewidth = 1, na.rm = TRUE) +
    scale_color_manual(values = d1_col, name = NULL) +
    scale_x_continuous(breaks = c(1, 91, 182, 274), labels = c("Jan", "Apr", "Jul", "Oct")) +
    labs(x = NULL, y = "% negative") +
    d1_theme(dark) + theme(legend.position = "right", text = element_text(size = 12))
  if (peak) g <- g +
    geom_vline(xintercept = d20$day[top], linetype = "dashed", color = "#FF9900") +
    annotate("label", x = d20$day[top], y = Inf, vjust = 1.1, size = 4.2, color = "#FF9900",
             fill = if (dark) "#161616" else "#FFFFFF", label.size = 0,
             label = sprintf("Biggest gap: %s (+%.0f pts)", format(d20$week[top], "%b %d"), gap[top]))
  g
}


# ---------------- 화면 (UI) ----------------
data1_ui <- function() {
  nav_panel("Data 1",
    navset_underline(id = "data1_nav",

      # ---- 0. Your guess: 답을 보기 전에 먼저 맞혀 보기 ----
      #   선택지에는 품목 그룹을 안 적음 (힌트가 되니까). 고르면 아래에 정답 그래프가 열림
      nav_panel("Your guess",
        tab_intro("Quiz: in spring 2020 (COVID-19 lockdown), Google searches for these six products suddenly jumped.",
                  "Look at the clue, then guess."),
        layout_columns(col_widths = c(7, 5),
          plot_card("Clue: how much did Google searches jump?",
                    plotOutput("data1_clue", height = 300),
                    footer = "Biggest weekly jump in spring 2020, compared with the same weeks of 2016-2019 (z = standard deviations above normal)."),
          card(class = "accent", card_header("Question"),
            card_body(
              p(class = "step-text", strong("Which product's Amazon reviews got MORE negative during its search spike?")),
              radioButtons("data1_guess", NULL, choices = setNames(names(d1_names), d1_names), selected = character(0))))
        ),
        uiOutput("data1_guess_result")
      ),

      # ---- 1. Overview: 한눈에 보는 결론 (데이터 / 답 / 경영 의의 3칸 + 두 그룹 비교 카드 + 방법 한 줄) ----
      nav_panel("Overview",
        tab_intro("When Google searches for a product spike, do its reviews turn negative?",
                  "Yes, but not where the search spike is biggest. The timing and the target differ."),
        layout_columns(col_widths = c(4, 4, 4),
          d1_key("database", "Data", "553,604 Amazon reviews + Google Trends",
                 "6 household products, July 2018 - December 2021"),
          d1_key("lightbulb", "Answer", "Not the biggest spike",
                 "How the product is used decides when and what people complain about"),
          d1_key("briefcase", "So what", "Who prepares, and when",
                 "Hobby goods: quality, right away. Stockpile goods: stock and delivery, 1-4 months later")),
        layout_columns(col_widths = c(6, 6),
          d1_story_card("Stay-home hobby goods", "Puzzles", "25%", "36%",
                        "Right away", "The product: missing pieces, poor quality",
                        "data1_mini_hobby", accent = TRUE),
          d1_story_card("Stockpile goods", "Toilet paper", "33%", "46%",
                        "5-16 weeks later", "Buying: out of stock, late delivery, substitute brands",
                        "data1_mini_stock", accent = FALSE)
        ),
        card(card_body(class = "d1-steps",
          d1_step("magnifying-glass-chart", "Find each product's search spike", "Google Trends, spring 2020"),
          d1_step("calendar-days", "Compare with the same weeks", "52 weeks earlier"),
          d1_step("robot", "Classify 553,604 reviews", "our classifier"),
          d1_step("square-check", "Test", "is it more than luck?"),
          d1_step("rotate", "Check again", "winter 2020: same pattern")
        )),
        div(class = "d-flex gap-2 flex-wrap mb-3",
          actionButton("data1_overview_next", "See how we found it, step by step", icon = icon("arrow-right"), class = "btn-primary"),
          actionButton("data1_overview_plan", "Make a plan for your product", icon = icon("clipboard-list"), class = "btn-ghost"))
      ),

      # ---- 2. Our analysis: 분석 과정을 한 단계씩 ----
      #   단계마다: 무엇을 했나(짧게 1~2줄) -> 그래프 -> 무엇을 배웠나(굵은 한 줄)
      #   단계 제목은 d1_steps 와 같아야 함 (Previous/Next 버튼이 이 이름으로 움직임)
      nav_panel("Our analysis",
        tab_intro("How did we get from 553,604 reviews to the answer?",
                  "Six short steps. Use the list on the left or Previous / Next."),
        navset_pill_list(id = "data1_steps", widths = c(2, 10), well = FALSE,

          # 1단계: 질문과 데이터
          nav_panel(d1_steps[1],
            d1_how(
              "Reviews: all 553,604 reviews of six products, July 2018 - December 2021 (Amazon Reviews 2023).",
              "Spike: the 4 weeks after each product's biggest Google search jump in spring 2020."),
            layout_columns(col_widths = c(7, 5),
              plot_card("How much did Google searches jump in spring 2020?",
                        plotOutput("data1_a_search", height = 320),
                        footer = "z = how unusual the jump was (standard deviations above the same weeks of 2016-2019)."),
              card(card_header("Three kinds of products"),
                card_body(class = "d1-groups",
                  d1_group_tile("boxes-stacked", "Stockpile", "Toilet paper, Wipes", c("Panic buying", "Stored at home")),
                  d1_group_tile("puzzle-piece", "Stay-home hobby", "Puzzles, Baking pan", c("Used for hours", "Lockdown hobby")),
                  d1_group_tile("mug-hot", "Steady", "Blanket, Cup", c("Little change", "Baseline"))))
            ),
            d1_learned("Search shocks differed hugely: toilet paper z = 53, puzzles z = 7, cups z = 2.",
                       "Question: does a bigger search shock mean more unhappy buyers?")
          ),

          # 2단계: 부정 리뷰를 어떻게 셌나 (우리 분류기 = 주인공, VADER·LLM = 비교 기준)
          nav_panel(d1_steps[2],
            d1_how("Goal: tell which reviews are negative without reading half a million of them.",
                   "Main tool: our own classifier. Two ready-made tools are only baselines."),
            card(class = "accent",
              card_header("Our classifier: learned from 2018 star ratings"),
              card_body(layout_columns(col_widths = c(7, 5),
                div(
                  div(class = "d1-mini-steps",
                    d1_step("graduation-cap", "1. Learn", "51,680 reviews from 2018 with stars: 1-2 stars = negative, 4-5 = positive"),
                    d1_step("scale-balanced", "2. Weigh the words", "each of 73,550 words and word pairs gets a weight (more columns than reviews, p > n)"),
                    d1_step("check", "3. Decide", "add up the weights -> chance of 1-2 stars; above 50% = negative")),
                  d1_screen(
                    div(class = "in", "\"Returned it. Two pieces were not in the box.\""),
                    div(with(head(d1_score("Returned it. Two pieces were not in the box.")$words[, c("term", "contrib")], 3),
                             paste(sprintf("%s %+.1f", term, contrib), collapse = "   "))),
                    div(class = "out", sprintf("chance %.0f%%  ->  negative", 100 * d1_score("Returned it. Two pieces were not in the box.")$p))),
                  div(class = "d1-one accent-text mt-3 mb-0", "Finds 8 in 10 negative reviews (F1 0.84)")),
                tags$img(src = "methods/classifier.png", class = "d1-flow mt-0", alt = "Classifier steps")))),
            layout_columns(col_widths = c(6, 6),
              plot_card("Out of 10 truly negative reviews, how many did each tool find?",
                        plotOutput("data1_recall", height = 230),
                        footer = "48 toilet paper reviews that two of us labelled by hand."),
              card(class = "muted-accent", card_header("Baselines (ready-made tools)"),
                card_body(
                  d1_step("book", "VADER: a word dictionary", "Gives the review above 0 points (no dictionary word) -> missed"),
                  div(class = "mt-3"),
                  d1_step("robot", "LLM: Mistral-7B, asked (not trained)", "Names the emotion in each review; careful but misses most negatives"),
                  p(class = "small text-body-secondary mt-3 mb-0", "Both were right when they flagged a review, but missed 6 in 10.")))
            ),
            accordion(open = FALSE, class = "mb-3",
              accordion_panel("Inside the classifier: how one review becomes a chance (logistic regression)", icon = icon("calculator"),
                radioButtons("data1_reg_text", NULL, choices = d1_reg_examples, selected = d1_reg_examples[2], width = "100%"),
                layout_columns(col_widths = c(7, 5),
                  plotOutput("data1_reg_steps", height = 340),
                  plotOutput("data1_reg_curve", height = 340)),
                uiOutput("data1_reg_text_out"),
                p(class = "small text-body-secondary mb-0",
                  "Left: start at the intercept, each word adds TF-IDF x weight. Right: the logistic curve turns the total into a chance.")),
              accordion_panel("Words the classifier relies on most", icon = icon("font"),
                plotOutput("data1_words", height = 420),
                p(class = "small text-body-secondary mb-0", "Orange words push a review towards 1-2 stars, grey words away from it.")),
              accordion_panel("How the two baselines work", icon = icon("book"),
                layout_columns(col_widths = c(6, 6),
                  d1_method(1, "VADER", "A word dictionary",
                    "Each word has a fixed score. Add them up; at or below -0.05 counts as negative.",
                    d1_screen(
                      div(class = "in", "\"Returned it. Two pieces were not in the box.\""),
                      div("no word in the dictionary"),
                      div(class = "out", "score 0.00  ->  not negative")),
                    "Found 39% of the negative reviews", img = "methods/vader.png"),
                  d1_method(2, "LLM (Mistral-7B)", "An AI that reads the review",
                    "We give it instructions and a review; it names each emotion and the words that caused it. A real answer from our run:",
                    d1_screen(
                      div("emotion: Anger"),
                      div(class = "in", "trigger: \"...the first 2 puzzles we did were missing pieces. What a waste of time.\""),
                      div(class = "out", "Anger is a negative emotion  ->  negative")),
                    "Found 39% of the negative reviews", img = "methods/llm.png")),
                selectInput("data1_llm_product", "LLM emotions by product", choices = d1_choices, selected = "BAKING_PAN", width = "300px"),
                plotOutput("data1_llm_plot", height = 300),
                p(class = "small text-body-secondary mb-0",
                  "100 reviews per product and period, so only large changes are significant (baking pan joy 87% -> 72%, p = .014).")),
              accordion_panel("Full accuracy table", icon = icon("table"),
                tableOutput("data1_perf"),
                p(class = "small text-body-secondary mb-0", "Held-out test: 20% of 2018 reviews, star rating as the answer."))),
            d1_learned("Our classifier finds twice as many negative reviews as the baselines.",
                       "From here on, negative review = classifier chance above 50%.")
          ),

          # 3단계: 언제 늘었나 (주별 그래프)
          nav_panel(d1_steps[3],
            d1_how("Each week's share of negative reviews: 2020 (orange) laid over the same weeks of 2019 (grey).",
                   "Same weeks = seasons cancel out. A gap = something changed in 2020."),
            toolbar(col_widths = c(5, 4, 3),
              selectInput("data1_product", info_label("Product", "Stockpile = bought in panic, Stay-home hobby = used for hours at home, Steady = small search change (baseline)."),
                          choices = d1_choices, selected = "PUZZLES"),
              radioButtons("data1_measure", info_label("Negative review measured by",
                           "Classifier = our main measure. VADER = baseline word dictionary (misses many negatives)."),
                           choices = c("Classifier" = "neg_rate4", "VADER" = "neg_vader_rate4"), inline = TRUE),
              checkboxInput("data1_all", "Show all 6 products", FALSE)
            ),
            uiOutput("data1_strip"),
            plot_card("Share of negative reviews, 2019 vs 2020 (4-week moving average)",
                      uiOutput("data1_week_box"),
                      footer = "Orange band = this product's spring 2020 search spike."),
            d1_learned("Hobby goods rose right away. Stockpile goods rose about a month later.",
                       "Blankets and cups rose a little: everyone was slightly more negative in 2020.")
          ),

          # 4단계: 얼마나, 통계적으로 의미 있나
          nav_panel(d1_steps[4],
            d1_how("Periods: 8 weeks before, the 4-week spike, 5-16 and 17-30 weeks after. 2020 vs 2019 in each.",
                   "Is it more than luck? A test per product (24 tests, so Holm-corrected) and a regression against blankets and cups."),
            toolbar(col_widths = c(12),
              radioButtons("data1_phase", info_label("Period (weeks from the start of each product's spike)",
                           "8 weeks before checks that the lines were parallel before the spike."),
                           choices = c(setNames(names(d1_phase_names), d1_phase_names), "Winter 2020 recheck" = "winter"),
                           selected = "spike4", inline = TRUE)
            ),
            layout_columns(col_widths = c(7, 5),
              plot_card("Negative reviews: 2019 (grey) -> 2020 (orange)",
                        plotOutput("data1_dumbbell", height = 380),
                        footer = "* = more than luck (significant after Holm correction)."),
              plot_card("Extra rise compared with blankets and cups",
                        plotOutput("data1_or_plot", height = 380),
                        footer = "Above 1 = rose more than blankets and cups. Bars = 95% CI.")
            ),
            # Holm 보정 쉬운 설명 (펼쳐 보기). 표는 위에서 고른 기간의 실제 p값으로 계산
            accordion(open = FALSE, class = "mb-3",
              accordion_panel("What is the Holm correction? (click to open)", icon = icon("scale-balanced"),
                layout_columns(col_widths = c(5, 7),
                  div(class = "step-text",
                    p(strong("Why. "), "24 tests at once: about a 71% chance that at least one looks significant by pure luck, like rolling a die many times and getting a six."),
                    p(strong("How. "), "Sort the 24 p-values. The smallest must beat 0.05 / 24 = 0.0021, the next 0.05 / 23, and so on. Stop at the first fail."),
                    p(class = "mb-0 small text-body-secondary", "Winter recheck = a separate set of 6 tests (first bar 0.05 / 6).")),
                  div(
                    p(class = "small text-body-secondary mb-2", "The six products for the period chosen above. Rank = place among all the tests."),
                    tableOutput("data1_holm"))))),
            d1_learned("Hobby goods rose 1.4 times more than the baseline during the spike. Stockpile goods caught up 5-16 weeks later.",
                       "Spike: puzzles 25% -> 36%, baking pans 13% -> 22%, toilet paper 36% -> 38% (not significant).",
                       "5-16 weeks after: toilet paper 33% -> 46%, wipes 18% -> 33%.",
                       "Winter 2020: hobby goods again 1.2 times more (p = .017). Not a one-off.")
          ),

          # 5단계: 무엇에 대한 불만인가
          nav_panel(d1_steps[5],
            d1_how("Topic word lists (e.g. 'missing piece', 'out of stock', 'shipping', 'covid'): how many reviews mention each, 2020 vs 2019."),
            toolbar(col_widths = c(6, 6),
              selectInput("data1_why_product", "Product",
                          choices = d1_choices[c(3, 4, 1, 2)], selected = "PUZZLES"),
              p(class = "small text-body-secondary mt-2",
                "Hobby goods: the 4-week spike. Stockpile goods: 5-16 weeks after.")
            ),
            uiOutput("data1_why_strip"),
            layout_columns(col_widths = c(7, 5),
              plot_card("How often reviews mention each topic",
                        plotOutput("data1_why_plot", height = 360),
                        footer = "* = more than luck (significant after Holm correction)."),
              card(card_header("In their own words (2020 reviews)"),
                   uiOutput("data1_quotes"))
            ),
            d1_learned("Puzzles: complaints about the product. Toilet paper: complaints about buying it.",
                       "Puzzles: 'missing pieces' 4.5% -> 10.7% of reviews.",
                       "Toilet paper: out of stock 0% -> 11%, delivery 7% -> 12%, COVID 0% -> 13%; quality unchanged.",
                       "Substitute toilet paper brands (first sold after the spike): 78% negative vs 42%.")
          ),

          # 6단계: 배운 것 (큰 단어 3칸) + 왜 쓰나 (한 줄) + 다음에 해 볼 것, 한계 (한 줄씩)
          nav_panel(d1_steps[6],
            layout_columns(col_widths = c(4, 4, 4),
              d1_key("chart-line", "Learned 1", "Bigger spike is not more complaints",
                     "Toilet paper: biggest jump, no extra negativity during it"),
              d1_key("puzzle-piece", "Learned 2", "Hobby goods: quality, right away",
                     "Used for hours at home, so defects show up fast"),
              d1_key("truck", "Learned 3", "Stockpile goods: stock and delivery, 1-4 months later",
                     "Empty shelves, late parcels, substitute brands")),
            card(class = "accent", card_body(
              div(class = "d1-why", span(class = "accent-text", "Why use it: "),
                  "Google searches are free and daily. They tell a seller who should prepare, and when, before reviews turn bad."),
              actionButton("data1_learned_plan", "Try it: make a plan for a spike", icon = icon("clipboard-list"), class = "btn-primary mt-3"))),
            layout_columns(col_widths = c(7, 5),
              card(card_header("What we would try next"),
                card_body(tags$ul(class = "mb-0",
                  tags$li(strong("First-time buyers? "), "join with purchase histories (MIT Open E-commerce)"),
                  tags$li(strong("Check word lists "), "by hand, like the classifier"),
                  tags$li(strong("Other shocks "), "e.g. 2021 supply shortages")))),
              card(class = "muted-accent", card_header("Limit"),
                card_body(p(class = "mb-0", "Shows when and about what complaints rose, not that the search spike caused them.",
                            span(class = "small text-body-secondary", "(First-time buyers could not be tested: 95% of reviewers had no earlier review in the category.)")))))
          )
        ),
        # 단계 이동 버튼
        div(class = "d-flex justify-content-between mb-3",
          actionButton("data1_prev", "Previous", icon = icon("arrow-left"), class = "btn-ghost"),
          actionButton("data1_next", "Next step", icon = icon("arrow-right"), class = "btn-primary")),
        # 용어 설명: 쉬운 설명 + 그림(www/terms, build/build_term_images.R 로 만듦)
        terms_box(list(
          "Negative review" = term(
            c("A review that our classifier judges as likely to be a 1-2 star review, using only its words.",
              "It learned which words go with low stars from 2018 reviews, where the star rating gives the answer.",
              "If the chance is above 50%, we count the review as negative."),
            img = "terms/classifier_flow.png"),
          "TF-IDF" = paste("A way to turn text into numbers. A word gets a high score in a review when it appears often",
                           "in that review but rarely in other reviews, so common words like 'the' count for little."),
          "F1" = paste("A single accuracy score for finding negative reviews. It balances two questions: of the reviews",
                       "we flagged, how many were really negative, and of the really negative ones, how many we found.",
                       "0 = useless, 1 = perfect."),
          "AUC" = paste("Pick one negative and one positive review at random. AUC is the chance that the model",
                        "gives the negative one the higher score. 0.5 = coin flip, 1 = always right."),
          "Odds ratio" = term(
            c("Odds compare negative reviews to the rest: 25 negative out of 100 gives odds 25 / 75 = 0.33.",
              "The odds ratio divides the odds after by the odds before. 1 means no change, above 1 means more negative.",
              "In our regression the 'before' is the same weeks one year earlier, and the change in blankets and cups is subtracted out."),
            img = "terms/odds_ratio.png"),
          "Holm correction" = paste("We ran 24 tests at once (6 products x 4 periods), so a few small p-values could appear by luck.",
                                    "Holm makes the cut-off stricter depending on how many tests we ran (see step 4 for a worked table)."),
          "z (search shock)" = paste("How unusual a week's search interest was: the number of standard deviations",
                                     "above the same weeks of earlier years. Larger z = bigger surprise jump.")
        )),
        d1_refs()
      ),

      # ---- 3. Try it yourself: 직접 리뷰를 써서 분류기에 넣어 보기 ----
      #   버튼을 눌렀을 때만 계산 (eventReactive)
      nav_panel("Try it yourself",
        tab_intro("Write a review and see which feelings it carries, and how many stars it would get.",
                  "An emotion dictionary finds the feeling words (the same 8 emotions as our LLM analysis). Our models, trained on 2018 reviews, guess the stars."),
        layout_columns(col_widths = c(4, 8),
          card(card_header("Your review"),
            textAreaInput("data1_text", NULL, rows = 6, width = "100%", value = d1_examples[["Complaint"]]),
            p(class = "small text-body-secondary",
              "Write it like an Amazon review: what happened to the product, and how you felt."),
            div(class = "d-flex gap-2 flex-wrap mb-3",
                span(class = "small text-body-secondary align-self-center", "Examples:"),
                lapply(names(d1_examples), function(k)
                  actionButton(paste0("data1_ex_", k), k, class = "btn-ghost btn-sm"))),
            actionButton("data1_score", "Read my review", icon = icon("magnifying-glass"), class = "btn-primary")),
          div(
            uiOutput("data1_try_strip"),
            layout_columns(col_widths = c(7, 5),
              plot_card("Emotions in your words (NRC dictionary)",
                        plotOutput("data1_try_emotions", height = 340),
                        footer = "Orange = negative emotions. Words right after 'not', 'never', 'don't' are skipped."),
              plot_card("How many stars would this person give?",
                        uiOutput("data1_try_star"),
                        plotOutput("data1_try_words", height = 200),
                        footer = paste0("Learned from 55,099 star-rated 2018 reviews. On held-out reviews the guess is off by ",
                                        d1_star_mae, " stars on average, within 1 star ", d1_star_within, "% of the time.")))
          )
        )
      ),
      # ---- 4. Plan for a spike: 상품 정보를 넣으면 언제 무엇을 대비할지 보여 주는 토이 ----
      #   숫자는 2020년 실제 결과(그룹별 평균 변화, eot_phases.csv)를 그대로 씀. 예측 모델이 아니라 경험칙
      #   버튼을 눌렀을 때만 계산 (eventReactive)
      nav_panel("Plan for a spike",
        tab_intro("Your product's searches just jumped. What should you prepare, and when?",
                  "Answer three questions. The plan uses what happened to our six products in 2020: a rule of thumb, not a forecast."),
        layout_columns(col_widths = c(4, 8),
          card(card_header("Your product"),
            radioButtons("data1_plan_type", "1. How do people use it?",
                         choices = c("They stock up and store it (like toilet paper)" = "Stockpile",
                                     "They use it for hours at home (like puzzles)" = "Stay-home hobby",
                                     "Neither, an everyday item (like cups)" = "Steady"),
                         selected = "Stockpile"),
            sliderInput("data1_plan_z", info_label("2. How unusual is this week's search? (z)",
                        "Same scale as the clue chart: cups reached 2, puzzles 7, toilet paper 53 in spring 2020."),
                        min = 0, max = 60, value = 20, step = 1),
            radioButtons("data1_plan_usual", info_label("3. Does it often jump anyway?",
                         "Seasons or fashion trends. In 10 years of Google Trends, toilet paper and wipes never jumped like 2020, while cups jumped more in a later fashion trend."),
                         choices = c("No, it is usually steady" = "no", "Yes, seasons or trends move it" = "yes"), inline = FALSE),
            dateInput("data1_plan_date", "Searches started jumping on", value = as.Date("2020-03-15")),
            actionButton("data1_plan_go", "Make my plan", icon = icon("clipboard-list"), class = "btn-primary")),
          div(
            uiOutput("data1_plan_strip"),
            plot_card("Expected rise in negative reviews after the jump (based on 2020)",
                      plotOutput("data1_plan_plot", height = 300),
                      footer = "Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). Values = average change vs one year earlier."),
            card(card_header("Your checklist"), card_body(uiOutput("data1_plan_list"))))
        )
      ),
    )
  )
}

# ---------------- 계산 (server) ----------------
data1_server <- function(input, output, session) {

  is_dark <- reactive(isTRUE(input$dark_mode == "dark"))

  # ---- 0. Your guess ----
  # 고른 품목 그룹에 따라 설명을 바꾸고, 급증 4주 동안의 부정 글 비율 변화 그래프를 보여 줌
  output$data1_guess_result <- renderUI({
    req(input$data1_guess)
    g <- input$data1_guess
    msg <- switch(d1_group[[g]],
      "Stay-home hobby" = "Right! Puzzles and baking pans, the goods people used at home every day, got more negative right away.",
      "Stockpile" = paste("It looks like the obvious answer: toilet paper had by far the biggest search spike.",
                          "But stockpile goods were not significantly more negative during the spike. Their complaints came 5-16 weeks later, about stock and delivery."),
      "Steady" = paste("Blankets and cups changed only a little. Everyone was slightly more negative in spring 2020,",
                       "so we use these two as the baseline."))
    tagList(
      result_strip("You picked", d1_names[[g]],
                   if (d1_group[[g]] == "Stay-home hobby") "Correct" else "Not quite",
                   ok = d1_group[[g]] == "Stay-home hobby"),
      p(class = "step-text", msg),
      plot_card("Change in negative reviews during each product's search spike",
                plotOutput("data1_guess_plot", height = 360),
                footer = "2020 spike weeks minus the same weeks one year earlier. * = significant after Holm correction."),
      actionButton("data1_guess_next", "See the full story", icon = icon("arrow-right"), class = "btn-primary")
    )
  })
  output$data1_clue <- renderPlot({
    ggplot(d1_windows, aes(x = max_z, y = reorder(d1_names[product_type], max_z))) +
      geom_col(width = .6, fill = "#9AA3AD") +
      geom_text(aes(label = paste0("z = ", round(max_z))), hjust = -.15, size = 5,
                color = if (is_dark()) "#E5E5E5" else "#222222") +
      scale_x_continuous(expand = expansion(mult = c(0, .2))) +
      labs(x = "Search jump (z)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")
  output$data1_guess_plot <- renderPlot({
    d <- d1_phases |>
      filter(phase == "spike4") |>
      mutate(name = d1_names[product_type],
             mine = product_type == input$data1_guess,
             star = ifelse(holm_p < .05, "*", ""))
    ggplot(d, aes(x = 100 * diff, y = reorder(name, diff), fill = mine)) +
      geom_col(width = .6) +
      geom_text(aes(label = paste0("+", round(100 * diff, 1), " pts", star)), hjust = -.1, size = 5,
                color = if (is_dark()) "#E5E5E5" else "#222222") +
      scale_fill_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_x_continuous(expand = expansion(mult = c(0, .25))) +
      labs(x = "Change in negative reviews (percentage points)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")
  observeEvent(input$data1_guess_next, nav_select("data1_nav", "Overview"))
  observeEvent(input$data1_overview_next, nav_select("data1_nav", "Our analysis"))
  observeEvent(input$data1_overview_plan, nav_select("data1_nav", "Plan for a spike"))
  observeEvent(input$data1_learned_plan,  nav_select("data1_nav", "Plan for a spike"))
  # Our analysis 의 [Previous]/[Next] 버튼 (R/ui_common.R)
  step_nav_server(input, "data1_steps", d1_steps, "data1_prev", "data1_next")

  # ---- 2. Our analysis, 1단계: 품목별 검색 급증 크기 (그룹별 색) ----
  output$data1_a_search <- renderPlot({
    d <- d1_windows |> mutate(group = d1_group[product_type])
    ggplot(d, aes(x = max_z, y = reorder(d1_names[product_type], max_z), fill = group)) +
      geom_col(width = .6) +
      geom_text(aes(label = paste0("z = ", round(max_z))), hjust = -.15, size = 5,
                color = if (is_dark()) "#E5E5E5" else "#222222") +
      scale_fill_manual(values = c("Stockpile" = "#9AA3AD", "Stay-home hobby" = "#FF9900", "Steady" = "#4A4A4A"), name = NULL) +
      scale_x_continuous(expand = expansion(mult = c(0, .2))) +
      labs(x = "Search jump (z)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  # ---- 2. Our analysis, 2단계: 로지스틱 회귀 계산 과정 ----
  # 단어 기여(TF-IDF x 가중치)를 절편부터 차례로 쌓은 폭포 그림 + 로지스틱 곡선 위의 위치
  reg_result <- reactive(d1_score(input$data1_reg_text))
  output$data1_reg_steps <- renderPlot({
    w <- reg_result()$words
    top <- head(w, 6)                                     # 영향이 큰 단어 6개
    rest <- sum(w$contrib) - sum(top$contrib)             # 나머지 단어들 합
    d <- data.frame(label = c("Intercept", top$term, "Other words", "Total"),
                    value = c(d1_intercept, top$contrib, rest, NA))
    d$end   <- cumsum(ifelse(is.na(d$value), 0, d$value))
    d$start <- c(0, head(d$end, -1))
    d$start[nrow(d)] <- 0                                 # 합계 막대는 0부터
    d$kind  <- ifelse(d$label == "Total", "total", ifelse(d$end > d$start, "up", "down"))
    d$x     <- factor(d$label, levels = d$label)
    ink <- if (is_dark()) "#E5E5E5" else "#222222"
    ggplot(d, aes(x = x)) +
      geom_hline(yintercept = 0, color = "#888888") +
      geom_rect(aes(xmin = as.numeric(x) - .35, xmax = as.numeric(x) + .35, ymin = start, ymax = end, fill = kind)) +
      geom_text(aes(y = pmax(start, end), label = sprintf("%+.1f", end - start)), vjust = -.4, size = 4.2, color = ink) +
      scale_fill_manual(values = c(up = "#FF9900", down = "#6B6B6B", total = "#BFBFBF"), guide = "none") +
      scale_y_continuous(expand = expansion(mult = c(.08, .15))) +
      labs(x = NULL, y = "Score (log odds)") +
      d1_theme(is_dark()) + theme(axis.text.x = element_text(angle = 30, hjust = 1))
  }, bg = "transparent")
  output$data1_reg_curve <- renderPlot({
    z <- d1_intercept + sum(reg_result()$words$contrib)
    lim <- max(8, abs(z) + 1)
    curve <- data.frame(z = seq(-lim, lim, length.out = 200))
    ggplot(curve, aes(z, plogis(z))) +
      geom_hline(yintercept = .5, linetype = "dashed", color = "#888888") +
      geom_line(linewidth = 1.1, color = "#9AA3AD") +
      annotate("point", x = z, y = plogis(z), size = 5, color = "#FF9900") +
      annotate("text", x = z, y = plogis(z), label = sprintf("%.0f%%", 100 * plogis(z)),
               hjust = -.35, size = 5, color = "#FF9900") +
      scale_y_continuous(labels = function(x) paste0(100 * x, "%"), limits = c(0, 1)) +
      labs(x = "Total score", y = "Chance of 1-2 stars") +
      d1_theme(is_dark())
  }, bg = "transparent")
  output$data1_reg_text_out <- renderUI({
    w <- reg_result()$words
    z <- d1_intercept + sum(w$contrib)
    k <- w[which.max(abs(w$contrib)), ]                   # 점수를 가장 크게 움직인 단어
    p(class = "step-text mb-0",
      sprintf("Total score = %.1f, so the chance is 1 / (1 + e^(%.1f)) = %.0f%%. ", z, -z, 100 * plogis(z)),
      sprintf("The word '%s' adds %+.1f, which multiplies the odds of a negative review by e^%.1f = %.1f.",
              k$term, k$contrib, k$contrib, exp(k$contrib)))
  })

  # ---- 5. Try it yourself ----
  # 채점할 글: 버튼(Read my review)을 누르거나 예시 버튼을 누를 때만 바뀜
  try_text <- reactiveVal(d1_examples[["Complaint"]])
  observeEvent(input$data1_score, try_text(input$data1_text))
  lapply(names(d1_examples), function(k)
    observeEvent(input[[paste0("data1_ex_", k)]], {
      updateTextAreaInput(session, "data1_text", value = d1_examples[[k]])
      try_text(d1_examples[[k]])
    }))
  try_result  <- reactive(d1_score(try_text()))
  try_emotion <- reactive(d1_emotions(try_text()))
  # 큰 결과 띠: 가장 많이 나온 감정 + 긍정/부정 단어
  output$data1_try_strip <- renderUI({
    e <- try_emotion()
    top <- as.character(e$emotions$emotion[e$emotions$n == max(e$emotions$n)])   # 가장 많이 나온 감정 (동점이면 여러 개)
    top <- if (max(e$emotions$n) == 0) "No clear feeling" else
      if (length(top) <= 3) paste(tools::toTitleCase(top), collapse = " + ") else
      if (all(top %in% c("anger", "disgust", "fear", "sadness"))) "Negative feelings" else
      if (!any(top %in% c("anger", "disgust", "fear", "sadness"))) "Positive feelings" else "Mixed feelings"
    words <- function(x) if (length(x) == 0) "none" else paste(unique(x), collapse = ", ")
    result_strip("Main feeling", top,
                 paste0("Negative words: ", words(e$neg)),
                 paste0("Positive words: ", words(e$pos)),
                 if (length(e$negated) > 0) paste0("Skipped after 'not': ", words(e$negated)),
                 ok = length(e$neg) > length(e$pos))
  })
  output$data1_try_emotions <- renderPlot({
    e <- try_emotion()$emotions
    validate(need(sum(e$n) > 0, "No emotion words found. Try words like angry, love, worried or surprised."))
    neg_emo <- c("anger", "disgust", "fear", "sadness")
    ggplot(e, aes(x = n, y = emotion, fill = emotion %in% neg_emo)) +
      geom_col(width = .6) +
      geom_text(aes(label = words), hjust = -.08, size = 4.6, color = if (is_dark()) "#CFCFCF" else "#333333") +
      scale_fill_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_x_continuous(breaks = function(l) seq(0, max(l), 1), expand = expansion(mult = c(0, .8))) +
      labs(x = "Emotion words found", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")
  # 보조 의견: 분류기가 본 1~2점 리뷰 확률
  # 별 5개 그림 + 예상 별점 + 긍정/부정 비율 막대
  #   별: 회색 별 5개 위에 오렌지 별 5개를 겹치고, 오렌지 쪽을 (별점/5) 만큼만 보이게 자름 (CSS)
  # 막대 칸이 좁으면 글자를 줄임: 30% 이상 "Positive 70%", 10% 이상 "8%" 만, 그보다 작으면 없음
  d1_tone_label <- function(name, x) if (x >= 30) paste0(name, " ", x, "%") else if (x >= 10) paste0(x, "%")
  output$data1_try_star <- renderUI({
    r <- try_result()
    neg <- round(100 * r$p)
    tagList(
      div(class = "d1-stars-row",
          div(class = "d1-stars", span("\u2605\u2605\u2605\u2605\u2605"),
              span(class = "on", style = paste0("width:", 100 * r$star / 5, "%"), "\u2605\u2605\u2605\u2605\u2605")),
          span(class = "d1-big", sprintf("%.1f", r$star), span(class = "d1-of", " / 5"))),
      div(class = "d1-tone",
          div(class = "pos", style = paste0("width:", 100 - neg, "%"), d1_tone_label("Positive", 100 - neg)),
          div(class = "neg", style = paste0("width:", neg, "%"), d1_tone_label("Negative", neg))),
      # 본 분석과 연결: 확률이 50%를 넘으면 Our analysis 에서 부정 리뷰로 셈
      p(class = "small mb-1",
        if (r$p > .5) strong(class = "accent-text", "Our analysis: counted as negative")
        else strong("Our analysis: not counted as negative"),
        sprintf(" (1-2 star chance %d%%, cut-off 50%%)", neg)))
  })
  output$data1_try_words <- renderPlot({
    w <- head(try_result()$words, 6)
    validate(need(nrow(w) > 0, "None of these words were seen in training. Try a longer review."))
    ggplot(w, aes(x = contrib, y = reorder(term, contrib), fill = contrib > 0)) +
      geom_col(width = .6) +
      geom_vline(xintercept = 0, color = "#888888") +
      scale_fill_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      labs(x = "Towards 1-2 stars (+) or away (-)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  # ---- 2. Our analysis, 2단계: 10개 중 몇 개를 찾았나 (사람 라벨 48건의 recall) ----
  output$data1_recall <- renderPlot({
    d <- d1_perf[grepl("50", d1_perf$test), ] |>
      mutate(tool = ifelse(model == "VADER", "VADER (baseline)",
                    ifelse(grepl("LLM", model), "LLM (baseline)", "Our classifier")),
             found = recall * 10, ours = tool == "Our classifier")
    ggplot(d, aes(x = found, y = reorder(tool, found), fill = ours)) +
      geom_col(width = .6) +
      geom_text(aes(label = sprintf("%.1f of 10", found)), hjust = -.1, size = 5.5,
                color = if (is_dark()) "#E5E5E5" else "#222222") +
      scale_fill_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_x_continuous(limits = c(0, 12.5), breaks = c(0, 5, 10)) +
      labs(x = "Negative reviews found (out of 10)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  # ---- 4. Plan for a spike ----
  # 그룹별 구간 평균 변화(2020 - 2019, %p): 노트북 13 결과 eot_phases.csv
  plan_means <- d1_phases |>
    mutate(group = c(scarcity = "Stockpile", home_hobby = "Stay-home hobby", steady = "Steady")[group]) |>
    group_by(group, phase) |> summarise(diff = 100 * mean(diff), .groups = "drop")
  plan_weeks <- data.frame(phase = c("pre8", "spike4", "post5_16", "post17_30"),
                           from = c(-8, 0, 4, 16), to = c(0, 4, 16, 30))
  plan <- eventReactive(input$data1_plan_go, {
    list(type = input$data1_plan_type, z = input$data1_plan_z,
         usual = input$data1_plan_usual, date = input$data1_plan_date)
  }, ignoreNULL = FALSE)
  # 경보 수준: z 가 3 미만이면 지켜보기, 평소에도 자주 튀는 상품이면 확인, 아니면 진짜 경보
  plan_level <- reactive({
    x <- plan()
    if (x$z < 3) "Watch" else if (x$usual == "yes") "Check" else "Act"
  })
  output$data1_plan_strip <- renderUI({
    x <- plan(); lv <- plan_level()
    msg <- switch(lv,
      Watch = "Small jump (z below 3, like cups in 2020). Keep an eye on reviews.",
      Check = "Big jump, but this product often jumps with seasons or trends. Check it is not the usual pattern first.",
      Act   = "Big jump in a usually steady product: a real warning, like toilet paper in 2020.")
    result_strip("Signal", c(Watch = "Watch", Check = "Check first", Act = "Act now")[[lv]], msg, ok = lv == "Act")
  })
  output$data1_plan_plot <- renderPlot({
    x <- plan()
    d <- plan_means |> inner_join(plan_weeks, by = "phase") |>
      filter(group %in% c(x$type, "Steady")) |>
      mutate(mine = group == x$type,
             d_from = x$date + 7 * from, d_to = x$date + 7 * to)
    ink <- if (is_dark()) "#E5E5E5" else "#222222"
    lab <- d |> filter(mine)
    ggplot(d) +
      geom_hline(yintercept = 0, color = "#888888") +
      geom_vline(xintercept = x$date, linetype = "dashed", color = "#FF9900") +
      geom_segment(aes(x = d_from, xend = d_to, y = diff, yend = diff, color = mine), linewidth = 3) +
      geom_text(data = lab, aes(x = d_from + (d_to - d_from) / 2, y = diff, label = sprintf("%+.0f pts", diff)),
                vjust = -1, size = 5, color = ink) +
      annotate("text", x = x$date, y = Inf, label = "searches jump", vjust = 1.5, hjust = -.05, color = "#FF9900", size = 4.5) +
      scale_color_manual(values = c(`TRUE` = "#FF9900", `FALSE` = "#6B6B6B"), guide = "none") +
      scale_y_continuous(expand = expansion(mult = c(.1, .3))) +
      scale_x_date(date_labels = "%b %d") +
      labs(x = NULL, y = "Negative reviews (pts vs last year)") +
      d1_theme(is_dark())
  }, bg = "transparent")
  output$data1_plan_list <- renderUI({
    x <- plan()
    rng <- function(a, b) paste(format(x$date + 7 * a, "%b %d"), "-", format(x$date + 7 * b, "%b %d"))
    item <- function(when, who, what) div(class = "d1-plan-item", span(class = "when", when), strong(paste0(who, ": ")), what)
    items <- switch(x$type,
      "Stockpile" = list(
        item(paste("Now,", rng(0, 4)), "Supply", "secure 1-4 months of stock with suppliers and delivery partners."),
        item(paste("Now,", rng(0, 4)), "Quality", "check substitute brands before listing them (they got 78% negative reviews in 2020)."),
        item(rng(4, 16), "Delivery", "the complaint peak: out of stock, late parcels. Show honest delivery dates."),
        item(rng(4, 16), "Reviews", "watch for 'out of stock', 'shipping', 'not the brand I ordered'.")),
      "Stay-home hobby" = list(
        item(paste("Now,", rng(0, 4)), "Quality", "the complaint peak starts now: check every batch for missing or broken parts before shipping."),
        item(paste("Now,", rng(0, 4)), "Reviews", "watch for 'missing', 'broken', 'cheap'."),
        item(rng(4, 30), "Quality", "keep the checks: negativity stayed above last year for months.")),
      "Steady" = list(
        item(rng(0, 16), "Reviews", "no special action; everyone got slightly more negative in 2020 (a few points).")))
    tagList(
      if (plan_level() != "Act") p(class = "small text-body-secondary",
        if (plan_level() == "Watch") "Weak signal: treat this as a watch list for now." else "Confirm the jump is unusual before acting."),
      items)
  })

  # ---- 1. Overview 작은 그래프 ----
  output$data1_mini_hobby <- renderPlot(d1_mini_plot("PUZZLES", is_dark()), bg = "transparent")
  output$data1_mini_stock <- renderPlot(d1_mini_plot("TOILET_PAPER", is_dark(), peak = TRUE), bg = "transparent")

  # ---- 2. Our analysis, 3단계: 주별 그래프 ----
  # 고른 품목(또는 전체)의 주별 데이터: 입력이 바뀔 때만 다시 거른다
  week_data <- reactive({
    pts <- if (isTRUE(input$data1_all)) names(d1_names) else input$data1_product
    d1_weekly |>
      filter(product_type %in% pts, year %in% c("2019", "2020")) |>
      mutate(rate = .data[[input$data1_measure]] * 100,
             label = factor(d1_names[product_type], levels = d1_names))
  })

  # 6개를 한꺼번에 보면 그래프를 더 높게
  output$data1_week_box <- renderUI(plotOutput("data1_week_plot", height = if (isTRUE(input$data1_all)) 640 else 430))

  output$data1_week_plot <- renderPlot({
    d <- week_data()
    band <- d1_windows |>
      filter(product_type %in% unique(d$product_type)) |>
      mutate(label = factor(d1_names[product_type], levels = d1_names),
             x1 = as.numeric(format(spike_start, "%j")), x2 = as.numeric(format(spike_end, "%j")) + 6)
    p <- ggplot(d, aes(day, rate, color = year)) +
      geom_rect(data = band, aes(xmin = x1, xmax = x2, ymin = -Inf, ymax = Inf),
                inherit.aes = FALSE, fill = "#FF9900", alpha = 0.15) +
      geom_line(linewidth = 1.1, na.rm = TRUE) +
      scale_color_manual(values = d1_col, name = NULL) +
      scale_x_continuous(breaks = c(1, 60, 121, 182, 244, 305),
                         labels = c("Jan", "Mar", "May", "Jul", "Sep", "Nov")) +
      labs(x = NULL, y = "Negative reviews (%)") +
      d1_theme(is_dark())
    if (isTRUE(input$data1_all)) p <- p + facet_wrap(~label, ncol = 3)
    p
  }, bg = "transparent")

  # 한 줄 결과 띠: 급증 4주와 5~16주 뒤의 차이
  output$data1_strip <- renderUI({
    req(!isTRUE(input$data1_all))
    pt <- input$data1_product
    ph <- d1_phases |> filter(product_type == pt)
    pct <- function(x) paste0(round(x * 100), "%")
    s4  <- ph[ph$phase == "spike4", ];  s16 <- ph[ph$phase == "post5_16", ]
    star <- function(r) if (r$holm_p < 0.05) " (significant)" else " (not significant)"
    result_strip(d1_names[[pt]],
                 paste0(pct(s4$neg_base), " -> ", pct(s4$neg_spike)),
                 paste0("during the spike", star(s4)),
                 paste0("5-16 weeks after: ", pct(s16$neg_base), " -> ", pct(s16$neg_spike), star(s16)),
                 ok = s4$holm_p < 0.05 || s16$holm_p < 0.05)
  })

  # ---- 2. Our analysis, 4단계: 구간별 비교 ----
  # 고른 구간의 품목별 2019 vs 2020 (겨울은 다른 파일)
  phase_data <- reactive({
    if (input$data1_phase == "winter") {
      d <- d1_winter |> transmute(product_type, neg_base, neg_spike, sig = p.adjust(p, "holm") < 0.05)
    } else {
      d <- d1_phases |> filter(phase == input$data1_phase) |>
        transmute(product_type, neg_base, neg_spike, sig = holm_p < 0.05)
    }
    d |> mutate(label = factor(paste0(d1_names[product_type], "  ·  ", d1_group[product_type]),
                               levels = rev(paste0(d1_names, "  ·  ", d1_group))))
  })

  output$data1_dumbbell <- renderPlot({
    d <- phase_data()
    ggplot(d, aes(y = label)) +
      geom_segment(aes(x = neg_base * 100, xend = neg_spike * 100, yend = label), color = "#9AA3AD", linewidth = 1) +
      geom_point(aes(x = neg_base * 100), color = "#9AA3AD", size = 4) +
      geom_point(aes(x = neg_spike * 100), color = "#FF9900", size = 4.5) +
      geom_text(aes(x = pmax(neg_base, neg_spike) * 100 + 1.5, label = ifelse(sig, "*", "")),
                color = "#FF9900", size = 7, vjust = 0.75) +
      labs(x = "Negative reviews (%)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  # Holm 보정 표: 고른 기간의 p값 6개를 작은 순서로 놓고 기준(0.05 / 남은 개수)과 비교
  output$data1_holm <- renderTable({
    # 노트북 13 과 같게: 급증 전후 4구간은 24개 검정을 한꺼번에, 겨울은 6개 검정을 따로 보정
    all <- if (input$data1_phase == "winter") transform(d1_winter[, c("product_type", "p")], phase = "winter")
           else d1_phases[, c("phase", "product_type", "p")]
    all <- all[order(all$p), ]
    m <- nrow(all)
    all$rank <- seq_len(m)
    all$bar  <- 0.05 / (m - all$rank + 1)                 # 1번째 0.05/m, 2번째 0.05/(m-1), ...
    all$pass <- cumsum(all$p >= all$bar) == 0             # 처음 실패한 곳부터는 모두 실패
    all$holm <- pmin(1, cummax((m - all$rank + 1) * all$p)) # Holm 보정 p값
    d <- all[all$phase == input$data1_phase, ]
    fmt <- function(x) ifelse(x < .001, "< .001", sprintf("%.3f", x))
    data.frame(Rank = paste(d$rank, "of", m), Product = unname(d1_names[d$product_type]),
               `p-value` = fmt(d$p), `Must be below` = sprintf("%.4f", d$bar),
               `Holm p` = fmt(d$holm), Result = ifelse(d$pass, "Significant", "Not significant"),
               check.names = FALSE)
  }, striped = TRUE, width = "100%")

  output$data1_or_plot <- renderPlot({
    d <- d1_reg |> filter(term != "spike") |>
      mutate(group = ifelse(grepl("home_hobby", term), "Stay-home hobby", "Stockpile"),
             phase_lab = factor(d1_phase_names[phase], levels = d1_phase_names),
             chosen = phase == input$data1_phase)
    ggplot(d, aes(x = phase_lab, y = odds_ratio, color = group, alpha = chosen)) +
      geom_hline(yintercept = 1, linetype = "dashed", color = "#888888") +
      geom_pointrange(aes(ymin = or_lo, ymax = or_hi), position = position_dodge(width = 0.5), size = 0.8) +
      scale_color_manual(values = c("Stay-home hobby" = "#FF9900", "Stockpile" = "#9AA3AD"), name = NULL) +
      scale_alpha_manual(values = c(`TRUE` = 1, `FALSE` = 0.35), guide = "none") +
      labs(x = NULL, y = "Odds ratio vs blankets and cups") +
      d1_theme(is_dark()) + theme(axis.text.x = element_text(angle = 20, hjust = 1))
  }, bg = "transparent")

  # ---- 2. Our analysis, 5단계: 무엇에 대한 불만인가 ----
  # 집콕 취미형 = 급증 4주 불만 유형(12번), 사재기형 = 급증 후 5~16주 내용(13번)
  topic_names <- c(missing_parts = "Missing pieces", defect = "Broken / damaged", sticking = "Sticking",
                   thin_quality = "Thin / poor quality", price = "Price", stock = "Out of stock",
                   quality = "Poor quality", delivery = "Delivery", covid = "COVID")
  why_data <- reactive({
    pt <- input$data1_why_product
    if (d1_group[[pt]] == "Stay-home hobby") {
      d <- d1_complain |> filter(product_type == pt) |>
        transmute(topic = complaint, `2019` = share_base, `2020` = share_spike, sig = holm_p < 0.05)
    } else {
      d <- d1_content |> filter(product_type == pt, content != "new_product_share") |>
        transmute(topic = content, `2019` = share_base, `2020` = share_spike, sig = holm_p < 0.05)
    }
    d |> mutate(topic = topic_names[topic]) |>
      tidyr_long()
  })
  # 넓은 표(2019, 2020 열)를 긴 표(year, share)로 바꾸는 작은 함수 (tidyr 없이)
  tidyr_long <- function(d) {
    rbind(data.frame(topic = d$topic, year = "2019", share = d$`2019`, sig = d$sig),
          data.frame(topic = d$topic, year = "2020", share = d$`2020`, sig = d$sig))
  }

  output$data1_why_plot <- renderPlot({
    d <- why_data()
    lab <- d |> filter(year == "2020") |> mutate(txt = ifelse(sig, "*", ""))
    ggplot(d, aes(x = share * 100, y = reorder(topic, share), fill = year)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.7) +
      geom_text(data = lab, aes(label = txt), color = "#FF9900", size = 7, hjust = -0.3, vjust = 0.2,
                position = position_nudge(y = 0.18)) +
      scale_fill_manual(values = d1_col, name = NULL) +
      labs(x = "Share of reviews (%)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  output$data1_why_strip <- renderUI({
    pt <- input$data1_why_product
    if (pt == "PUZZLES") {
      r <- d1_complain |> filter(product_type == pt, complaint == "missing_parts")
      result_strip("Puzzles", paste0(round(r$share_base * 100, 1), "% -> ", round(r$share_spike * 100, 1), "%"),
                   "of reviews say pieces were missing (more than doubled)")
    } else if (d1_group[[pt]] == "Stockpile") {
      r <- d1_content |> filter(product_type == pt, content == "new_product_share")
      result_strip(d1_names[[pt]], paste0(round(r$share_neg_spike * 100), "% negative"),
                   paste0("for products first sold after the spike (substitutes), vs ",
                          round(r$share_neg_base * 100), "% for products sold before"))
    } else {
      r <- d1_complain |> filter(product_type == pt, complaint == "defect")
      result_strip(d1_names[[pt]], paste0(round(r$share_base * 100, 1), "% -> ", round(r$share_spike * 100, 1), "%"),
                   "of reviews mention broken, rusted or damaged pans")
    }
  })

  output$data1_quotes <- renderUI({
    q <- d1_quotes |> filter(product_type == input$data1_why_product)
    tagList(lapply(seq_len(nrow(q)), function(i)
      tags$blockquote(class = "accent ps-3 mb-3",
        p(class = "mb-1", paste0("\"", q$text[i], "\"")),
        p(class = "small text-body-secondary mb-0", paste0(q$rating[i], " stars, ", q$review_date[i])))))
  })

  # ---- 2. Our analysis, 2단계: 측정기 성능, 단어, LLM ----
  output$data1_perf <- renderTable({
    d1_perf |>
      mutate(Test = ifelse(grepl("50", test), "Hand labels (48)", "Held-out test (10,496)"),
             Measure = ifelse(model == "VADER", "VADER", ifelse(grepl("LLM", model), "LLM (Mistral-7B)", "Classifier"))) |>
      transmute(Test, Measure, Accuracy = accuracy, Precision = precision, Recall = recall, F1 = f1,
                AUC = ifelse(is.na(auc), "-", sprintf("%.3f", auc)))
  }, digits = 2, striped = TRUE, width = "100%")

  output$data1_words <- renderPlot({
    d <- d1_words |>
      group_by(side) |> slice_max(abs(coef), n = 10) |> ungroup() |>
      mutate(side = ifelse(coef > 0, "Negative", "Positive"))   # 계수 > 0 = 부정 쪽 단어
    ggplot(d, aes(x = coef, y = reorder(term, coef), fill = side)) +
      geom_col(width = 0.7) +
      scale_fill_manual(values = c(Negative = "#FF9900", Positive = "#9AA3AD"), name = NULL) +
      labs(x = "Weight in the classifier", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")

  output$data1_llm_plot <- renderPlot({
    d <- d1_llm |> filter(product_type == input$data1_llm_product, emotion != "Negative")
    d <- rbind(data.frame(emotion = d$emotion, year = "2019", rate = d$rate_base),
               data.frame(emotion = d$emotion, year = "2020", rate = d$rate_spike))
    ggplot(d, aes(x = rate * 100, y = reorder(emotion, rate), fill = year)) +
      geom_col(position = position_dodge(width = 0.75), width = 0.7) +
      scale_fill_manual(values = d1_col, name = NULL) +
      labs(x = "Reviews with this emotion (%)", y = NULL) +
      d1_theme(is_dark())
  }, bg = "transparent")
}
