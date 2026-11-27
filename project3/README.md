# Project 3 (R Shiny + Python Streamlit)

Project 2 사이트를 바탕으로 더 깊게 만듭니다. `project2/` 는 제출본이라 **건드리지 않습니다.**

## 폴더 구조

```
project3/
  shiny/        # R Shiny 앱 (P2 코드를 복사해서 시작)
    app.R
    R/          # tab_*.R, pca_helpers.R
    build/      # build_pca.R (로컬에서 한 번만 실행 -> data/pca.rds)
    data/       # git에 안 올림 (shoes/, selfcheck/, shoes_meta.csv, pca.rds)
  streamlit/    # Python Streamlit 앱 (Shiny 정리 후 시작)
```

## 탭 구성 (두 앱 모두 같게, 앱 제목 = 팀 이름 Cart To Chart)

| 탭 | 내용 |
| --- | --- |
| PCA | 같은 신발 사진, P2보다 더 깊게 (설명 + 심화) |
| Data 1 | Project 1 데이터셋 하나, 전체 분석 |
| Data 2 | Project 2에서 안 쓴 데이터셋, EDA ("What did you learn") |
| AI | 윤리 서약(전원 서명), 탭별 AI vs 우리 요약(두 앱 모두), 개인 소감, 개인 기여 |

Data 1 / Data 2 중 하나 이상은 고차원 데이터(p > n).

## 역할

- 정세은: PCA 심화 (score/weight, 회귀와 연결, 더 좋은 모델/정확도)
- 안서연: PCA 설명 (eigenshoe, PC1/PC2 의미, 용어)
- 남지원: Data 1 전체 분석
- 김다빈: Data 2 EDA
- 김지우: UI 개선, 배포, AI 탭, Streamlit 앱 전체
- 모두: UI/속도/사용성 개선, 설명 많이, 자기 파트에서 새로운 시도 2개 이상

## 일정

- 12/1(화): 배포하기에 너무 크면 교수님께 알리기
- 12/3(목): 각자 파트 완료, 오프라인 수업에서 수정사항 논의 -> 이후 Streamlit
- 12/7(월) 23:59: `P3_TeamName.zip` 제출 (코드만, 데이터 제외). 이후 수정 불가
- 12/8, 12/10: 시연

## 실행 (Shiny)

1. `project2/data/` 의 `shoes/`, `selfcheck/`, `shoes_meta.csv`, `pca.rds` 를 `project3/shiny/data/` 에 복사
2. RStudio에서 `project3/shiny/app.R` 열고 **Run App**
3. PCA는 `build/build_pca.R` 로 미리 계산한 `pca.rds` 를 읽기만 함 (앱 안에서 다시 계산하지 않기)

## 배포

- Shiny는 **새 appName** 으로 배포: `rsconnect::deployApp(appName = "cart-to-chart-p3")`
- P2 앱(`cart-to-chart`)을 덮어쓰지 않도록 appName을 꼭 지정하기
- shinyapps.io Token/Secret은 공유하지 않기

## 규칙

- 자기 담당 파일만 고치기, input ID는 탭 이름으로 시작
- 경로는 상대경로만 (`C:/Users/...` 금지), app.R 안에 install.packages() 넣지 않기
