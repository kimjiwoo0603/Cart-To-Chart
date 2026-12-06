# ============================================================
# chart_why.R  (김지우)  - 그래프마다 "왜 이 그래프인가" 한 줄
# ------------------------------------------------------------
# 2026-12-06 TA 조언: AI 가 시각화를 추천했더라도 "왜 이 시각화 방법이어야 하는지" 우리가 설명할 수 있어야 함
#   -> 그래프 카드 제목 옆 ⓘ 에 마우스를 올리면 이 한 줄이 보인다.
#   글은 한국어 (2026-12-06 지우: 발표 때 팀원들이 보고 설명할 수 있게). 키(제목)는 화면 영어 제목 그대로
# 쓰는 곳: R/ui_common.R 의 plot_card() 가 제목으로 여기서 찾아서 자동으로 붙임 (제목이 같아야 함)
#          Overview 작은 그래프는 tab_data1.R 의 d1_story_card() 에서 직접 씀
# Streamlit 쪽 같은 글: streamlit/why_text.py (글을 고치면 같이 고치기)
# ============================================================

chart_why <- c(
  "Share of reviews that are negative, each week (4-week average)" =
    "같은 주끼리 겹친 선이라 부정 리뷰가 '언제' 늘었는지 보인다. 두 그래프의 y축이 같고 2019와의 차이를 주황으로 칠해서, 두 그룹을 한눈에 비교할 수 있다.",
  "Clue: how much did Google searches jump?" =
    "크기순 막대라 여섯 상품을 숫자 하나로 바로 줄 세울 수 있다. z는 평소 검색량이 달라도 '얼마나 이례적인가'를 같은 기준으로 맞춘 값이다.",
  "Change in negative reviews during each product's search spike" =
    "0에서 시작하는 막대라 상품마다 변화의 크기와 방향(늘었나 줄었나)이 바로 보여서, 내 추측을 한 번에 확인할 수 있다.",
  "Out of 10 truly negative reviews, how many did each tool find?" =
    "도구마다 숫자 하나(10개 중 몇 개 찾았나)라서, 나란한 막대가 세 도구를 공정하게 비교하는 가장 단순한 방법이다.",
  "Share of negative reviews, 2019 vs 2020 (4-week moving average)" =
    "달력 위의 선이라 불만이 '언제' 늘었는지 보인다. 2019년 같은 주를 겹쳐서 평소 계절 패턴을 빼면, 두 선의 차이가 곧 2020년의 효과다.",
  "Negative reviews: 2019 (grey) -> 2020 (orange)" =
    "덤벨 차트는 상품마다 2019와 2020 값을 선으로 이어서, 선의 길이가 곧 변화량이다. 여섯 상품을 한 그림에 담을 수 있다.",
  "How often reviews mention each topic" =
    "주제별 막대라 어떤 불만이 가장 많은지 리뷰 수천 개를 읽지 않아도 바로 보인다.",
  "Emotions in your words (NRC dictionary)" =
    "감정마다 막대 하나라, 내가 쓴 문장에 어떤 감정이 얼마나 들어 있는지 한눈에 보인다.",
  "How many stars would this person give?" =
    "예상 별점과 함께 점수를 올리고 내린 단어를 보여 줘서, 모델이 왜 그렇게 판단했는지 알 수 있다.",
  "STL: searches = trend + season + remainder" =
    "원래 데이터, 추세, 계절, 나머지를 같은 시간축에 쌓아서, 급증 중 어디까지가 평소 모습(추세, 계절)이고 어디부터가 진짜 놀라움(나머지)인지 나눠 볼 수 있다.",
  "How many times bigger was the spring 2020 surprise?" =
    "로그 축 롤리팝 차트라 0.2배부터 40배까지를 한 축에 담을 수 있다. 1배 선은 '다른 해 가장 큰 놀라움과 같은 크기'라는 뜻이다.",
  "Average shoe" =
    "사진 2,000장의 평균은 그 자체로 사진이라 그림으로 보여 준다. 모든 PC는 이 평균 신발에서 얼마나 벗어나는지를 잰다.",
  "My photo minus the average" =
    "빨강-파랑 지도라 이 사진이 평균과 어느 픽셀에서 다른지 정확히 보인다. PCA가 실제로 다루는 것이 이 차이다.",
  "Catalogue on PC1 and PC2" =
    "신발마다 점수가 두 개라 산점도가 가장 자연스럽다. 종류별로 색을 칠해서 PC1, PC2만으로도 신발 종류가 나뉘는지 볼 수 있다.",
  "What do the ends of PC1 and PC2 look like?" =
    "축 양 끝에 있는 실제 신발을 보는 것이 그 PC가 무엇을 뜻하는지 이해하는 가장 쉬운 방법이다.",
  "The first six eigenshoes" =
    "고유벡터는 픽셀마다 가중치가 하나씩 있어서, 64 x 64 그림으로 그리면 신발의 어느 부분을 보는지 알 수 있다.",
  "What does one PC change?" =
    "평균 신발에 PC 하나를 더하고 빼서, 그 PC의 효과를 숫자 4,096개 대신 그림으로 보여 준다.",
  "Is PC1 just brightness?" =
    "밝기와 PC1 점수의 산점도라 두 값이 얼마나 같이 움직이는지 바로 보인다.",
  "Which PC follows brightness?" =
    "PC마다 막대 하나라 상관의 크기를 비교하기 쉽고, 밝기를 따라가는 PC가 눈에 띈다.",
  "How much each PC explains" =
    "막대는 PC 하나하나의 몫, 선은 누적 합이라 PC를 더 늘려도 별로 나아지지 않는 지점이 보인다.",
  "My photo as K scores" =
    "PC마다 막대 하나, 부호에 따라 색을 달리 해서 이 사진의 '레시피'(각 eigenshoe를 얼마나 쓰는지)를 보여 준다.",
  "Rebuilding my photo from K PCs" =
    "K를 바꿔 복원한 사진을 나란히 놓아서, K가 늘 때마다 어떤 디테일이 생기는지 바로 보인다.",
  "Overall accuracy by K" =
    "K에 따른 선이라 흐름과 정확도가 가장 높은 지점이 보인다. K = 34를 이렇게 골랐다.",
  "Accuracy by K for each category" =
    "신발 종류마다 선 하나라, K마다 어떤 종류가 쉽고 어려운지 보인다.",
  "Where does the distance look?" =
    "PC마다 막대라 거리 대부분이 어느 PC에서 나오는지, 즉 검색이 실제로 무엇을 보고 있는지 알 수 있다.",
  "Distance vs trained models" =
    "K에 따른 선과 오차 막대로 여러 검색 방법을 같은 조건에서 비교하고, 각 방법이 얼마나 안정적인지도 보여 준다.",
  "Which categories gain?" =
    "종류마다 막대를 짝지어서, 학습한 모델이 거리 검색보다 어디서 나아졌는지 정확히 보인다.",
  "Rotate, then line up" =
    "돌린 사진을 바로 세우기 전과 후로 나란히 보여 줘서, 고친 효과가 눈에 보인다.",
  "Accuracy by rotation angle" =
    "각도에 따른 정확도라 신발이 돌아갈수록 검색이 얼마나 빨리 무너지는지, 바로 세우면 얼마나 회복되는지 보인다.",
  "Do we need a new PCA after lining up?" =
    "같은 문제를 새 PCA를 쓴 경우와 안 쓴 경우로 막대 두 개만 비교해서, 예/아니오 질문에 간단히 답한다.",
  "Pixel contributions" =
    "빨강-파랑 지도라 이 사진의 점수를 올리거나 내린 픽셀이 어디인지 보인다."
)
