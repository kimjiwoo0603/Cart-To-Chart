# ============================================================
# chart_why.R  (김지우)  - 그래프마다 "왜 이 그래프인가" 한 줄
# ------------------------------------------------------------
# 2026-12-06 TA 조언: AI 가 시각화를 추천했더라도 "왜 이 시각화 방법이어야 하는지" 우리가 설명할 수 있어야 함
#   -> 그래프 카드 제목 옆 ⓘ 에 마우스를 올리면 이 한 줄이 보인다.
#   글은 한국어 (2026-12-06 지우: 발표 때 팀원들이 보고 설명할 수 있게). 키(제목)는 화면 영어 제목 그대로
# 쓰는 곳: R/ui_common.R 의 plot_card() 가 제목으로 여기서 찾아서 자동으로 붙임 (제목이 같아야 함)
#          Overview 작은 그래프는 tab_data1.R 의 d1_story_card() 에서 직접 씀
# chart_axes = 그래프 위 작은 한 줄: x축, y축이 무엇인지 + 지표면 계산식 (2026-12-06 지우 요청, 화면 글이라 영어)
# Streamlit 쪽 같은 글: streamlit/why_text.py (글을 고치면 같이 고치기)
# ============================================================

chart_why <- c(
  "Share of reviews that are negative, each week (4-week average)" =
    "같은 주끼리 겹친 line chart라 negative review가 언제 늘었는지 보이고, y축을 맞추고 차이를 주황으로 칠해 두 그룹을 바로 비교할 수 있어요.",
  "Clue: how much did Google searches jump?" =
    "크기순 막대라 여섯 상품의 검색 spike를 한 줄로 비교할 수 있어요. z는 평소 검색량이 달라도 같은 기준으로 맞춘 값이에요.",
  "Change in negative reviews during each product's search spike" =
    "0에서 시작하는 막대라 상품마다 negative review가 얼마나, 어느 방향으로 변했는지 한눈에 보여요.",
  "Out of 10 truly negative reviews, how many did each tool find?" =
    "도구마다 '10개 중 몇 개 찾았나' 숫자 하나라서, 나란한 막대가 가장 공정하고 단순한 비교예요.",
  "Share of negative reviews, 2019 vs 2020 (4-week moving average)" =
    "2019년 같은 주를 겹친 line chart라 평소 계절 패턴이 빠지고, 두 선의 차이가 곧 2020년 spike의 효과예요.",
  "Negative reviews: 2019 (grey) -> 2020 (orange)" =
    "Dumbbell chart는 2019와 2020 값을 선으로 이어서, 선의 길이가 곧 변화량이고 여섯 상품을 한 그림에 담을 수 있어요.",
  "How often reviews mention each topic" =
    "주제별 막대라 리뷰 수천 개를 읽지 않아도 어떤 불만이 가장 많은지 바로 보여요.",
  "Emotions in your words (NRC dictionary)" =
    "감정마다 막대 하나라 내가 쓴 문장에 어떤 감정이 얼마나 들어 있는지 한눈에 보여요.",
  "How many stars would this person give?" =
    "예상 별점과 함께 score를 올리고 내린 단어를 보여 줘서, 모델이 왜 그렇게 판단했는지 알 수 있어요.",
  "STL: searches = trend + season + remainder" =
    "데이터를 trend·season·remainder로 나눠 같은 시간축에 쌓아서, spike 중 평소 모습(trend, season)과 진짜 surprise(remainder)를 구분해 볼 수 있어요.",
  "How many times bigger was the spring 2020 surprise?" =
    "log scale이라 0.2배부터 40배까지 한 축에 담기고, 1배 선을 넘으면 다른 해의 어떤 surprise보다 컸다는 뜻이에요.",
  "Average shoe" =
    "사진 2,000장의 평균도 사진이라 그림으로 보여 줘요. 모든 PC는 이 평균 신발과의 차이를 재요.",
  "My photo minus the average" =
    "빨강-파랑 map이라 이 사진이 평균과 어느 pixel에서 다른지 보여요. PCA가 실제로 다루는 게 이 차이예요.",
  "Catalogue on PC1 and PC2" =
    "신발마다 score가 두 개라 scatter plot이 가장 자연스럽고, 종류별 색으로 PC1·PC2만으로 종류가 나뉘는지 볼 수 있어요.",
  "What do the ends of PC1 and PC2 look like?" =
    "축 양 끝의 실제 신발을 보는 게 그 PC가 무엇을 뜻하는지 이해하는 가장 쉬운 방법이에요.",
  "The first six eigenshoes" =
    "Eigenvector는 pixel마다 weight가 있어서, 64 x 64 그림으로 그리면 신발의 어느 부분을 보는지 알 수 있어요.",
  "What does one PC change?" =
    "평균 신발에 PC 하나를 더하고 빼서, 그 PC의 효과를 숫자 대신 그림으로 보여 줘요.",
  "Is PC1 just brightness?" =
    "밝기와 PC1 score의 scatter plot이라 두 값이 얼마나 같이 움직이는지 바로 보여요.",
  "Which PC follows brightness?" =
    "PC마다 막대 하나라 correlation 크기를 비교하기 쉽고, 밝기를 따라가는 PC가 바로 눈에 띄어요.",
  "How much each PC explains" =
    "막대는 PC 하나가 설명하는 몫, 선은 누적(cumulative)이라 PC를 더 늘려도 별로 나아지지 않는 지점이 보여요.",
  "My photo as K scores" =
    "PC마다 막대 하나, 부호별 색으로 이 사진이 각 eigenshoe를 얼마나 쓰는지(사진의 레시피) 보여 줘요.",
  "Rebuilding my photo from K PCs" =
    "K를 바꿔 reconstruction한 사진을 나란히 놓아서, K가 늘 때마다 어떤 디테일이 생기는지 바로 보여요.",
  "Overall accuracy by K" =
    "K에 따른 line chart라 accuracy가 가장 높은 지점이 보이고, K = 34를 이렇게 골랐어요.",
  "Accuracy by K for each category" =
    "신발 종류마다 선 하나라, K마다 어떤 종류가 쉽고 어려운지 비교할 수 있어요.",
  "Where does the distance look?" =
    "PC마다 막대라 거리 대부분이 어느 PC에서 나오는지, 즉 검색이 실제로 무엇을 보는지 알 수 있어요.",
  "Distance vs trained models" =
    "K에 따른 선과 error bar로 검색 방법들을 같은 조건에서 비교하고, 얼마나 안정적인지도 보여 줘요.",
  "Which categories gain?" =
    "종류마다 막대를 짝지어서, 학습한 모델이 distance search보다 어디서 나아졌는지 바로 보여요.",
  "Rotate, then line up" =
    "돌린 사진을 바로 세우기 전과 후로 나란히 놓아서, 고친 효과가 눈에 보여요.",
  "Accuracy by rotation angle" =
    "각도에 따른 accuracy라 신발이 돌아갈수록 검색이 얼마나 무너지고, 바로 세우면 얼마나 회복되는지 보여요.",
  "Do we need a new PCA after lining up?" =
    "새 PCA를 쓴 경우와 안 쓴 경우를 막대 두 개로 비교해서, 예/아니오 질문에 간단히 답해요.",
  "Pixel contributions" =
    "빨강-파랑 map이라 이 사진의 score를 올리거나 내린 pixel이 어디인지 보여요."
)

chart_axes <- c(
  "Share of reviews that are negative, each week (4-week average)" =
    "x = week of the year (Feb-Jul) · y = % of that week's reviews our classifier marks negative (chance of 1-2 stars > 50%), summed over the last 4 weeks",
  "Clue: how much did Google searches jump?" =
    "x = search jump z = (2020 weekly search - mean of the same weeks in 2016-2019) / their SD, largest week in spring 2020 · y = product",
  "Change in negative reviews during each product's search spike" =
    "x = % negative in the 4 spike weeks of 2020 - % negative in the same weeks of 2019 (percentage points) · y = product",
  "Out of 10 truly negative reviews, how many did each tool find?" =
    "x = recall x 10 = (negative reviews the tool caught / all hand-labelled negative reviews) x 10 · y = tool",
  "Share of negative reviews, 2019 vs 2020 (4-week moving average)" =
    "x = week of the year · y = % of reviews marked negative, 4-week moving average (grey = 2019, orange = 2020)",
  "Negative reviews: 2019 (grey) -> 2020 (orange)" =
    "x = % of reviews marked negative in the chosen period (grey dot = same weeks of 2019, orange dot = 2020) · y = product",
  "How often reviews mention each topic" =
    "x = % of reviews that mention the topic (grey = same weeks of 2019, orange = 2020) · y = complaint topic",
  "Emotions in your words (NRC dictionary)" =
    "x = number of words in your review that the NRC dictionary links to each emotion · y = emotion",
  "How many stars would this person give?" =
    "x = each word's push in the classifier (weight x TF-IDF; + = towards 1-2 stars) · y = word",
  "STL: searches = trend + season + remainder" =
    "x = month (2015-2025) · y = Google Trends index (0-100, monthly mean of weekly values); each panel has its own scale",
  "How many times bigger was the spring 2020 surprise?" =
    "x = biggest remainder in Mar-Jun 2020 / biggest remainder in any non-2020 month (log scale; 1 = equal) · y = product",
  "Average shoe" =
    "Each pixel = mean brightness of that pixel over the 2,000 catalogue photos (dark = most shoes cover it)",
  "My photo minus the average" =
    "Each pixel = my photo's brightness - the average shoe's (red = brighter, blue = darker, white = same)",
  "Catalogue on PC1 and PC2" =
    "x = PC1 score · y = PC2 score (score = photo minus average, projected onto that eigenshoe); colour = category",
  "What do the ends of PC1 and PC2 look like?" =
    "Real catalogue shoes with the lowest (left) and highest (right) score on the chosen PC",
  "The first six eigenshoes" =
    "Each pixel = that PC's weight (loading) for the pixel: red = positive, blue = negative, white = about 0",
  "What does one PC change?" =
    "Average shoe - 2 SD of the PC (left) and + 2 SD (right); the change between them is what the PC captures",
  "Is PC1 just brightness?" =
    "x = photo brightness (mean of 4,096 pixels) · y = PC1 score; one dot = one catalogue shoe",
  "Which PC follows brightness?" =
    "x = PC · y = |r|, the size of the correlation between photo brightness and that PC's scores (error bar = 95% CI)",
  "How much each PC explains" =
    "x = PC · y = variance explained (%) = that PC's eigenvalue / sum of all eigenvalues; line = running total",
  "My photo as K scores" =
    "x = PC (1 to K) · y = my photo's score on that PC (red = positive, blue = negative)",
  "Rebuilding my photo from K PCs" =
    "Each picture = average shoe + sum of the first K scores x eigenshoes; % = variance kept with K PCs",
  "Overall accuracy by K" =
    "x = K (number of PCs used) · y = leave-one-out accuracy (%) = share of the 2,000 shoes whose category was predicted right",
  "Accuracy by K for each category" =
    "x = K (number of PCs) · y = leave-one-out accuracy (%) within each category",
  "Where does the distance look?" =
    "x = PC · grey = % of the Euclidean distance (K = 34) from that PC · orange = eta squared, % of that PC explained by category",
  "Distance vs trained models" =
    "x = K (number of PC scores used) · y = 5-fold cross-validated accuracy (%); error bar = +-1 SD over the 5 folds",
  "Which categories gain?" =
    "x = category · y = accuracy (%) at K = 34 for kNN-5 distance search vs the neural network (MLP)",
  "Rotate, then line up" =
    "Top: the chosen photo rotated by each angle · bottom: the same photo after lining it up again",
  "Accuracy by rotation angle" =
    "x = rotation of the search photo (degrees) · y = category accuracy (%) over 600 rotated catalogue photos",
  "Do we need a new PCA after lining up?" =
    "x = rotation (degrees) · y = category accuracy (%), same lined-up photos with the original PCA vs a new PCA",
  "Pixel contributions" =
    "Each pixel = (photo - average) x that pixel's weight on the PC; red pushes the score up, blue pushes it down"
)
