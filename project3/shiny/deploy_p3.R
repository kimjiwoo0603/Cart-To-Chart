# ============================================================
# deploy_p3.R  (김지우)  - 터미널에서 P3 Shiny 앱 확인·복사·배포
# ------------------------------------------------------------
# 터미널(PowerShell)에서 이 파일이 있는 폴더(project3/shiny)로 이동한 뒤:
#   Rscript deploy_p3.R check    # 1) 패키지·계정·파일 확인 (아무것도 안 바꿈)
#   Rscript deploy_p3.R copy     # 2) 새 배포 폴더 만들고 코드+데이터 복사
#   Rscript deploy_p3.R run      # 3) 새 폴더에서 앱 실행 (브라우저 열림, 끝내려면 Ctrl+C)
#   Rscript deploy_p3.R deploy   # 4) shinyapps.io 에 cart-to-chart-p3 로 배포
#   Rscript deploy_p3.R logs     # 5) 배포된 앱 에러 로그 보기
# P2 앱(cart-to-chart)은 건드리지 않는다: 새 폴더 + 새 appName 만 사용.
# ============================================================

# ---- 경로 설정 (다르면 여기만 고치기) ------------------------
TEAM   <- "C:/Users/kjw06/Desktop/EWHA/2학년/2학기/빅데이터시각화/팀플"
P2_DIR <- file.path(TEAM, "Project 2", "cart-to-chart-deploy")    # pca.rds, shoes, selfcheck 가져올 곳
NEW_DIR <- file.path(TEAM, "Project 3", "cart-to-chart-p3-deploy") # 새로 만들 배포 폴더
REPO_DIR <- getwd()                                               # 지금 폴더 = 저장소 project3/shiny
APP_NAME <- "cart-to-chart-p3"
ACCOUNT  <- "cart-to-chart"

mode <- commandArgs(trailingOnly = TRUE)[1]
if (is.na(mode)) mode <- "check"
ok <- function(cond, msg) cat(if (cond) "[OK]  " else "[X]   ", msg, "\n", sep = "")

if (mode == "check") {
  ok(file.exists(file.path(REPO_DIR, "app.R")), paste("저장소 app.R:", REPO_DIR))
  ok(packageVersion("shiny") >= "1.8.0", paste("shiny", packageVersion("shiny"), "(1.8.0 이상)"))
  ok(packageVersion("bslib") >= "0.6.0", paste("bslib", packageVersion("bslib"), "(0.6.0 이상)"))
  ok(requireNamespace("rsconnect", quietly = TRUE), "rsconnect 설치됨")
  acc <- tryCatch(rsconnect::accounts(), error = function(e) NULL)
  ok(!is.null(acc) && ACCOUNT %in% acc$name, paste("shinyapps.io 계정", ACCOUNT, "연결됨"))
  for (f in c("pca.rds", "shoes", "selfcheck"))
    ok(file.exists(file.path(P2_DIR, "data", f)), paste("P2 폴더 data/", f, sep = ""))
  if (dir.exists(file.path(P2_DIR, "data", "shoes")))
    cat("      shoes 사진 수:", length(list.files(file.path(P2_DIR, "data", "shoes"))), "\n")
  cat("새 배포 폴더:", NEW_DIR, if (dir.exists(NEW_DIR)) "(이미 있음)" else "(아직 없음 -> copy 로 생성)", "\n")
}

if (mode == "copy") {
  dir.create(file.path(NEW_DIR, "data"), recursive = TRUE, showWarnings = FALSE)
  # 코드: app.R + R 폴더 (저장소에서)
  file.copy(file.path(REPO_DIR, "app.R"), NEW_DIR, overwrite = TRUE)
  file.copy(file.path(REPO_DIR, "R"), NEW_DIR, recursive = TRUE, overwrite = TRUE)
  # 그림: www 폴더 (용어 설명 그림 www/terms/*.png)
  file.copy(file.path(REPO_DIR, "www"), NEW_DIR, recursive = TRUE, overwrite = TRUE)
  # 데이터: 저장소에 있는 것 (our_shoes, weekly_reviews.csv, Data 2 파일 등)
  repo_data <- setdiff(list.files(file.path(REPO_DIR, "data")), ".gitkeep")
  file.copy(file.path(REPO_DIR, "data", repo_data), file.path(NEW_DIR, "data"), recursive = TRUE, overwrite = TRUE)
  # 데이터: git 에 없는 것 (P2 배포 폴더에서)
  for (f in c("pca.rds", "shoes", "selfcheck"))
    file.copy(file.path(P2_DIR, "data", f), file.path(NEW_DIR, "data"), recursive = TRUE, overwrite = TRUE)
  # rsconnect 폴더는 복사하지 않음 (P2 앱 기록)
  cat("복사 완료:", NEW_DIR, "\n"); print(list.files(NEW_DIR, recursive = FALSE))
  cat("data/:", list.files(file.path(NEW_DIR, "data")), "\n")
}

if (mode == "run") {
  shiny::runApp(NEW_DIR, launch.browser = TRUE)
}

if (mode == "deploy") {
  # 새 폴더가 있고, 그 안에 P2 앱 기록(cart-to-chart.dcf)이 없을 때만 배포
  stopifnot(dir.exists(NEW_DIR),
            !file.exists(file.path(NEW_DIR, "rsconnect", "shinyapps.io", ACCOUNT, "cart-to-chart.dcf")))
  rsconnect::deployApp(appDir = NEW_DIR, appName = APP_NAME, account = ACCOUNT,
                       launch.browser = FALSE, forceUpdate = TRUE)
  cat("배포 주소: https://", ACCOUNT, ".shinyapps.io/", APP_NAME, "/\n", sep = "")
}

if (mode == "logs") {
  rsconnect::showLogs(appName = APP_NAME, account = ACCOUNT, entries = 100)
}
