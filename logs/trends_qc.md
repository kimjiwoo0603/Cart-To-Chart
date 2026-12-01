# Google Trends 전처리 점검 결과

`python -m src.preprocess.trends` 실행 시 자동 생성 (2026-10-08 12:42). 결정 사항은 `preprocessing_log.md` 참고.

## 입력 파일
| query | run | run_date | file | missing_weeks | extra_weeks |
|---|---|---|---|---|---|
| 묶음 1 | 1 | 2026-10-04 | blanket+toilet-paper+disinfecting-wipes+jigsaw-puzzle+baking-pan_2026-10-04.csv | 0 | 0 |
| 묶음 1 | 2 | 2026-10-06 | blanket+toilet-paper+disinfecting-wipes+jigsaw-puzzle+baking-pan_2026-10-06.csv | 0 | 0 |
| 묶음 1 | 3 | 2026-10-07 | blanket+toilet-paper+disinfecting-wipes+jigsaw-puzzle+baking-pan_2026-10-07.csv | 0 | 0 |
| 묶음 2 | 1 | 2026-10-04 | blanket+baking+weighted-blanket+tumbler_2026-10-04.csv | 0 | 0 |
| 묶음 2 | 2 | 2026-10-06 | blanket+baking+weighted-blanket+tumbler_2026-10-06.csv | 0 | 0 |
| 묶음 2 | 3 | 2026-10-07 | blanket+baking+weighted-blanket+tumbler_2026-10-07.csv | 0 | 0 |
| 묶음 3 | 1 | 2026-10-04 | blanket+air-purifier+air-fryer_2026-10-04.csv | 0 | 0 |
| 묶음 3 | 2 | 2026-10-06 | blanket+air-purifier+air-fryer_2026-10-06.csv | 0 | 0 |
| 묶음 3 | 3 | 2026-10-07 | blanket+air-purifier+air-fryer_2026-10-07.csv | 0 | 0 |
| 단독 air fryer | 1 | 2026-10-06 | air-fryer_2026-10-06.csv | 0 | 0 |
| 단독 air fryer | 2 | 2026-10-07 | air-fryer_2026-10-07.csv | 0 | 0 |
| 단독 air fryer | 3 | 2026-10-08 | air-fryer_2026-10-08.csv | 0 | 0 |
| 단독 air purifier | 1 | 2026-10-06 | air-purifier_2026-10-06.csv | 0 | 0 |
| 단독 air purifier | 2 | 2026-10-07 | air-purifier_2026-10-07.csv | 0 | 0 |
| 단독 air purifier | 3 | 2026-10-08 | air-purifier_2026-10-08.csv | 0 | 0 |
| 단독 baking | 1 | 2026-10-06 | baking_2026-10-06.csv | 0 | 0 |
| 단독 baking | 2 | 2026-10-07 | baking_2026-10-07.csv | 0 | 0 |
| 단독 baking | 3 | 2026-10-08 | baking_2026-10-08.csv | 0 | 0 |
| 단독 baking pan | 1 | 2026-10-06 | baking-pan_2026-10-06.csv | 0 | 0 |
| 단독 baking pan | 2 | 2026-10-07 | baking-pan_2026-10-07.csv | 0 | 0 |
| 단독 baking pan | 3 | 2026-10-08 | baking-pan_2026-10-08.csv | 0 | 0 |
| 단독 blanket | 1 | 2026-10-06 | blanket_2026-10-06.csv | 0 | 0 |
| 단독 blanket | 2 | 2026-10-07 | blanket_2026-10-07.csv | 0 | 0 |
| 단독 blanket | 3 | 2026-10-08 | blanket_2026-10-08.csv | 0 | 0 |
| 단독 disinfecting wipes | 1 | 2026-10-06 | disinfecting-wipes_2026-10-06.csv | 0 | 0 |
| 단독 disinfecting wipes | 2 | 2026-10-07 | disinfecting-wipes_2026-10-07.csv | 0 | 0 |
| 단독 disinfecting wipes | 3 | 2026-10-08 | disinfecting-wipes_2026-10-08.csv | 0 | 0 |
| 단독 jigsaw puzzle | 1 | 2026-10-06 | jigsaw-puzzle_2026-10-06.csv | 0 | 0 |
| 단독 jigsaw puzzle | 2 | 2026-10-07 | jigsaw-puzzle_2026-10-07.csv | 0 | 0 |
| 단독 jigsaw puzzle | 3 | 2026-10-08 | jigsaw-puzzle_2026-10-08.csv | 0 | 0 |
| 단독 toilet paper | 1 | 2026-10-06 | toilet-paper_2026-10-06.csv | 0 | 0 |
| 단독 toilet paper | 2 | 2026-10-07 | toilet-paper_2026-10-07.csv | 0 | 0 |
| 단독 toilet paper | 3 | 2026-10-08 | toilet-paper_2026-10-08.csv | 0 | 0 |
| 단독 tumbler | 1 | 2026-10-06 | tumbler_2026-10-06.csv | 0 | 0 |
| 단독 tumbler | 2 | 2026-10-07 | tumbler_2026-10-07.csv | 0 | 0 |
| 단독 tumbler | 3 | 2026-10-08 | tumbler_2026-10-08.csv | 0 | 0 |
| 단독 weighted blanket | 1 | 2026-10-06 | weighted-blanket_2026-10-06.csv | 0 | 0 |
| 단독 weighted blanket | 2 | 2026-10-07 | weighted-blanket_2026-10-07.csv | 0 | 0 |
| 단독 weighted blanket | 3 | 2026-10-08 | weighted-blanket_2026-10-08.csv | 0 | 0 |

## 결측 주 (0으로 채우지 않고 결측으로 둠)
(없음)

## 단독 수집 해상도
원본의 `0`·`<1` 개수와 고유값 수 (261주 중). 고유값이 적으면 spike를 잡기 어렵다.

| keyword | run | run_date | n_zero | n_lt1 | n_unique | median |
|---|---|---|---|---|---|---|
| air fryer | 1 | 2026-10-06 | 0 | 0 | 67 | 35.0 |
| air fryer | 2 | 2026-10-07 | 0 | 0 | 66 | 35.0 |
| air fryer | 3 | 2026-10-08 | 0 | 0 | 68 | 35.0 |
| air purifier | 1 | 2026-10-06 | 0 | 0 | 42 | 31.0 |
| air purifier | 2 | 2026-10-07 | 0 | 0 | 43 | 30.0 |
| air purifier | 3 | 2026-10-08 | 0 | 0 | 44 | 32.0 |
| baking | 1 | 2026-10-06 | 0 | 0 | 44 | 44.0 |
| baking | 2 | 2026-10-07 | 0 | 0 | 49 | 47.0 |
| baking | 3 | 2026-10-08 | 0 | 0 | 45 | 46.0 |
| baking pan | 1 | 2026-10-06 | 0 | 0 | 50 | 34.0 |
| baking pan | 2 | 2026-10-07 | 0 | 0 | 49 | 34.0 |
| baking pan | 3 | 2026-10-08 | 0 | 0 | 48 | 34.0 |
| blanket | 1 | 2026-10-06 | 0 | 0 | 62 | 38.0 |
| blanket | 2 | 2026-10-07 | 0 | 0 | 60 | 37.0 |
| blanket | 3 | 2026-10-08 | 0 | 0 | 62 | 37.0 |
| disinfecting wipes | 1 | 2026-10-06 | 0 | 0 | 34 | 2.0 |
| disinfecting wipes | 2 | 2026-10-07 | 0 | 0 | 34 | 2.0 |
| disinfecting wipes | 3 | 2026-10-08 | 0 | 0 | 35 | 2.0 |
| jigsaw puzzle | 1 | 2026-10-06 | 0 | 0 | 36 | 27.0 |
| jigsaw puzzle | 2 | 2026-10-07 | 0 | 0 | 38 | 28.0 |
| jigsaw puzzle | 3 | 2026-10-08 | 0 | 0 | 37 | 28.0 |
| toilet paper | 1 | 2026-10-06 | 0 | 0 | 15 | 2.0 |
| toilet paper | 2 | 2026-10-07 | 0 | 0 | 15 | 2.0 |
| toilet paper | 3 | 2026-10-08 | 0 | 0 | 16 | 2.0 |
| tumbler | 1 | 2026-10-06 | 0 | 0 | 51 | 50.0 |
| tumbler | 2 | 2026-10-07 | 0 | 0 | 49 | 50.0 |
| tumbler | 3 | 2026-10-08 | 0 | 0 | 48 | 51.0 |
| weighted blanket | 1 | 2026-10-06 | 0 | 0 | 47 | 12.0 |
| weighted blanket | 2 | 2026-10-07 | 0 | 0 | 46 | 12.0 |
| weighted blanket | 3 | 2026-10-08 | 0 | 0 | 46 | 12.0 |

## 단독 수집 측정 노이즈 (표준편차 하한 10%의 근거)
키워드·주마다 CV = 회차 간 표준편차(ddof=1) / 회차 평균. `share_over_10pct` = CV가 10%를 넘는 주의 비율. `median_of_mean` = median / √회차 수 (평균 낸 `trends`에 남는 노이즈의 대략값).

| keyword | n_runs | n_weeks | p25 | median | p75 | p90 | max | share_over_10pct | median_of_mean |
|---|---|---|---|---|---|---|---|---|---|
| air fryer | 3 | 261 | 0.000 | 0.020 | 0.033 | 0.043 | 0.079 | 0.000 | 0.012 |
| air purifier | 3 | 261 | 0.017 | 0.028 | 0.035 | 0.053 | 0.119 | 0.004 | 0.016 |
| baking | 3 | 261 | 0.029 | 0.038 | 0.046 | 0.055 | 0.085 | 0.000 | 0.022 |
| baking pan | 3 | 261 | 0.000 | 0.011 | 0.017 | 0.020 | 0.034 | 0.000 | 0.006 |
| blanket | 3 | 261 | 0.015 | 0.018 | 0.027 | 0.033 | 0.078 | 0.000 | 0.010 |
| disinfecting wipes | 3 | 261 | 0.000 | 0.000 | 0.000 | 0.023 | 0.433 | 0.054 | 0.000 |
| jigsaw puzzle | 3 | 261 | 0.019 | 0.022 | 0.027 | 0.036 | 0.093 | 0.000 | 0.013 |
| toilet paper | 3 | 261 | 0.000 | 0.000 | 0.000 | 0.217 | 0.247 | 0.165 | 0.000 |
| tumbler | 3 | 261 | 0.012 | 0.020 | 0.032 | 0.041 | 0.091 | 0.000 | 0.012 |
| weighted blanket | 3 | 261 | 0.000 | 0.000 | 0.038 | 0.056 | 0.108 | 0.004 | 0.000 |

## 정규화 기준(100) 위치
묶음에서 회차마다 100이 된 키워드·주가 바뀌면 회차별로 스케일이 다르다는 뜻이고, 회차별 환산 후 평균하는 근거가 된다.

| query | run | run_date | peak | peak_changed |
|---|---|---|---|---|
| 묶음 1 | 1 | 2026-10-04 | toilet paper @ 2020-03-15 | False |
| 묶음 1 | 2 | 2026-10-06 | toilet paper @ 2020-03-15 | False |
| 묶음 1 | 3 | 2026-10-07 | toilet paper @ 2020-03-15 | False |
| 묶음 2 | 1 | 2026-10-04 | blanket @ 2020-12-06 | True |
| 묶음 2 | 2 | 2026-10-06 | baking @ 2020-12-20 | True |
| 묶음 2 | 3 | 2026-10-07 | blanket @ 2020-12-06; baking @ 2020-11-22 | True |
| 묶음 3 | 1 | 2026-10-04 | air fryer @ 2020-12-27 | False |
| 묶음 3 | 2 | 2026-10-06 | air fryer @ 2020-12-27 | False |
| 묶음 3 | 3 | 2026-10-07 | air fryer @ 2020-12-27 | False |
| 단독 air fryer | 1 | 2026-10-06 | air fryer @ 2020-12-27 | False |
| 단독 air fryer | 2 | 2026-10-07 | air fryer @ 2020-12-27 | False |
| 단독 air fryer | 3 | 2026-10-08 | air fryer @ 2020-12-27 | False |
| 단독 air purifier | 1 | 2026-10-06 | air purifier @ 2020-09-13 | False |
| 단독 air purifier | 2 | 2026-10-07 | air purifier @ 2020-09-13 | False |
| 단독 air purifier | 3 | 2026-10-08 | air purifier @ 2020-09-13 | False |
| 단독 baking | 1 | 2026-10-06 | baking @ 2020-12-20 | True |
| 단독 baking | 2 | 2026-10-07 | baking @ 2020-11-22 | True |
| 단독 baking | 3 | 2026-10-08 | baking @ 2020-11-22 | True |
| 단독 baking pan | 1 | 2026-10-06 | baking pan @ 2020-11-22 | False |
| 단독 baking pan | 2 | 2026-10-07 | baking pan @ 2020-11-22 | False |
| 단독 baking pan | 3 | 2026-10-08 | baking pan @ 2020-11-22 | False |
| 단독 blanket | 1 | 2026-10-06 | blanket @ 2022-12-18 | True |
| 단독 blanket | 2 | 2026-10-07 | blanket @ 2020-12-06 | True |
| 단독 blanket | 3 | 2026-10-08 | blanket @ 2020-12-06 | True |
| 단독 disinfecting wipes | 1 | 2026-10-06 | disinfecting wipes @ 2020-03-29 | False |
| 단독 disinfecting wipes | 2 | 2026-10-07 | disinfecting wipes @ 2020-03-29 | False |
| 단독 disinfecting wipes | 3 | 2026-10-08 | disinfecting wipes @ 2020-03-29 | False |
| 단독 jigsaw puzzle | 1 | 2026-10-06 | jigsaw puzzle @ 2020-04-12 | True |
| 단독 jigsaw puzzle | 2 | 2026-10-07 | jigsaw puzzle @ 2020-03-29 | True |
| 단독 jigsaw puzzle | 3 | 2026-10-08 | jigsaw puzzle @ 2020-03-29 | True |
| 단독 toilet paper | 1 | 2026-10-06 | toilet paper @ 2020-03-15 | False |
| 단독 toilet paper | 2 | 2026-10-07 | toilet paper @ 2020-03-15 | False |
| 단독 toilet paper | 3 | 2026-10-08 | toilet paper @ 2020-03-15 | False |
| 단독 tumbler | 1 | 2026-10-06 | tumbler @ 2022-12-25 | True |
| 단독 tumbler | 2 | 2026-10-07 | tumbler @ 2022-12-25 | True |
| 단독 tumbler | 3 | 2026-10-08 | tumbler @ 2022-12-18; tumbler @ 2022-12-25 | True |
| 단독 weighted blanket | 1 | 2026-10-06 | weighted blanket @ 2019-12-22 | False |
| 단독 weighted blanket | 2 | 2026-10-07 | weighted blanket @ 2019-12-22 | False |
| 단독 weighted blanket | 3 | 2026-10-08 | weighted blanket @ 2019-12-22 | False |

## 환산 계수와 주별 비율 분포 (묶음, trends_level용)
`factor` = sum(묶음 1 blanket) / sum(이 묶음 blanket), 같은 회차끼리. `ratio_*`는 주별 비율(묶음 1 blanket_t / 이 묶음 blanket_t)의 분포. CV가 작고 min~max가 좁으면 상수 하나로 환산해도 된다는 근거다.

| bundle | run | run_date | ref_date | factor | ratio_mean | ratio_median | ratio_cv | ratio_min | ratio_max | n_weeks |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 2026-10-04 | 2026-10-04 | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 1.0000 | 1.0000 | 261 |
| 1 | 2 | 2026-10-06 | 2026-10-06 | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 1.0000 | 1.0000 | 261 |
| 1 | 3 | 2026-10-07 | 2026-10-07 | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 1.0000 | 1.0000 | 261 |
| 2 | 1 | 2026-10-04 | 2026-10-04 | 0.3310 | 0.3307 | 0.3333 | 0.0235 | 0.3103 | 0.3448 | 261 |
| 2 | 2 | 2026-10-06 | 2026-10-06 | 0.3555 | 0.3554 | 0.3548 | 0.0226 | 0.3333 | 0.3750 | 261 |
| 2 | 3 | 2026-10-07 | 2026-10-07 | 0.3251 | 0.3253 | 0.3243 | 0.0232 | 0.3103 | 0.3462 | 261 |
| 3 | 1 | 2026-10-04 | 2026-10-04 | 0.5167 | 0.5163 | 0.5185 | 0.0260 | 0.5000 | 0.5556 | 261 |
| 3 | 2 | 2026-10-06 | 2026-10-06 | 0.5443 | 0.5444 | 0.5455 | 0.0245 | 0.5185 | 0.5789 | 261 |
| 3 | 3 | 2026-10-07 | 2026-10-07 | 0.5365 | 0.5370 | 0.5357 | 0.0244 | 0.5000 | 0.5714 | 261 |

## 회차 간 차이 > 20 (원본 스케일)
(없음)

## 키워드별 평균에 쓴 회차 수
`n_runs` = 단독(trends), `n_runs_level` = 묶음(trends_level).

| keyword | n_runs_min | n_runs_max | n_runs_level_min | n_runs_level_max |
|---|---|---|---|---|
| air fryer | 3 | 3 | 3 | 3 |
| air purifier | 3 | 3 | 3 | 3 |
| baking | 3 | 3 | 3 | 3 |
| baking pan | 3 | 3 | 3 | 3 |
| blanket | 3 | 3 | 3 | 3 |
| disinfecting wipes | 3 | 3 | 3 | 3 |
| jigsaw puzzle | 3 | 3 | 3 | 3 |
| toilet paper | 3 | 3 | 3 | 3 |
| tumbler | 3 | 3 | 3 | 3 |
| weighted blanket | 3 | 3 | 3 | 3 |

## 출력
- weekly_trends.csv: 1566행, 품목 6개, 주 261개 (2017-12-31 ~ 2022-12-25)
- spikes.csv: 58건 (단독 수집값 기준)

### 품목별 spike 수 (RQ3 유행형/꾸준형 분류용)
| product_type | trends | trends_yoy |
|---|---|---|
| TOILET_PAPER | 3 | 2 |
| SURFACE_CLEANING_WIPE | 1 | 3 |
| PUZZLES | 7 | 5 |
| BAKING_PAN | 7 | 8 |
| BLANKET | 5 | 5 |
| DRINKING_CUP | 7 | 5 |

### spike 크기 요약 (RQ3 분류 규칙 논의용, 규칙은 미정)
`ratio` = peak_value / baseline_mean (trends 기준만). trends_yoy는 baseline이 0 근처·음수라 비율이 의미 없어서 `rise_over_level` = (peak_value − baseline_mean) / level_mean(직전 12주 trends 평균)을 함께 본다.

| product_type | basis | n_spikes | max_z_median | max_z_max | ratio_median | ratio_max | rise_over_level_median | rise_over_level_max |
|---|---|---|---|---|---|---|---|---|
| TOILET_PAPER | trends | 3 | 5.11 | 57.54 | 2.59 | 46.75 | 1.59 | 45.75 |
| TOILET_PAPER | trends_yoy | 2 | 28.98 | 53.15 |  |  | 23.65 | 45.82 |
| SURFACE_CLEANING_WIPE | trends | 1 | 17.03 | 17.03 | 100.00 | 100.00 | 99.00 | 99.00 |
| SURFACE_CLEANING_WIPE | trends_yoy | 3 | 4.08 | 17.03 |  |  | 6.04 | 99.00 |
| PUZZLES | trends | 7 | 3.78 | 16.69 | 1.80 | 3.15 | 0.80 | 2.15 |
| PUZZLES | trends_yoy | 5 | 2.82 | 17.13 |  |  | 0.44 | 2.29 |
| BAKING_PAN | trends | 7 | 8.94 | 10.24 | 2.51 | 2.84 | 1.51 | 1.84 |
| BAKING_PAN | trends_yoy | 8 | 3.36 | 6.56 |  |  | 0.34 | 1.30 |
| BLANKET | trends | 5 | 3.77 | 4.44 | 2.61 | 2.86 | 1.61 | 1.86 |
| BLANKET | trends_yoy | 5 | 2.73 | 3.48 |  |  | 0.35 | 0.36 |
| DRINKING_CUP | trends | 7 | 3.61 | 4.70 | 1.72 | 1.83 | 0.72 | 0.83 |
| DRINKING_CUP | trends_yoy | 5 | 2.62 | 4.62 |  |  | 0.27 | 0.68 |

### YoY spike 시작 주의 월별 분포
월은 시작 주(일요일)의 월. 11월 집중 여부 확인용.

| product_type | 1월 | 2월 | 3월 | 4월 | 5월 | 6월 | 7월 | 8월 | 9월 | 10월 | 11월 | 12월 | 합계 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TOILET_PAPER | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 2 |
| SURFACE_CLEANING_WIPE | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 1 | 3 |
| PUZZLES | 0 | 0 | 1 | 2 | 0 | 0 | 0 | 1 | 0 | 0 | 1 | 0 | 5 |
| BAKING_PAN | 0 | 0 | 1 | 2 | 0 | 0 | 0 | 1 | 0 | 2 | 2 | 0 | 8 |
| BLANKET | 0 | 0 | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 1 | 0 | 2 | 5 |
| DRINKING_CUP | 0 | 0 | 1 | 1 | 0 | 0 | 0 | 1 | 0 | 1 | 0 | 1 | 5 |

### 10~12월 YoY spike와 추수감사절 주의 거리
`weeks_from_thanksgiving` = 시작 주 − 그해 추수감사절이 속한 주 (주 단위). YoY는 52주 전과 비교하므로 추수감사절 주가 해마다 앞뒤로 움직이면(예: 2018-11-18 → 2019-11-24는 52주 뒤 2019-11-17과 한 주 어긋남) 쇼핑 시즌 효과가 YoY에 남을 수 있다.

| product_type | start_week | peak_week | thanksgiving_week | weeks_from_thanksgiving | max_z |
|---|---|---|---|---|---|
| TOILET_PAPER | 2020-11-15 | 2020-11-15 | 2020-11-22 | -1 | 4.81 |
| SURFACE_CLEANING_WIPE | 2021-12-19 | 2021-12-19 | 2021-11-21 | 4 | 2.00 |
| PUZZLES | 2020-11-22 | 2020-12-06 | 2020-11-22 | 0 | 2.82 |
| BAKING_PAN | 2019-11-24 | 2019-11-24 | 2019-11-24 | 0 | 4.79 |
| BAKING_PAN | 2020-11-22 | 2020-12-20 | 2020-11-22 | 0 | 3.40 |
| BAKING_PAN | 2021-10-31 | 2021-10-31 | 2021-11-21 | -3 | 3.32 |
| BAKING_PAN | 2022-10-09 | 2022-10-09 | 2022-11-20 | -6 | 2.01 |
| BLANKET | 2019-12-15 | 2019-12-15 | 2019-11-24 | 3 | 2.08 |
| BLANKET | 2021-10-31 | 2021-10-31 | 2021-11-21 | -3 | 3.48 |
| BLANKET | 2022-12-18 | 2022-12-18 | 2022-11-20 | 4 | 3.47 |
| DRINKING_CUP | 2021-10-31 | 2021-10-31 | 2021-11-21 | -3 | 2.52 |
| DRINKING_CUP | 2022-12-11 | 2022-12-25 | 2022-11-20 | 3 | 4.62 |
