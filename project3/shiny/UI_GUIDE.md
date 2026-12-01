# Project 3 Shiny: UI 가이드 + 배포 방법

## 1. 화면 구조 (app.R)

```
Cart To Chart | Home | PCA ▾ (Shoe Search, Explain PCA, Our Shoes) | Data 1 | Data 2 | AI |      ☀/☾
```

- `page_navbar` (bslib): 상단 네이비 바, 오렌지 강조. 색·글꼴은 `R/ui_common.R` 한 곳에서만 바꾼다.
- 오른쪽 끝 ☀/☾ = 다크 모드 전환 (`input_dark_mode`).
- 처음 접속하면 사용법 안내창 (`modalDialog`).
- Home 탭: 숫자 상자 4개(`value_box`) + 탭 바로가기 카드(`nav_select`) + 용어 설명(`accordion`).

## 2. 내 탭에 적용하는 법 (팀원용)

`R/ui_common.R` 에 함수가 준비되어 있다. 예시는 `R/tab_search.R`(Shoe Search)에 전부 적용되어 있음.

| 하고 싶은 것 | 쓰는 함수 | 예시 |
|---|---|---|
| 탭 맨 위 질문 + 한 줄 답 | `tab_intro()` | `tab_intro("Question: ...", "What we learned: ...")` |
| 왼쪽 입력, 오른쪽 결과 (사이드바 접기 가능) | `layout_sidebar()` | `layout_sidebar(sidebar = sidebar(title = "Options", 입력들), 결과들)` |
| 그래프를 카드로 + 전체화면 버튼 | `plot_card()` | `plot_card("Figure 1", plotOutput("data2_plot1"), footer = "한 줄 해석")` |
| 카드 여러 장 나란히 | `layout_columns()` | `layout_columns(col_widths = c(6, 6), 카드1, 카드2)` |
| 한 카드 안에서 탭 나누기 | `navset_card_tab()` | `navset_card_tab(nav_panel("Plot", ...), nav_panel("Table", ...))` |
| 입력 이름 옆 ⓘ 설명 | `info_label()` | `sliderInput("x", info_label("K", "설명"), ...)` |
| 용어 설명 접기/펴기 | `terms_box()` | `terms_box(c("Score" = "설명", "Weight" = "설명"))` |
| 결과를 큰 숫자로 강조 | `value_box()` | `value_box("Accuracy", "75.5%")` |
| 무거운 계산은 버튼 눌렀을 때만 | `actionButton` + `eventReactive` | `r <- eventReactive(input$x_go, ignoreNULL = FALSE, { ... })` |
| 계산 중 진행 막대 | `withProgress()` | `withProgress(message = "Computing...", { ... })` |
| 끝나면 짧은 알림 | `showNotification()` | `showNotification("Done", duration = 3)` |

규칙: 색을 새로 정하지 말고(`#232F3E` 네이비, `#FF9900` 오렌지만), 이모지는 쓰지 않는다.
`tabPanel("제목", ...)` 의 제목을 바꾸면 `R/tab_home.R` 의 `nav_select(...)` 도 같이 바꾼다.

## 3. 새 앱으로 배포 (P2 앱을 덮어쓰지 않기)

P2 앱 `https://cart-to-chart.shinyapps.io/cart-to-chart/` 은 그대로 둔다.
**P2 배포 폴더(`팀플\Project 2\cart-to-chart-deploy`)에서는 배포하지 않는다.** 그 폴더의 `rsconnect/` 기록이 P2 앱을 가리킨다.

1. 새 폴더를 만든다: `팀플\Project 3\cart-to-chart-p3-deploy`
2. 저장소의 `project3/shiny/` 에서 `app.R`, `R/` 폴더를 새 폴더로 복사한다 (`build/` 는 필요 없음).
3. 새 폴더 안에 `data/` 를 만들고 아래를 넣는다.
   - `pca.rds` (P2 배포 폴더의 `data/pca.rds` 복사, 또는 `build/build_pca.R` 다시 실행)
   - `shoes/` (2,000장), `selfcheck/` (사진 + `labels.csv`)
   - `our_shoes/`, `weekly_reviews.csv` (저장소 `project3/shiny/data/` 에 있음)
   - Data 2 데이터 (다빈님 탭이 쓰는 파일)
4. RStudio에서 새 폴더의 `app.R` 을 열고 [Run App] 으로 먼저 확인한다.
5. RStudio 콘솔에서 (앱 이름을 꼭 적는다):

```r
rsconnect::deployApp(
  appDir  = "C:/Users/kjw06/Desktop/EWHA/2학년/2학기/빅데이터시각화/팀플/Project 3/cart-to-chart-p3-deploy",
  appName = "cart-to-chart-p3",
  account = "cart-to-chart"
)
```

6. 주소: `https://cart-to-chart.shinyapps.io/cart-to-chart-p3/`
   - 콘솔에 "Update application currently deployed at .../cart-to-chart/?" 같은 질문이 나오면 **No** 하고 멈춘다 (P2 앱 덮어쓰기라는 뜻).
7. 두 번째 배포부터는 같은 폴더에서 같은 명령을 다시 실행하면 `cart-to-chart-p3` 만 업데이트된다.

용량: pca.rds 약 4.5MB + 사진 수 MB 라 shinyapps.io 한도(1GB)보다 훨씬 작다.
무료 플랜은 한 달 25 active hours 이므로 확인이 끝나면 탭을 닫는다.
