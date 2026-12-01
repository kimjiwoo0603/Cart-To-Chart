# 전처리 로그

전처리 과정에서 내린 결정과 그 이유를 날짜순으로 기록합니다.

## 팀 통일 기준
| 항목 | 결정 | 날짜 |
|---|---|---|
| 기간 | 2018-01-01 ~ 2022-12-31 (261주) | 2026-09-29 |
| 지역 | 미국 | 2026-09-29 |
| 집계 단위 | 주 단위 | 2026-09-29 |
| 주 시작 요일 | 일요일 (Google Trends 주 단위와 맞춤) | 2026-09-29 |
| 날짜 형식 | `YYYY-MM-DD`, 주는 그 주 일요일 날짜(`week`) | 2026-09-29 |
| ASIN 컬럼명 | `asin` (구매 ASIN = 리뷰 `asin`, `parent_asin`은 조인에 안 씀) | 2026-09-29 |
| Trends `<1` 처리 | 0.5 | 2026-09-29 |
| 분석 단위 | 상품 유형 `product_type` = Open E-commerce `Category` | 2026-09-29 |
| Spike 정의 | 직전 12주 평균 대비 z ≥ 2, 앞 spike와 8주 이상 간격 | 2026-09-29 |

## 기록

### 2026-09-29 조인 가능성 테스트 결과 (김지우)
- Home_and_Kitchen 리뷰 67,409,944건과 원본 구매 코드 939,082개를 비교: `asin` 매칭 100,476개(10.7%), `parent_asin` 매칭 38,075개(전부 `asin`으로도 매칭). 최종 조인 키는 `asin`.
- 전체 매칭률이 낮은 이유는 분모에 모든 카테고리가 들어가기 때문. 선정 품목 6개는 구매 행 기준 64~96% 매칭.
- 세부 기준과 역할은 `docs/전처리_역할분담_명세.md` 참고.

9.30 김지우 C 전처리
합친 리뷰 1,117,896 → 결측 0 → 중복 10,257 제거 → 1,107,639
품목별 리뷰 수와 평균 평점 (셀 3 표)
시간대는 UTC 기준, 첫 주 라벨은 2017-12-31
ASIN 목록은 임시 목록 사용 중 (B 결과로 교체 예정). 두 품목에 걸친 ASIN 1개는 구매가 더 많은 품목으로 배정
### 2026-10-04 A. Google Trends 처리 기준 결정 (안서연)
코드: `src/collect/google_trends.py` (수집), `src/preprocess/trends.py` (전처리). 실행할 때마다 점검 결과가 `logs/trends_qc.md`에 새로 써진다.

| 항목 | 결정 | 이유 |
|---|---|---|
| 묶음 구성 | 1: blanket + toilet paper, disinfecting wipes, jigsaw puzzle, baking pan / 2: blanket + baking, weighted blanket, tumbler / 3: blanket + air purifier, air fryer (예비) | 본 키워드 7개는 묶음 1·2, 예비 2개는 묶음 3. 매핑표 `mapping/keyword_product_mapping.csv`를 이 기준으로 채움 |
| 원본 저장 | 수동 다운로드와 같은 CSV 형식으로 저장, `"<1"` 문자열 그대로 유지 | pytrends `interest_over_time()`은 `<1`을 0으로 바꿔 진짜 0과 구분이 안 된다. 응답의 `formattedValue`를 저장한다. 수동 다운로드 파일은 `--import`로 같은 폴더에 넣는다 |
| 환산 계수 | 묶음·회차마다 상수 하나: `sum(묶음1 blanket) / sum(이 묶음 blanket)`. **명세 6번(주별 비율)과 다름** | 같은 기간·지역이면 Trends는 묶음마다 상수 하나로 정규화하므로 진짜 계수는 상수다. 주별 비율에는 정수 반올림 잡음이 그대로 들어가고, blanket 값이 낮은 여름에 특히 크다. 근거 확인용으로 주별 비율 분포(평균·중앙값·CV·최소~최대)를 `trends_qc.md`와 `data/interim/cleaned_trends/conversion_factors.csv`에 남긴다 |
| 환산·평균 순서 | 회차별로 환산한 뒤 3회 평균. **명세 5→6 순서와 다름** | 회차마다 정규화 기준(묶음 최댓값)이 달라질 수 있다. 각 조회에서 100이 된 키워드·주를 `trends_qc.md`에 기록한다. 회차마다 위치가 바뀐 묶음이 있으면 이 순서를 택한 근거가 된다. 회차 = 묶음마다 받은 날짜순 번호이고, k회차는 묶음 1의 k회차 blanket으로 환산 |
| blanket 값 | 기준 묶음(1)의 blanket을 쓴다 | 다른 묶음의 blanket은 환산 후 거의 같아지므로 환산 기준으로만 쓴다 |
| 3회 차이 판정 | 원본 스케일(0~100)에서 최대−최소 > 20인 주를 기록 | 환산 후에는 묶음마다 스케일이 달라 20의 의미가 달라진다 |
| 결측 | 빈 값·빠진 주는 결측으로 둔다. 평균은 남은 회차로 내고, 쓴 회차 수(`n_runs`)를 interim에 남긴다 | 명세대로 0으로 채우지 않음 |
| keyword 컬럼 | 품목에 키워드가 여러 개면 `\|`로 잇는다 (`baking pan\|baking`, `blanket\|weighted blanket`) | 품목당 1행(6 × 261)을 유지해 C의 left join에서 중복이 생기지 않게 한다. 키워드별 값은 `data/interim/cleaned_trends/keyword_weekly.csv` |
| trends_yoy | `trends − 52주 전 trends` (차이). 처음 52주(2017-12-31 ~ 2018-12-23)는 결측 | 52주 = 364일이라 1년에 하루씩 밀리지만 5년 동안 무시할 수준 |
| spike 기준 | `is_spike`(trends 기준)에 더해 `is_spike_yoy`(trends_yoy 기준)도 만든다 | 원자료 spike는 12월 쇼핑 시즌이 섞인다. C의 통합 컬럼에 `is_spike_yoy`를 추가할지 C와 상의 필요 |
| z 계산 | 직전 12주(이번 주 제외) 평균·표본표준편차, **표준편차 하한 1.0**. 12주가 다 차야 계산 (trends는 13번째 주부터, yoy는 65번째 주부터) | 직전 12주가 평평하면(특히 `<1`→0.5 구간) std≈0이라 작은 변화도 z가 크게 뛴다. 1점 미만 흔들림은 반올림 수준으로 본다 |
| spike 병합 | z ≥ 2인 주가 직전에 잡힌 z ≥ 2 주와 8주 미만 간격이면 같은 spike로 본다 (연쇄 병합) | 명세 "앞 spike와 8주 이상 떨어진 것만" |
| spike 대표 주 | 병합된 spike의 **첫 주**. `is_spike`는 첫 주에만 1. `spikes.csv`에는 시작·최댓값·끝 주, 길이, z ≥ 2 주 수, 직전 12주 평균, 시작·최대 z를 모두 적는다 | 검색 → 구매 시차 분석에는 시작 시점이 맞다 |

### 2026-10-06 A. Trends 단독 수집 추가, trends 컬럼 의미 변경 (안서연)
**문제**: 묶음 2회차까지 전처리해 보니 묶음 1에서 toilet paper의 2020-03 최고치가 100이 되어 같은 묶음 키워드가 바닥으로 눌렸다 (2회차 원본: disinfecting wipes 최대 5·고유값 6개, jigsaw puzzle 최대 3·고유값 3개, baking pan 최대 1·고유값 2개). 그래서 PUZZLES는 2020-03 집콕 시기에도 1→3으로만 올라 z가 최대 1.92였고 spike가 0건이었다. toilet paper를 따로 빼도 blanket 자체가 이 키워드들보다 훨씬 커서(blanket을 100으로 두면 baking pan은 최대 3 수준) 묶음 구성만으로는 해결되지 않는다.

| 항목 | 결정 | 이유 |
|---|---|---|
| 단독 수집 추가 | 키워드 10개(blanket 포함)를 하나씩 따로 받는다. 서로 다른 날 3회: 2026-10-06, 10-07, 10-08. 묶음 3회차는 10-07 | 단독으로 받으면 키워드마다 자기 최댓값이 100이라 해상도가 가장 높다. 1회차 후 키워드별 `0`·`<1` 개수와 고유값 수를 `trends_qc.md`의 "단독 수집 해상도"에 기록 |
| `trends` | **단독 수집값(자기 스케일 0~100)의 3회 평균** | spike와 YoY는 한 품목 안에서의 상대 변화라 스케일이 품목마다 달라도 된다 |
| `trends_level` (신규) | 묶음 수집 + blanket 환산값 (10/4 결정 방식 그대로) | 품목 간 검색량 수준 비교용 |
| `trends_yoy`, `is_spike`, `is_spike_yoy` | 단독 수집값(`trends`) 기준으로 계산 | 위와 같음. spike 기준(직전 12주 z ≥ 2, std 하한 1.0, 8주 미만 연쇄 병합, 첫 주 표시)은 그대로 |
| 대표 키워드 | 품목마다 하나: BAKING_PAN = `baking pan`, BLANKET = `blanket`. 매핑표 `note`에 `대표` / `민감도 분석용`으로 표시 | 단독 수집값은 키워드마다 스케일이 달라 평균을 내면 두 키워드에 같은 가중치가 걸린다. `baking`, `weighted blanket`은 `data/interim/cleaned_trends/keyword_weekly.csv`에 남겨 민감도 분석에 쓴다 |
| `keyword` 컬럼 | 대표 키워드 하나 | 10/4 결정(`\|`로 잇기)과 품목 평균을 대체 |

> **주의 (C·분석 담당)**: 10/6부터 `weekly_trends.csv`의 `trends`는 **품목마다 스케일이 다르다** (각 품목 키워드의 2018~2022 최고 주 = 100). 품목끼리 `trends` 값을 직접 비교하거나 품목을 섞어 합치면 안 된다. 품목 간 비교는 `trends_level`을 쓴다. 품목 안에서 구매·리뷰와의 상관·시차 분석은 `trends`를 써도 된다.

출력 컬럼: `week, keyword, product_type, trends, trends_level, trends_yoy, is_spike, is_spike_yoy`

### 2026-10-08 A. spike 표준편차 하한 변경 (안서연)
단독 수집 3회차(10/6·10/7·10/8)와 묶음 3회차(10/4·10/6·10/7)가 모두 모인 뒤 결정. 회차 간 차이 > 20인 주는 묶음·단독 모두 0건.

**결정**: 표준편차 하한을 `1.0`에서 **`max(1.0, 0.1 × 직전 12주 trends 평균)`** 으로 바꾼다 (후보 B). z ≥ 2, 직전 12주(이번 주 제외), 8주 미만 연쇄 병합, 첫 주 표시는 그대로.

**문제**: 하한 1.0은 자기 스케일(0~100) 단독 수집값에 비해 너무 작았다. 조용한 12주 뒤 ±3점만 움직여도 spike가 됐다 (예: DRINKING_CUP 50 → 53, z 2.1). 그래서 꾸준형으로 예상한 DRINKING_CUP의 spike가 12건으로 가장 많았다.

**후보 비교와 B를 택한 이유**
- 후보: A 현재(하한 1.0), B 하한 10%·평균, C z ≥ 2이면서 직전 12주 평균보다 20% 이상 높음, D B+C.
- **B와 C는 수학적으로 같은 규칙이다.** L = 직전 12주 trends 평균, s = max(표준편차, 1.0)이라 하면
  B: (x − μ) / max(s, 0.1L) ≥ 2 ⇔ (x − μ) ≥ 2·max(s, 0.1L) = max(2s, 0.2L) ⇔ (x − μ) ≥ 2s **그리고** (x − μ) ≥ 0.2L = C.
  그래서 B·C·D의 결과는 같을 수밖에 없고, 실제로 6품목 모두 같았다.
- trends 기준에서는 μ = L이라 C는 "직전 12주 평균보다 20% 이상 높음"이다. trends_yoy 기준에서는 "직전 12주 trends_yoy 평균보다 (직전 12주 trends 평균의 20%) 이상 높음"이다.
- B를 택한 이유는 **단순성**이다. z의 하한 하나만 바꾸고 별도 조건을 추가하지 않는다.

**YoY spike의 하한 기준 (확인함)**: `trends_yoy`로 z를 구할 때도 하한의 평균은 trends_yoy가 아니라 **trends의 직전 12주 평균**이다 (`src/preprocess/trends.py`의 `rolling_z(x, level)`에서 `level`은 항상 `trends`). trends_yoy 평균은 0 근처이거나 음수라 하한으로 쓸 수 없다. 이 값은 `spikes.csv`의 새 컬럼 `level_mean`에 남긴다.

**10%의 근거 (측정 노이즈와 비교)**: 단독 수집 3회의 키워드·주별 CV(회차 간 표준편차 / 회차 평균) 중앙값은 1~4%였다 (`trends_qc.md`의 "단독 수집 측정 노이즈"). 3회 평균 후 남는 노이즈는 약 1~2%다. 따라서 **10%는 측정 노이즈 수준이 아니라 그보다 3~5배 큰 값**이다. 노이즈를 걸러 내는 하한이라기보다 "의미 있는 최소 상승폭(평균 대비 20%)"을 정한 것이다.
- 예외: toilet paper·disinfecting wipes는 대부분 주가 1~3이라 정수 반올림 때문에 CV가 0이거나 20% 이상으로 튄다 (toilet paper는 16.5%의 주에서 CV > 10%). 이 두 키워드는 0.1 × 평균이 1보다 작아서 절대 하한 1.0이 적용된다.

**결과 (spike 수, trends / trends_yoy)**: TOILET_PAPER 3/2, SURFACE_CLEANING_WIPE 1/3, PUZZLES 7/5, BAKING_PAN 7/8, BLANKET 5/5, DRINKING_CUP 7/5 (총 58건, 이전 82건).

**YoY spike 시기 점검** (`trends_qc.md`의 "YoY spike 시작 주의 월별 분포", "10~12월 YoY spike와 추수감사절 주의 거리")
- YoY spike 28건 중 11월 시작은 4건이다. 11월 집중은 보이지 않고 2020년 3~4월(코로나 초기)이 더 많다.
- 52주 전과 비교하면 2019년만 추수감사절 주가 한 주 어긋난다 (2019-11-24 vs 52주 전 2018-11-25. 2018년 추수감사절 주는 11-18). 2020~2022년은 맞는다. 그래서 **BAKING_PAN 2019-11-24 YoY spike는 날짜 이동 영향일 가능성이 있다** (해석 시 주의). 나머지 11월 YoY spike(2020-11-22 PUZZLES·BAKING_PAN, 2020-11-15 TOILET_PAPER)는 정렬된 해라 영향이 없다.

**RQ3 분류 규칙**: 아직 정하지 않는다. `trends_qc.md`의 "spike 크기 요약"(품목별 max_z, peak_value/baseline_mean, YoY는 rise_over_level)을 보고 팀과 상의해 정한다.

### 2026-10-06 B. 구매 데이터 전처리 (남지원, 수정 김지우)
코드: `src/preprocess/purchases.py`

| 단계 | 처리 | 남은 행 | 지운 행 |
|---|---|---|---|
| 원본 | | 1,850,717 | |
| 기프트카드 제외 | Category가 기프트카드인 행 삭제 | 1,813,956 | 36,761 |
| 기간 | 2018-01-01 ~ 2022-12-31 | 1,774,854 | 39,102 |
| ASIN·Category 결측 | 행 삭제 (ASIN만 결측 555, Category만 88,845, 둘 다 390) | 1,685,064 | 89,790 |
| 완전 중복 | 행 삭제 | 1,679,926 | 5,138 |
| 이상치 표시 | 단가 > $1,000 또는 수량 > 10, 삭제 안 함 | | 표시 939 |
| 6품목 필터 | | 24,781 | |

품목별 행 수: TOILET_PAPER 4,727, SURFACE_CLEANING_WIPE 1,728, PUZZLES 3,344, BAKING_PAN 1,789, BLANKET 5,554, DRINKING_CUP 7,639
응답자 5,021명, 주별 활동 응답자 1,156 ~ 4,827명. asin_list 13,817개 (B005NIKG4E의 DRINKING_CUP 3행 제외 후 24,778행 기준)

명세에 없던 결정
| 항목 | 결정 | 이유 |
|---|---|---|
| 기프트카드 | Category가 기프트카드 계열(9개 값)이면 삭제. 제목 기준은 안 씀 | 상품 추세와 무관. 제목 기준은 "gift card 포함" 퍼즐·머그컵 같은 진짜 상품까지 지워서 뺌 |
| 두 품목 ASIN | B005NIKG4E(렌즈 세척 물티슈)는 SURFACE_CLEANING_WIPE로만 배정 | 3행씩 동률, 상품명이 물티슈에 가까움 |
| 활동 응답자 | 첫 구매일 ≤ 그 주 토요일, 마지막 구매일 ≥ 그 주 일요일 | 주 안에서 처음 구매한 사람도 포함 |


### 2026-10-06 C. 리뷰 재필터링 (김지우)
노트북: `notebooks/02_reviews_refilter.ipynb`

- B 최종 asin_list(13,817개)로 9/30 결과(reviews_filtered.parquet)를 다시 거름. 리뷰 원본은 다시 읽지 않음
- 9/30 리뷰 1,107,639건 → B 목록에 있는 리뷰 1,107,639건 (빠진 리뷰 0건), 품목이 바뀐 리뷰 926건
- 주간 집계 weekly_reviews.csv: 1,566행 (6품목 × 261주)

| product_type | 리뷰 수 | ASIN 수 | 평균 평점 | ASIN 매칭률 | 구매 행 매칭률 |
|---|---|---|---|---|---|
| BAKING_PAN | 137,451 | 1,007 | 4.39 | 94.1% (1,007/1,070) | 95.9% |
| BLANKET | 248,588 | 2,727 | 4.33 | 64.3% (2,727/4,243) | 66.5% |
| DRINKING_CUP | 391,216 | 4,237 | 4.35 | 75.3% (4,237/5,625) | 72.7% |
| PUZZLES | 174,324 | 2,019 | 4.17 | 88.4% (2,019/2,283) | 89.5% |
| SURFACE_CLEANING_WIPE | 54,464 | 191 | 4.23 | 78.3% (191/244) | 91.9% |
| TOILET_PAPER | 101,596 | 322 | 4.04 | 91.5% (322/352) | 96.6% |

매칭률은 2018~2022년 리뷰 기준.

### 2026-10-06 T2. EOT 시험 표본 추출: 화장지 (김지우)
노트북: `notebooks/04_eot_pilot_sample.ipynb`. 기준: Attri et al. (2025) 표본 추출 (p.5519)

- 급증 구간 2020-03-08 ~ 2020-04-04 (임시, Trends spike 결과로 교체 예정) / 기준 구간 2019-03-10 ~ 2019-04-06 (52주 전)
- 후보 조건: 10~100단어, 빈 본문·중복·비ASCII 많음 제외 → 급증 1,849건 / 기준 673건
- 언어 판별(lingua) 후 영어만: 급증 1,841건 / 기준 671건
- 추출: 구간마다 상품 10개 비복원추출 → 상품당 10건 주별 비례 층화. 시드 20261006
- 결과: 급증 100건(상품 10개) / 기준 100건(상품 10개) → `data/processed/eot_pilot/eot_pilot_sample.csv`
- 사람 라벨용 50건 (구간별 25건, 구간·평점 숨김) → `label_sheet_A.csv`, `label_sheet_B.csv`

### 2026-10-06 T3. EOT-DETECT 감정·원인 구절 추출: 화장지 시험, 5건 시범 실행 (김지우)
노트북: `notebooks/05_eot_detect_colab.ipynb` (Colab T4). 기준: Attri et al. (2025) 4.3절·부록 B·D

- 모델 mistralai/Mistral-7B-Instruct-v0.2, 4비트(nf4) 양자화 (논문과 다른 점: T4 메모리 한계). 설정 temperature 0.2 / top_p 0.95 / top_k 25 / max_new_tokens 2500, 시드 20261006
- 프롬프트: 논문이 전문을 공개하지 않아 S·T·I1~I5·R 구조와 부록 D 문구로 재구성. S는 사용자 메시지 앞에 붙임 (모델에 시스템 역할 없음)
- 리뷰 5건 / JSON 읽기 성공 4건 / 9개 밖 감정 이름 1개
- trigger 9개: 글자 그대로 8 / 대소문자·공백만 다름 0 / 본문에 없음 1 → 분석은 글자 그대로만 사용


### 2026-10-06 T3. EOT-DETECT 감정·원인 구절 추출: 화장지 시험 (김지우)
노트북: `notebooks/05_eot_detect_colab.ipynb` (Colab T4). 기준: Attri et al. (2025) 4.3절·부록 B·D

- 모델 mistralai/Mistral-7B-Instruct-v0.2, 4비트(nf4) 양자화 (논문과 다른 점: T4 메모리 한계). 설정 temperature 0.2 / top_p 0.95 / top_k 25 / max_new_tokens 2500, 시드 20261006
- 프롬프트: 논문이 전문을 공개하지 않아 S·T·I1~I5·R 구조와 부록 D 문구로 재구성. S는 사용자 메시지 앞에 붙임 (모델에 시스템 역할 없음)
- 리뷰 200건 / JSON 읽기 성공 200건 (방법별 {'json': 177, 'regex': 23}) / 9개 밖 감정 이름 45개 {'Disappointment': 31, 'Dissatisfaction': 2, 'Guilt': 1, "Dislike, derived from 'Do not like'": 1, 'Disbelief': 1, 'Pride': 1, 'Surprise, Disappointment, Frustration': 1, 'Discomfort': 1, 'Satisfaction': 1, 'Disappointment (a form of Sadness)': 1, 'Doubt': 1, 'Relief': 1, 'Frustration': 1, 'Happiness': 1}
- trigger 352개: 글자 그대로 297 / 대소문자·공백만 다름 20 / 본문에 없음 35 → 분석은 글자 그대로만 사용

### 2026-10-07 T4. 급증 vs 기준 구간 감정 비교: 화장지 시험 (김지우)
노트북: `notebooks/06_eot_pilot_compare.ipynb`. 그림: `figures/eot_pilot_emotion_by_period.png`

- 분노(Anger): 기준 5/100 → 급증 18/100 (Fisher p = 0.0067, 9개 동시 검정 Holm 보정 p = 0.060)
- 기쁨(Joy): 기준 51/100 → 급증 43/100 (p = 0.32)
- 부정 감정(분노·혐오·슬픔·두려움 중 하나): 기준 14/100 → 급증 35/100 (p = 0.0009); 실망을 슬픔으로 셀 때 33/100 → 49/100 (p = 0.0308)
- 급증 구간 분노 원인 구절: 가격 폭리(price gouging), 2겹이라더니 1겹(광고와 다름), 롤 크기·매수 부족
- 한계: 모델 결과 사람 라벨 검증 전, 구간별 상품이 다름, 표본 구간당 100건

### 2026-10-07 T5. 사람 라벨 50건으로 모델 검증 (김지우)
노트북: `notebooks/07_eot_validation.ipynb`. 라벨러: 정세은(A), 김다빈(B), 지침 `docs/EOT_라벨링_지침.md`

- 사람끼리 일치도: 감정 Cohen κ 0.88 (Fleiss κ 0.88), 원인 구절 토큰 κ 0.79 / 논문 0.88, 0.84
- 모델 vs 정답(두 사람 모두 표시한 감정): P 0.80 / R 0.34 / micro F1 0.47 (macro 0.29) / 논문 F1 0.86
- 사람 A vs 사람 B micro F1 0.91 (사람 수준 참고값)
- 실망→슬픔 보조: micro F1 0.51
- 원인 구절 ROUGE-L 0.58 / 논문 0.68
- 정답과 다른 리뷰 45/50건
