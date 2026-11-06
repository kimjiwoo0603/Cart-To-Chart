# ============================================================
# tab_data1.R  (담당: D 남지원)  - Data 1 탭
# ------------------------------------------------------------
# input ID는 모두 data1_ 로 시작
# Project 1 데이터셋 1개, 기술 통계만 (filter, sort, count, mean, median, rate, group summary)
# 데이터: data/ 안의 작은 집계 파일 (예: weekly_reviews.csv), 상대경로로 읽기
# 발견 3개마다: 질문 / 입력(필터·그룹·기간) / 숫자 결과 / 왜 중요한가 / 다음 분석에 어떻게 도움이 되나
# ============================================================

data1_ui <- function() {
  tabPanel("Data 1",
    p("TODO(지원): 3 findings from one Project 1 dataset.")
  )
}

data1_server <- function(input, output, session) {
  # TODO(지원)
}
