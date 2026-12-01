# Project 3 Shiny: UI 가이드 + 배포 방법

## 1. 화면 구조 (app.R)

```
Cart To Chart | Home | PCA ▾ (Shoe Search, Explain PCA, Our Shoes) | Data 1 | Data 2 | AI |      ☀/☾
```

- `page_navbar` (bslib): 상단 네이비 바, 오렌지 강조. 색·글꼴은 `R/ui_common.R` 한 곳에서만 바꾼다.
- 기본 화면 = 다크 모드(네이비 배경 + 오렌지 포인트). 오른쪽 끝 ☾/☀ 로 밝은 모드 전환 (`input_dark_mode`).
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
**P2 배포 폴더(`팀플\Project 2\cart-to-chart-deploy`)에서는 배포하지 않는다.**
그 폴더 안 `rsconnect/shinyapps.io/cart-to-chart/cart-to-chart.dcf` 가 "이 폴더 = P2 앱" 이라는 기록이라, 거기서 배포하면 P2 앱이 바뀐다.

### 3-1. 패키지 확인 (RStudio 콘솔, 한 번만)
```r
packageVersion("bslib")   # 0.6.0 이상이면 OK
packageVersion("shiny")   # 1.8.0 이상이면 OK
# 낮으면: install.packages(c("shiny", "bslib"))   <- 콘솔에서만. app.R 에는 넣지 않기
rsconnect::accounts()     # name 에 cart-to-chart 가 보이면 P2 때 연결한 계정이 그대로 있음
```

### 3-2. 새 배포 폴더 만들기
최종 모양:
```
팀플\Project 3\cart-to-chart-p3-deploy\
├─ app.R
├─ R\            (저장소 project3/shiny/R 전체)
└─ data\
   ├─ pca.rds              (P2 배포 폴더 data\ 에서 복사)
   ├─ shoes\               (2,000장, P2 배포 폴더에서 복사)
   ├─ selfcheck\           (사진 + labels.csv, P2 배포 폴더에서 복사)
   ├─ our_shoes\           (저장소 project3/shiny/data/our_shoes)
   ├─ weekly_reviews.csv   (저장소 project3/shiny/data)
   └─ (Data 2 데이터 파일)
```
- 저장소 폴더를 통째로 배포하지 않는다: `build/`, `.md` 등 불필요한 파일이 같이 올라간다.
- `rsconnect\` 폴더는 복사하지 않는다 (복사하면 P2 앱 기록까지 따라옴).

### 3-3. 로컬에서 먼저 실행
새 폴더의 `app.R` 을 열고 [Run App]. Home, PCA 3개, Data 1, Data 2, AI 를 한 번씩 눌러 에러가 없는지 본다.

### 3-4. 배포 (RStudio 콘솔)
```r
rsconnect::deployApp(
  appDir  = "C:/Users/kjw06/Desktop/EWHA/2학년/2학기/빅데이터시각화/팀플/Project 3/cart-to-chart-p3-deploy",
  appName = "cart-to-chart-p3",   # 새 앱 이름. 이게 있어야 P2 와 따로 만들어짐
  account = "cart-to-chart"
)
```
- 경로는 `/` 로 쓴다 (`\` 는 R 에서 오류).
- 업로드할 파일 목록이 나오면 `data/shoes/...` 가 들어 있는지 확인. 5~10분 걸릴 수 있다.
- 끝나면 브라우저가 `https://cart-to-chart.shinyapps.io/cart-to-chart-p3/` 로 열린다.
- 혹시 "Update application currently deployed at .../cart-to-chart/?" 처럼 P2 주소를 묻는 질문이 나오면 **No** 후 폴더/appName 을 다시 확인.
- RStudio 오른쪽 위 파란 [Publish] 버튼은 쓰지 않는다 (앱 이름을 실수로 고르기 쉬움).

### 3-5. 배포 후 확인
1. 새 주소에서 모든 탭이 열리는지, Shoe Search 에서 [Search] 가 되는지
2. P2 주소 `https://cart-to-chart.shinyapps.io/cart-to-chart/` 가 예전 그대로인지
3. 에러가 나면 콘솔에서 `rsconnect::showLogs(appName = "cart-to-chart-p3", account = "cart-to-chart")`

### 3-6. 다음 배포부터
팀원 수정본을 받으면 새 폴더의 `app.R`, `R\` 만 덮어쓰고 3-4 명령을 다시 실행하면 `cart-to-chart-p3` 만 업데이트된다.

용량: pca.rds 약 4.5MB + 사진 수 MB 라 shinyapps.io 한도(1GB)보다 훨씬 작다.
무료 플랜은 한 달 25 active hours 이므로 확인이 끝나면 탭을 닫는다.
