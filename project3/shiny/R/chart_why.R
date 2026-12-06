# ============================================================
# chart_why.R  (김지우)  - 그래프·수식·용어 한국어 도움말 (마우스를 올리면 보임)
# ------------------------------------------------------------
# 2026-12-06 TA 조언: AI 가 시각화를 추천했더라도 "왜 이 시각화 방법이어야 하는지" 우리가 설명할 수 있어야 함
# 2026-12-06 지우: 도움말은 한국어로 (발표 때 팀원들이 보고 설명할 수 있게), 주요 영단어는 그대로
#   그래프마다 4칸: 그래프(무슨 그래프) / 축(x, y 가 무엇) / 왜(왜 여기서 이 그래프) / 결론(무엇을 알 수 있나)
#
# chart_why   그래프 카드 제목 옆 ⓘ 도움말. 키 = 화면의 영어 제목 그대로
#             쓰는 곳: R/ui_common.R 의 plot_card() 가 제목으로 찾아서 자동으로 붙임 (제목이 같아야 함)
#                      카드가 아닌 곳은 why_title("제목") 으로 직접 붙임 (Data 1 Overview, 펼쳐 보기 안 그래프 등)
# chart_axes  그래프 위 작은 한 줄: x, y 가 무엇인지 + 지표면 계산식 (화면 글이라 영어)
# fx_ko       Explain PCA / Terms 의 수식 아래 "What this formula says" ⓘ 한 줄. 수식 글자 일부(fixed)로 찾음
# terms_ko    Terms 용어 이름 옆 ⓘ 한국어 설명
# Streamlit 쪽 같은 글: streamlit/why_text.py (글을 고치면 같이 고치기)
# ============================================================

why_labels <- c(kind = "그래프", axes = "축", why = "왜", so = "결론")

chart_why <- list(
  "Share of reviews that are negative, each week (4-week average)" = c(
    kind = "2019년과 2020년 같은 주를 겹친 line chart예요 (Overview 작은 그래프 2개).",
    axes = "x = 2월~7월의 주, y = 그 주 리뷰 중 negative 비율(%, 최근 4주 평균). 회색 = 2019, 주황 = 2020.",
    why  = "1년 전 같은 주와 겹쳐야 계절 효과가 빠지고, 두 그래프의 y축을 같게 맞춰서 hobby와 stockpile을 바로 비교할 수 있어요.",
    so   = "Spike 띠는 둘 다 3월이라 비슷해 보여요 (화장지 3/1, 퍼즐 3/15 시작). 차이는 주황 칠이 생기는 때예요. 퍼즐은 spike 안에서 바로 늘고, 화장지는 5-16주 뒤에 늘어요."),
  "Clue: how much did Google searches jump?" = c(
    kind = "크기순으로 정렬한 가로 bar chart예요.",
    axes = "x = 검색 급증 z (2020년 봄 가장 큰 주가 2016-2019년 같은 주 평균보다 SD 몇 개만큼 높은지), y = 상품.",
    why  = "상품마다 평소 검색량이 달라서 z로 같은 기준에 맞췄고, 크기순 막대라 순위가 한눈에 보여요.",
    so   = "화장지(z 53)와 wipes(17)가 압도적이고, 퍼즐·baking pan은 7 정도, blanket·cup은 2-3이에요. 퀴즈 질문: 검색이 가장 크게 뛴 상품이 불만도 가장 늘었을까요?"),
  "Change in negative reviews during each product's search spike" = c(
    kind = "0에서 시작하는 가로 bar chart예요 (퀴즈 정답).",
    axes = "x = spike 4주 동안 negative 비율 변화 (2020 - 2019 같은 주, %p), y = 상품.",
    why  = "0을 기준으로 막대가 뻗어서 늘었는지 줄었는지 방향과 크기를 바로 읽을 수 있어요.",
    so   = "가장 크게 늘어난 건 검색이 가장 크게 뛴 화장지가 아니라 퍼즐과 baking pan(hobby goods)이에요. 검색 spike 크기와 불만 크기는 달라요."),
  "Out of 10 truly negative reviews, how many did each tool find?" = c(
    kind = "도구별 recall을 나란히 놓은 bar chart예요.",
    axes = "x = 진짜 negative 리뷰 10개 중 찾아낸 개수 (recall x 10, 둘이 손으로 라벨한 화장지 리뷰 48개 기준), y = 도구.",
    why  = "도구마다 숫자가 하나라서, 같은 기준으로 나란히 놓은 막대가 가장 공정하고 단순한 비교예요.",
    so   = "우리 classifier는 10개 중 8개를 찾았고, VADER와 LLM은 4개 정도만 찾았어요. 그래서 classifier를 main measure로 썼어요."),
  "Share of negative reviews, 2019 vs 2020 (4-week moving average)" = c(
    kind = "1년 전 같은 주를 겹친 line chart예요 (상품을 고르거나 6개를 한꺼번에 볼 수 있어요).",
    axes = "x = 주(week), y = negative 리뷰 비율(%, 4주 이동평균). 회색 = 2019, 주황 = 2020, 주황 띠 = 그 상품의 spike 4주.",
    why  = "같은 주끼리 비교해야 계절 효과가 빠지고, 두 선 사이 간격이 곧 2020년 spike의 효과예요.",
    so   = "Hobby goods(퍼즐, baking pan)는 spike 띠 안에서 바로 벌어지고, stockpile goods(화장지, wipes)는 약 한 달 뒤에 벌어져요. Blanket과 cup은 조금만 올라요."),
  "Negative reviews: 2019 (grey) -> 2020 (orange)" = c(
    kind = "Dumbbell chart예요 (두 점을 선으로 이은 그림).",
    axes = "x = 고른 기간의 negative 비율(%). 회색 점 = 2019 같은 주, 주황 점 = 2020. y = 상품.",
    why  = "선 길이가 곧 변화량이라서, 여섯 상품의 before -> after를 한 그림에서 비교할 수 있어요.",
    so   = "Spike 4주에는 hobby goods의 선이 길고, 5-16주 뒤에는 stockpile goods의 선이 길어져요. 위의 기간 버튼을 바꿔 가며 보면 돼요."),
  "How often reviews mention each topic" = c(
    kind = "불만 주제별 가로 bar chart예요 (2019 회색, 2020 주황).",
    axes = "x = 그 주제를 말한 리뷰 비율(%), y = 불만 주제.",
    why  = "리뷰 수천 개를 읽지 않아도, 어떤 불만이 늘었는지 막대 길이로 바로 비교할 수 있어요.",
    so   = "Hobby goods는 missing pieces 같은 product 자체 불만이 늘었고 (퍼즐 7% -> 20%), stockpile goods는 out of stock, delivery 같은 buying 불만이 늘었어요."),
  "Emotions in your words (NRC dictionary)" = c(
    kind = "NRC 감정 사전으로 센 감정별 가로 bar chart예요.",
    axes = "x = 내 리뷰에서 그 감정과 연결된 단어 수, y = 감정 8개 (Plutchik).",
    why  = "감정마다 막대가 하나라서, 내가 쓴 문장에 어떤 감정이 얼마나 들어 있는지 한눈에 보여요.",
    so   = "주황 = negative 감정이에요. 단어만 세는 사전 방식이라 not, never 바로 뒤 단어만 건너뛰고, 문맥은 이해하지 못해요."),
  "How many stars would this person give?" = c(
    kind = "예상 별점과 단어별 영향 bar chart예요.",
    axes = "x = 단어가 점수를 민 정도 (weight x TF-IDF, + = 1-2 stars 쪽), y = 단어.",
    why  = "별점만 보여 주면 이유를 알 수 없어서, 점수를 올리고 내린 단어를 같이 보여 줘요.",
    so   = "모델이 어떤 단어 때문에 그렇게 판단했는지 확인할 수 있어요. 2018년 리뷰로 학습한 ridge regression이고, 평균 오차는 0.52 stars예요."),
  "How one review gets its score" = c(
    kind = "Waterfall chart예요 (점수가 더해지는 순서대로 쌓은 막대).",
    axes = "x = 절편 -> 영향이 큰 단어 6개 -> 나머지 단어 -> 합계, y = score(log odds). 주황 = 점수를 올림, 회색 = 내림.",
    why  = "Logistic regression은 단어 weight를 더하는 모델이라서, 더해지는 과정을 그대로 쌓아 보여 주는 waterfall이 가장 정직한 설명이에요.",
    so   = "missing 같은 단어가 점수를 올리고 great 같은 단어가 내려요. 마지막 합계가 오른쪽 그래프의 x값이 돼요."),
  "From score to chance of 1-2 stars" = c(
    kind = "Logistic(sigmoid) curve 위에 예시 리뷰를 점으로 찍은 그래프예요.",
    axes = "x = 합계 score(log odds), y = 1-2 stars일 확률. 점선 = 50% 기준.",
    why  = "점수를 확률로 바꾸는 함수 자체를 그려서, 예시가 50% 선을 넘는지 바로 보여 줘요.",
    so   = "이 예시는 약 65%라서 negative로 셌어요. 점수가 클수록 확률이 1에 가까워지지만 절대 넘지는 않아요."),
  "Words the classifier relies on most" = c(
    kind = "부호에 따라 양쪽으로 갈라지는 가로 bar chart예요.",
    axes = "x = classifier의 weight (+ = 1-2 stars 쪽, - = 4-5 stars 쪽), y = 단어 (양쪽 10개씩).",
    why  = "weight 부호로 색을 나눠서, 어떤 단어가 어느 쪽으로 얼마나 미는지 순위를 한눈에 볼 수 있어요.",
    so   = "not, disappointed, disappointing이 가장 negative 쪽이고 great, love, perfect가 가장 positive 쪽이에요. 사람의 직관과 맞아서 모델을 믿을 수 있어요."),
  "LLM emotions by product" = c(
    kind = "감정별로 2019년과 2020년 막대를 붙인 grouped bar chart예요.",
    axes = "x = LLM(Mistral-7B)이 그 감정을 찾은 리뷰 비율(%), y = 감정. 회색 = 2019, 주황 = 2020 spike.",
    why  = "같은 감정끼리 두 해 막대를 붙여서 변화만 바로 비교할 수 있어요.",
    so   = "상품·기간마다 100개 표본이라 큰 변화만 유의해요 (baking pan joy 87% -> 72%, p = .014). baseline이라서 결론에는 classifier를 썼어요."),
  "Odds ratio vs blankets and cups" = c(
    kind = "점과 95% 신뢰구간을 그린 forest plot이에요.",
    axes = "x = 기간 (8주 전 / spike 4주 / 5-16주 뒤 / 17-30주 뒤), y = odds ratio (그룹의 2020/2019 변화를 blanket·cup 변화로 나눈 값). 점선 1 = 추가 변화 없음.",
    why  = "2020년엔 모든 상품이 조금 더 negative였어서 그만큼을 빼고 봐야 해요. 신뢰구간이 1을 걸치지 않으면 우연이 아닐 가능성이 커요.",
    so   = "Spike 4주에는 hobby goods만 1.40으로 높고 (p = .001), stockpile goods는 0.92로 차이가 없어요. 5-16주 뒤에는 stockpile goods도 1.30으로 올라와요."),
  "STL: searches = trend + season + remainder" = c(
    kind = "4단으로 쌓은 시계열 그래프예요 (원자료 = trend + season + remainder).",
    axes = "x = 월 (2015-2025), y = Google Trends index (0-100, 주별 값의 월평균). 패널마다 눈금이 다르고, 주황 띠 = 2020년 봄.",
    why  = "검색량을 세 부분으로 나눠 같은 시간축에 쌓아서, 평소 모습(trend, season)과 진짜 surprise(remainder)를 구분할 수 있어요.",
    so   = "화장지와 wipes는 2020년 봄 remainder가 11년 중 압도적으로 튀어요. Blanket은 매년 겨울 season이 커서 2020년 봄이 특별하지 않아요."),
  "Another way: differencing" = c(
    kind = "차분(differencing) 값을 그린 line chart예요.",
    axes = "x = 월, y = 이번 달 - 지난달 (1-month) 또는 이번 달 - 작년 같은 달 (12-month). 0선 = 변화 없음, 주황 띠 = 2020년 봄.",
    why  = "STL과 비교하려는 더 단순한 방법이라서, 같은 시간축의 line으로 그렸어요.",
    so   = "2020년 봄 spike는 보이지만, 12-month difference는 2021년 봄에 반대로 큰 음수(되돌림)가 생겨요. 그래서 surprise만 따로 보기엔 STL이 더 깔끔해요."),
  "How many times bigger was the spring 2020 surprise?" = c(
    kind = "log scale 가로 bar chart예요.",
    axes = "x = 2020년 3-6월의 가장 큰 remainder / 2020년이 아닌 달의 가장 큰 remainder (몇 배, log scale, 점선 1 = 같음), y = 상품.",
    why  = "0.2배부터 40배까지 한 축에 담으려고 log scale을 썼어요. 1배 선을 넘으면 다른 해의 어떤 surprise보다 컸다는 뜻이에요.",
    so   = "Wipes 43배, 화장지 38배로 stockpile goods가 압도적이에요. Hobby goods는 3-6배, blanket과 cup은 1배 미만이에요."),
  "Why these dates? Negative reviews after the jump in 2020" = c(
    kind = "구간마다 가로 선분을 그린 timeline chart예요.",
    axes = "x = 날짜 (내가 고른 검색 급증 날짜부터 몇 주 뒤), y = negative 리뷰 변화 (2020 - 2019 같은 주, %p). 주황 = 내 상품 종류, 회색 = 평소 상품(Steady), 옅은 주황 띠 = complaint peak.",
    why  = "체크리스트 날짜가 어디서 왔는지 보여 주려고, 2020년 실제 구간별 평균을 내가 고른 날짜 위로 옮겨 그렸어요.",
    so   = "Hobby goods는 급증 직후, stockpile goods는 5-16주 뒤가 peak예요. 그 전에 준비하라는 뜻이에요. 상품 2개 평균이라 예측이 아니라 rule of thumb이에요."),
  "How is the first job decided?" = c(
    kind = "Flowchart예요 (위에서 아래로 yes/no 질문 4개).",
    axes = "축은 없어요. 주황 = 지금 입력한 답이 지나가는 길.",
    why  = "규칙이 if-then이라서, 순서대로 따라가는 flowchart가 가장 이해하기 쉬워요.",
    so   = "검색 z가 3 미만이면 Keep watching, 쟁여 두는 상품이면 Supply, 오래 쓰는 취미 상품이면 Quality부터 챙겨요."),
  "Selected photo" = c(
    kind = "64 x 64 흑백 사진이에요.",
    axes = "축은 없어요. 카탈로그나 Self-check에서 고른, 검색할 사진이에요 (0 = 검정, 255 = 흰색).",
    why  = "무엇을 검색하는지 먼저 보여 줘야 오른쪽 결과와 눈으로 비교할 수 있어요.",
    so   = "이 사진을 K개 score로 바꿔서 가장 가까운 신발을 찾아요."),
  "Best match" = c(
    kind = "카탈로그 사진 1장이에요.",
    axes = "축은 없어요. K개 PC score 사이 거리가 가장 가까운 카탈로그 신발이에요.",
    why  = "고른 사진 옆에 두어서 정말 닮았는지 눈으로 바로 확인할 수 있어요.",
    so   = "닮아 보이면 PCA score가 모양을 잘 잡은 것이고, 아니면 밝기 같은 다른 차이에 끌린 거예요 (Explain PCA 7단계 Where does the distance look? 참고)."),
  "Rebuilt photo" = c(
    kind = "Reconstruction으로 다시 만든 사진이에요.",
    axes = "축은 없어요. 평균 신발 + 앞 K개 score x eigenshoe로 만든 그림이에요.",
    why  = "검색이 실제로 보는 정보가 딱 이만큼이라는 걸 보여 줘요.",
    so   = "흐릿해도 신발 종류가 알아보이면, K개 score만으로 검색하기에 충분하다는 뜻이에요."),
  "Top 5 closest shoes" = c(
    kind = "거리 순으로 놓은 사진 5장이에요.",
    axes = "왼쪽부터 가까운 순서, 사진 아래 = 카탈로그 id · 거리.",
    why  = "예측은 5장 다수결이라서, 5장을 다 보여 줘야 왜 그 종류로 예측했는지 알 수 있어요.",
    so   = "5장 중 가장 많은 종류가 예측 결과예요. 동점이면 그중 가장 가까운 신발의 종류로 정해요."),
  "Pixel contributions" = c(
    kind = "빨강-파랑 diverging map이에요.",
    axes = "각 pixel = (사진 - 평균 신발) x 그 pixel의 PC weight. 모두 더하면 그 PC의 score예요.",
    why  = "Score 하나를 pixel 단위로 쪼개서, 사진의 어느 부분이 score를 올리고 내렸는지 보여 줘요.",
    so   = "빨강이 많으면 score가 +, 파랑이 많으면 -예요. PC 번호를 바꿔 가며 각 PC가 신발의 어느 부분을 보는지 비교해 보세요."),
  "Average shoe" = c(
    kind = "64 x 64 흑백 그림이에요.",
    axes = "각 pixel = 카탈로그 2,000장에서 그 pixel의 평균 밝기 (어두울수록 많은 신발이 그 자리를 덮어요).",
    why  = "평균도 사진이라 그림으로 보여 주는 게 가장 직관적이고, 모든 PC는 이 평균과의 차이를 재요.",
    so   = "밑창과 아랫부분이 가장 진하고, 뒤쪽의 흐린 모양은 boots에서 와요. 네 종류를 섞은 평균이라 실제로 이렇게 생긴 신발은 없어요."),
  "My photo minus the average" = c(
    kind = "빨강-파랑 diverging map이에요.",
    axes = "각 pixel = 내 사진 밝기 - 평균 신발 밝기 (빨강 = 더 밝음, 파랑 = 더 어두움, 흰색 = 같음).",
    why  = "0을 흰색으로 둔 diverging 색이라 평균보다 어느 쪽으로 다른지 방향까지 보여요. PCA가 실제로 다루는 게 이 차이예요.",
    so   = "색이 넓게 칠해질수록 평균과 먼 신발이에요. 주로 발목 높이와 전체 밝기가 다른데, 이게 다음 단계의 PC1과 PC2예요."),
  "What is a PC score? (2-pixel toy)" = c(
    kind = "Pixel 2개짜리 장난감 예시 scatter plot 두 개예요.",
    axes = "왼쪽: x, y = pixel 1, pixel 2 값 (평균을 뺀 값). 오른쪽: x = PC1 score, y = PC2 score.",
    why  = "4,096차원은 그릴 수 없어서 2차원으로 줄여, score가 축에 수직으로 내린 좌표라는 걸 눈으로 보여 줘요.",
    so   = "PCA는 점을 옮기지 않고 읽는 축만 돌려요. 아래 score map은 이걸 2,000장 전체에 한 그림이에요."),
  "Catalogue on PC1 and PC2" = c(
    kind = "Scatter plot이에요 (점 하나 = 신발 하나, 종류별 색).",
    axes = "x = PC1 score, y = PC2 score (score = 평균을 뺀 사진을 eigenshoe에 투영한 값). 금색 원 = 고른 사진.",
    why  = "신발마다 score가 두 개라 scatter plot이 가장 자연스럽고, 색으로 PC1, PC2만으로 종류가 나뉘는지 볼 수 있어요.",
    so   = "Boots는 위쪽으로 확실히 떨어지고 (92%가 PC2 > 0), 나머지 셋은 아래에서 겹쳐요. PC 2개로는 부족해서 K를 더 늘려요."),
  "What do the ends of PC1 and PC2 look like?" = c(
    kind = "실제 사진을 양 끝 5장씩 놓은 그림이에요.",
    axes = "윗줄 = 고른 PC의 score가 가장 낮은 5장, 아랫줄 = 가장 높은 5장 (사진 아래 숫자 = score).",
    why  = "축 양 끝의 실제 신발을 보는 게 그 PC가 무엇을 뜻하는지 이해하는 가장 쉬운 방법이에요.",
    so   = "PC1은 밝고 얇은 신발 <-> 어둡고 넓은 신발, PC2는 납작한 신발 <-> 발목까지 오는 신발이에요."),
  "The first six eigenshoes" = c(
    kind = "빨강-파랑 map 6장이에요.",
    axes = "각 pixel = 그 PC의 weight(loading). 빨강 = +, 파랑 = -, 흰색 = 0에 가까움. % = 그 PC의 설명 비율.",
    why  = "Eigenvector는 pixel마다 weight가 있어서, 64 x 64 그림으로 그리면 신발의 어느 부분을 보는지 알 수 있어요.",
    so   = "PC1은 거의 한 색이라 신발 전체 밝기를, PC2는 발목과 앞·뒤꿈치가 반대 색이라 높이 vs 길이를 봐요. PC3부터는 작은 부분만 바꿔요."),
  "What does one PC change?" = c(
    kind = "평균 신발에 PC를 빼고 더한 그림 두 장이에요.",
    axes = "왼쪽 = 평균 - 2 SD x eigenshoe, 오른쪽 = 평균 + 2 SD x eigenshoe.",
    why  = "PC를 숫자 대신 그림으로 보여 줘서, score가 높아지면 신발이 어떻게 변하는지 바로 보여요.",
    so   = "PC1과 PC2는 아예 다른 종류처럼 변하고, PC4-6은 작고 국소적인 변화라 설명 비율도 작아요."),
  "Is PC1 just brightness?" = c(
    kind = "Scatter plot과 직선 fit이에요.",
    axes = "x = 사진 밝기 (4,096 pixel 평균), y = PC1 score. 점 하나 = 카탈로그 신발 하나.",
    why  = "두 값이 같이 움직이는지는 scatter plot이 가장 잘 보여 주고, 직선과 r로 얼마나 강한지 확인해요.",
    so   = "r = -0.94라서 PC1 차이의 약 89%가 밝기로 설명돼요. 나머지 11%는 주로 모양이에요."),
  "Which PC follows brightness?" = c(
    kind = "95% 신뢰구간 error bar가 있는 bar chart예요.",
    axes = "x = PC, y = |r| (사진 밝기와 그 PC score의 상관 크기).",
    why  = "PC마다 막대가 하나라 상관 크기를 비교하기 쉽고, 신뢰구간으로 우연인지도 같이 봐요.",
    so   = "PC1만 압도적으로 커서, 밝기 정보는 거의 PC1에 모여 있어요."),
  "How much each PC explains" = c(
    kind = "Scree plot이에요 (막대 + 누적 선).",
    axes = "x = PC, y = 설명 비율(%) = 그 PC의 eigenvalue / 전체 eigenvalue 합. 선 = 누적.",
    why  = "막대는 PC 하나의 몫, 선은 누적이라, PC를 더 늘려도 별로 나아지지 않는 지점(elbow)이 보여요.",
    so   = "PC1이 30%, PC1+2가 46%, 34개면 82%예요. 4,096 pixel 대신 수십 개 score로 대부분의 정보를 지켜요."),
  "My photo as K scores" = c(
    kind = "PC별 bar chart예요 (부호별 색).",
    axes = "x = PC 1 ~ K, y = 내 사진의 그 PC score (빨강 = +, 파랑 = -).",
    why  = "이 사진이 각 eigenshoe를 얼마나 쓰는지, 즉 사진의 recipe를 한 줄로 보여 줘요.",
    so   = "앞쪽 PC 막대가 대체로 길어요. 막대 모양이 비슷한 두 사진이 Shoe Search의 look-alike예요."),
  "Rebuilding my photo from K PCs" = c(
    kind = "K를 바꿔 다시 만든 사진을 나란히 놓은 그림이에요.",
    axes = "각 그림 = 평균 + 앞 K개 score x eigenshoe, % = K개 PC가 지키는 분산 비율.",
    why  = "K만 바꿔서 나란히 놓으니, K가 늘 때마다 어떤 디테일이 생기는지 바로 보여요.",
    so   = "K = 5(60%)면 종류가 보이고, 34(82%)면 윤곽이 선명해져요. 끈이나 무늬는 100개로도 안 나오지만 종류 판별엔 필요 없어요."),
  "Overall accuracy by K" = c(
    kind = "Line chart예요.",
    axes = "x = K (쓴 PC 수), y = leave-one-out accuracy(%) = 2,000장 중 종류를 맞힌 비율.",
    why  = "K에 따라 어떻게 변하는지는 line이 가장 잘 보여 주고, 가장 높은 지점을 바로 찾을 수 있어요.",
    so   = "K = 34에서 75.5%로 가장 높아서 K = 34를 골랐어요. Cosine도 거의 같아서, 거리 방식보다 K가 더 중요해요."),
  "Accuracy by K for each category" = c(
    kind = "종류마다 선 하나인 line chart예요.",
    axes = "x = K, y = 종류별 leave-one-out accuracy(%).",
    why  = "전체 정확도 뒤에 숨은 종류별 차이를 보려고 종류마다 선을 따로 그렸어요.",
    so   = "Boots는 PC 2개만으로 81%인데 sandals는 58%에 머물러요. K를 늘린다고 모든 종류가 좋아지지는 않아요."),
  "Where does the distance look?" = c(
    kind = "회색·주황 막대를 짝지은 bar chart예요.",
    axes = "x = PC1 ~ PC10. 회색 = 거리(K = 34) 중 그 PC가 차지하는 몫(%), 주황 = eta squared (그 PC를 종류가 설명하는 비율).",
    why  = "거리가 어느 PC에서 나오는지와 그 PC가 종류를 얼마나 아는지를 나란히 놓아서 둘이 어긋나는 걸 보여 줘요.",
    so   = "거리의 37%가 PC1(밝기)에서 나오는데 PC1은 종류 정보가 적고, 종류를 가장 잘 아는 PC2는 19%뿐이에요. 그래서 밝기가 비슷한 다른 종류가 가깝게 잡혀요."),
  "Distance vs trained models" = c(
    kind = "Error bar가 있는 line chart예요.",
    axes = "x = K, y = 5-fold cross-validation accuracy(%). Error bar = fold 5개의 ±1 SD.",
    why  = "검색 방법들을 같은 K, 같은 fold에서 비교하고, error bar로 얼마나 안정적인지도 보여 줘요.",
    so   = "K = 34에서 MLP 76.3%, 지금 쓰는 kNN 72.9%이고 LDA와 logistic regression은 더 낮아요. 종류 사이 경계가 직선이 아니라는 뜻이에요."),
  "Which categories gain?" = c(
    kind = "종류별로 막대를 짝지은 bar chart예요.",
    axes = "x = 종류, y = K = 34의 accuracy(%). kNN-5 (지금 검색) vs MLP (neural network).",
    why  = "같은 종류끼리 막대를 붙여서 MLP가 어디서 나아졌는지 바로 보여요.",
    so   = "Sandals가 54% -> 68%로 가장 많이 올랐고, boots는 원래 93%라 거의 그대로예요."),
  "Rotate, then line up" = c(
    kind = "사진 두 줄 비교예요.",
    axes = "윗줄 = 각도별로 돌린 사진, 아랫줄 = 다시 바로 세운(line up) 사진.",
    why  = "고치기 전과 후를 나란히 놓아서 효과가 눈에 보여요.",
    so   = "어느 각도든 바로 세우면 거의 같은 모양이 돼서, 검색이 사진 기울기에 상관없어져요."),
  "Accuracy by rotation angle" = c(
    kind = "Line chart예요.",
    axes = "x = 회전 각도(도), y = 종류 accuracy(%) (돌린 카탈로그 사진 600장 기준). 점선 = 찍기 25%.",
    why  = "각도에 따라 얼마나 무너지는지 연속으로 보여 주려고 line chart를 썼어요.",
    so   = "지금 PCA는 15도만 돌려도 77% -> 55%, 90도에선 12%로 찍기보다 못해요. Line up하면 모든 각도에서 73-75%를 지켜요."),
  "Do we need a new PCA after lining up?" = c(
    kind = "막대 두 개를 비교한 bar chart예요.",
    axes = "x = 회전 각도, y = 종류 accuracy(%). 주황 = line up 후 새로 계산한 PCA, 회색 = 원래 PCA.",
    why  = "예/아니오 질문이라 두 막대를 비교하는 게 가장 간단해요.",
    so   = "새 PCA가 약 74%, 원래 PCA가 약 66%예요. 바로 세운 사진은 모양이 달라져서 PCA를 다시 계산해야 해요.")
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
    "Each pixel = (photo - average) x that pixel's weight on the PC; red pushes the score up, blue pushes it down",
  "How one review gets its score" =
    "x = intercept, the 6 strongest words, other words, total · y = score (log odds); orange = pushes towards 1-2 stars, grey = away",
  "From score to chance of 1-2 stars" =
    "x = total score (log odds) · y = chance of 1-2 stars = 1 / (1 + e^(-score)); dashed = 50% cut-off",
  "Words the classifier relies on most" =
    "x = weight in the classifier (+ = towards 1-2 stars) · y = word (10 strongest on each side)",
  "LLM emotions by product" =
    "% of reviews where the LLM found the emotion (grey = 2019, orange = 2020 spike weeks) · y = emotion",
  "Odds ratio vs blankets and cups" =
    "x = period around the spike · y = odds ratio = (group odds 2020 / 2019) / (blankets and cups odds 2020 / 2019); bar = 95% CI, 1 = no extra change",
  "Another way: differencing" =
    "x = month · y = this month - last month (1-month) or this month - same month last year (12-month), index points",
  "Why these dates? Negative reviews after the jump in 2020" =
    "x = date (weeks after your search jump) · y = % negative, 2020 minus same weeks of 2019 (points), mean of 2 products per group",
  "How is the first job decided?" =
    "No axes: 4 yes/no questions from top to bottom; orange = the path your answers take",
  "Selected photo" =
    "64 x 64 grey-scale photo (0 = black, 255 = white)",
  "Best match" =
    "The catalogue photo with the smallest distance between K PC scores",
  "Rebuilt photo" =
    "Average shoe + sum of the first K scores x eigenshoes",
  "Top 5 closest shoes" =
    "Left to right = closest first; under each photo: catalogue id · distance",
  "What is a PC score? (2-pixel toy)" =
    "Left: x, y = pixel 1 and pixel 2 (centered) · Right: x = PC1 score, y = PC2 score"
)

# 수식 설명: list(c(수식 글자 일부, 설명), ...)  위에서부터 처음 맞는 것을 씀 (더 긴 것을 먼저)
fx_ko <- list(
  c("\\bar{x} = \\frac{1}{n} \\sum_{i=1}^{n} x_i",
    "평균 신발: 2,000장 사진을 pixel마다 더해서 n으로 나눈 값이에요."),
  c("\\tilde{x}_i = x_i - \\bar{x}",
    "Centering: 모든 사진에서 평균 신발을 빼요. 오른쪽 X̃는 그 2,000장을 2,000 x 4,096 행렬 하나로 쌓은 거예요."),
  c("z_{ij} = \\langle \\tilde{x}_i, v_j \\rangle",
    "Score: 평균을 뺀 사진과 eigenshoe를 pixel마다 곱해서 더한 값(내적)이에요. 그 PC 축 위의 좌표예요."),
  c("Z = \\tilde{X} V",
    "모든 신발의 모든 score를 행렬 곱셈 한 번으로 계산해요 (행 = 신발, 열 = PC)."),
  c("S = \\frac{1}{n-1} \\tilde{X}^{\\top} \\tilde{X}",
    "Covariance matrix: pixel 두 개가 신발마다 얼마나 같이 움직이는지 모은 4,096 x 4,096 표예요."),
  c("S\\, v_j = \\lambda_j v_j",
    "Eigenvector v = S를 곱해도 방향이 안 바뀌는 방향(eigenshoe), eigenvalue λ = 그 방향의 분산이에요. λ가 큰 순서로 PC1, PC2..."),
  c("v_1 = \\arg\\max",
    "PC1 = score의 분산이 가장 커지는 방향이고, 다음 PC들은 앞 PC와 모두 직각이에요 (겹치는 정보 없음)."),
  c("\\text{explained}_j = \\frac{\\lambda_j}{\\sum_{k} \\lambda_k}, \\qquad",
    "왼쪽: PC 하나가 전체 분산에서 차지하는 비율. 오른쪽: 평균 신발에 그 PC를 2 SD만큼 빼고 더한 그림(What does one PC change?)."),
  c("\\text{explained}_j = \\frac{\\lambda_j}{\\sum_k \\lambda_k}",
    "PC 하나가 전체 분산(신발 사이 차이)에서 차지하는 비율이에요."),
  c("z_j = \\langle x - \\bar{x}, v_j \\rangle",
    "내 사진의 score K개: 평균을 뺀 사진을 eigenshoe K개에 각각 투영해요 (4,096개 숫자 -> K개)."),
  c("d(x, x_i) = \\lVert z - z_i \\rVert",
    "Euclidean distance: 두 사진의 score 차이를 제곱해서 더하고 루트를 씌운 값이에요. 작을수록 닮았어요."),
  c("\\hat{x}^{(K)} = \\bar{x} + \\sum_{j=1}^{K} z_j\\, v_j",
    "Reconstruction: 평균 신발에 (score x eigenshoe)를 앞 K개만 더해서 사진을 다시 만들어요."),
  c("\\frac{\\lambda_1 + \\dots + \\lambda_K}{\\sum",
    "앞 K개 PC가 지키는 분산 비율이에요 (K = 34면 82%)."),
  c("\\text{Acc}(K) = \\frac{1}{n} \\sum_{i=1}^{n} \\mathbf{1}\\big[\\hat{y}_i^{(K)} = y_i\\big], \\qquad K^{*}",
    "Accuracy = n장 중 예측 종류가 정답과 같은 비율 (1[ ]은 맞으면 1, 틀리면 0). K* = accuracy가 가장 높은 K = 34."),
  c("\\text{Acc}(K) = \\frac{1}{n} \\sum_{i=1}^{n} \\mathbf{1}\\big[\\hat{y}_i^{(K)} = y_i\\big] \\]",
    "Accuracy = n장 중 예측 종류가 정답과 같은 비율이에요 (1[ ]은 맞으면 1, 틀리면 0)."),
  c("K^{*} = \\arg\\max_{K \\in",
    "1부터 100까지 중 accuracy가 가장 높은 K를 골랐더니 34였어요."),
  c("\\text{Acc}_c(K)",
    "종류 c 안에서만 센 accuracy예요. 종류마다 500장씩이라 전체 accuracy는 네 종류 accuracy의 평균과 같아요."),
  c("\\mathbb{E}\\,\\lVert z_a - z_b \\rVert^2",
    "무작위 두 신발 사이 거리²의 평균 = 2 x 분산 합. 그래서 PC j가 거리에서 차지하는 몫은 λ_j의 비율이에요."),
  c("\\eta_j^2",
    "Eta squared: PC score 전체의 흩어짐 중 종류 평균 차이로 설명되는 비율이에요 (1이면 종류만 알아도 score를 알아요)."),
  c("h = \\sigma(W_1 z + b_1)",
    "MLP(neural network): score z에 weight를 곱해 hidden layer h를 만들고, softmax로 네 종류의 확률을 내요."),
  c("C = \\frac{1}{\\sum w}",
    "신발 pixel 위치(x, y)의 weighted covariance예요. 어두운 pixel일수록 weight가 커서 신발 모양이 어느 방향으로 길쭉한지 재요."),
  c("\\theta = \\operatorname{atan2}(e_y, e_x)",
    "C의 첫 eigenvector(신발의 긴 축)가 가리키는 각도예요. 이만큼 반대로 돌려서 신발을 바로 세워요."),
  c("\\text{PC}_j = v_{1j} x_1",
    "PC 값 = pixel마다 weight를 곱해서 모두 더한 값이에요 (weight 4,096개)."),
  c("S\\, v_j = \\lambda_j\\, v_j",
    "Eigenvector v(eigenshoe)는 covariance matrix S를 곱해도 방향이 안 바뀌는 방향, λ는 그 방향의 분산이에요."),
  c("\\sum_{k=1}^{4096} v_{kj}^2 = 1",
    "Score = 평균을 뺀 사진과 eigenshoe의 내적이에요. Weight 제곱합을 1로 맞춰서 방향 길이가 1이에요."),
  c("\\frac{\\lambda_j}{\\sum_k \\lambda_k}",
    "PC j의 설명 비율 = 그 eigenvalue / 전체 eigenvalue 합이에요."),
  c("\\hat{x} = \\bar{x} + \\sum_{j=1}^{K} z_j\\, v_j",
    "Reconstruction: 평균 신발에 (score x eigenshoe)를 앞 K개만 더해서 사진을 다시 만들어요."),
  c("\\text{searches}_t = \\text{trend}_t",
    "검색량 = trend + season + remainder예요. 세 부분을 더하면 원래 값이 돼요.")
)

terms_ko <- c(
  "PCA (principal component analysis)" =
    "숫자가 많은 데이터(사진 1장 = pixel 4,096개)를 적은 수의 새 숫자로 요약하는 방법이에요. 데이터가 가장 많이 다른 방향(PC1)부터 차례로 찾고 앞의 몇 개만 남겨요. 우리는 34개를 써요.",
  "PC / eigenshoe" =
    "PC = 그 방향 하나예요. 사진에서는 방향 자체가 64 x 64 그림이라 그릴 수 있고, 그게 eigenshoe예요. 모든 신발 = 평균 신발 + eigenshoe를 조금씩 섞은 것.",
  "Score vs weight" =
    "Weight(loading) = pixel 하나가 PC에서 얼마나 중요한지 (PC를 설명), score = 사진 하나가 PC 축에서 어디에 있는지 (사진을 설명). 사진 1장 = score 34개.",
  "Variance explained" =
    "PC 하나가 신발 사이 전체 차이 중 몇 %를 잡는지예요. PC1 혼자 30%, 앞 34개가 82%.",
  "Reconstruction and K" =
    "앞 K개 score만으로 사진을 다시 만드는 거예요. K가 작으면 흐릿하고 크면 선명하지만 noise도 늘어요. leave-one-out accuracy가 가장 높은 K = 34를 써요.",
  "Negative review" =
    "우리 classifier가 글만 보고 1-2 stars일 확률이 50%를 넘는다고 판단한 리뷰예요. 2018년 리뷰의 별점으로 어떤 단어가 낮은 별점과 같이 나오는지 학습했어요.",
  "Search spike (z)" =
    "그 주 검색량이 예년 같은 주보다 SD 몇 개만큼 높은지예요. 클수록 놀라운 급증. Spike = 2020년 봄 z가 가장 큰 주 주변 4주.",
  "TF-IDF" =
    "글을 숫자로 바꾸는 방법이에요. 그 리뷰에 자주 나오지만 다른 리뷰엔 드문 단어일수록 점수가 높고, the 같은 흔한 단어는 거의 0이에요.",
  "F1" =
    "negative 리뷰를 찾는 정확도를 숫자 하나로 나타낸 값이에요. 찾은 것 중 진짜 비율(precision)과 진짜 중 찾은 비율(recall)의 조화평균. 0 = 쓸모없음, 1 = 완벽.",
  "AUC" =
    "negative 리뷰 하나와 positive 리뷰 하나를 무작위로 뽑았을 때, 모델이 negative 쪽에 더 높은 점수를 줄 확률이에요. 0.5 = 동전 던지기, 1 = 항상 맞음.",
  "Odds ratio" =
    "Odds = negative / 나머지 (100개 중 25개면 25/75). Odds ratio = 나중 odds / 이전 odds, 1이면 변화 없음, 1보다 크면 더 negative. 우리는 blanket·cup 변화를 빼고 봐요.",
  "Holm correction" =
    "검정을 24번(상품 6 x 기간 4) 하면 우연히 작은 p-value가 나올 수 있어서, 검정 수에 맞춰 기준을 더 엄격하게 만드는 방법이에요.",
  "Google Trends index" =
    "검색 관심도를 기간 안에서 0-100으로 바꾼 상대 지수예요 (100 = 가장 많이 검색된 주). 검색 횟수가 아니고, 주별 값을 월평균으로 써요.",
  "STL (trend + season + remainder)" =
    "Seasonal-Trend decomposition using Loess. 검색량을 trend(몇 년에 걸친 느린 변화) + season(12개월마다 반복) + remainder(남은 것 = surprise)로 나눠요.",
  "Intensity (x)" =
    "2020년 3-6월의 가장 큰 remainder / 2020년이 아닌 달의 가장 큰 remainder예요. 1보다 크면 11년 중 어떤 surprise보다 컸다는 뜻.",
  "Months above usual range" =
    "2020년 12달 중 remainder가 평소(2020년 외) 95th percentile을 넘은 달 수예요 (0-12, 연속일 필요 없음).",
  "Seasonality (RMS)" =
    "2020년 외 달의 season 값을 제곱해서 평균 내고 루트를 씌운 값이에요. 클수록 매년 오르내림이 커요.",
  "Differencing" =
    "이번 달 - 지난달(또는 작년 같은 달)이에요. trend는 없애지만 season은 남아서, surprise만 보려고 STL을 써요."
)
