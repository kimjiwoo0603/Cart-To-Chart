# ============================================================
# build_streamlit_pca.R  (담당: 김지우)
# ------------------------------------------------------------
# Streamlit 앱(Python)의 PCA 페이지가 쓸 파일을 만든다.
# Python 은 pca.rds 를 못 읽으니, 필요한 숫자만 작은 이진 파일(gzip 압축)로 꺼내 둔다.
# PCA 를 다시 계산하지 않음: Shiny 와 똑같은 pca.rds 를 그대로 옮기므로 두 앱의 결과가 같다.
#
# 실행: project3/shiny 폴더에서
#   Rscript build/build_streamlit_pca.R "사진 폴더"
#   사진 폴더를 안 주면 Project 2 배포 폴더의 data/shoes 를 씀 (deploy_p3.R 의 P2_DIR 과 같은 곳)
#   필요: data/pca.rds, 사진 0001.png ~ 2000.png
#
# 결과 (project3/streamlit/data/, git 에 올림):
#   pca_mean.f32.gz      평균 신발 4,096개 (float32)
#   pca_rotation.f32.gz  eigenshoe 4,096 x 100 (float32, 열 순서 = R 행렬 그대로)
#   pca_scores.f32.gz    카탈로그 점수 2,000 x 100 (float32, 열 순서)
#   shoes_photos.u8.gz   카탈로그 사진 2,000 x 4,096 (0~255 정수, 사진 한 장씩 이어 붙임)
#   pca_meta.csv         id, category, PC별 sdev / var_ratio (앞 100개)
#   pca_k_accuracy.csv   K별 자기 제외 정확도 (pca.rds 의 k_accuracy 그대로)
# ============================================================

source("R/pca_helpers.R")   # read_shoe(): 64x64 흑백 사진 -> 4,096 벡터 (행 순서)

args <- commandArgs(trailingOnly = TRUE)
TEAM <- "C:/Users/kjw06/Desktop/EWHA/2학년/2학기/빅데이터시각화/팀플"
shoes_dir <- if (length(args) >= 1) args[1] else file.path(TEAM, "Project 2", "cart-to-chart-deploy", "data", "shoes")
out_dir <- "../streamlit/data"

pca <- readRDS("data/pca.rds")
paths <- file.path(shoes_dir, sprintf("%04d.png", pca$meta$id))
if (!all(file.exists(paths))) stop("사진이 없습니다: ", shoes_dir, " 안에 0001.png ~ 2000.png 가 있어야 해요")

# 사진 2,000장 -> 2,000 x 4,096 정수 (약 10초)
photos <- t(vapply(paths, read_shoe, numeric(4096)))
if (all(photos == 255)) stop("사진이 모두 흰색입니다. 진짜 신발 사진 폴더인지 확인해 주세요")

# [점검] 사진으로 다시 계산한 점수가 pca.rds 의 점수와 같은지 (같은 사진, 같은 순서인지 확인)
z1 <- as.numeric((photos[1:20, ] - matrix(pca$mean, 20, 4096, byrow = TRUE)) %*% pca$rotation[, 1])
stopifnot(max(abs(z1 - pca$scores[1:20, 1])) < 1e-3)

# gzip 으로 압축한 이진 파일 쓰기 (size = 4 -> float32, size = 1 -> 0~255 정수)
put <- function(x, file, what = c("f32", "u8")) {
  con <- gzfile(file.path(out_dir, file), "wb")
  if (match.arg(what) == "f32") writeBin(as.numeric(x), con, size = 4, endian = "little")
  else writeBin(as.integer(round(x)), con, size = 1)
  close(con)
}
put(pca$mean, "pca_mean.f32.gz")
put(pca$rotation[, 1:100], "pca_rotation.f32.gz")
put(pca$scores[, 1:100], "pca_scores.f32.gz")
put(t(photos), "shoes_photos.u8.gz", "u8")      # t(): 사진 한 장(4,096개)씩 이어지게

meta <- data.frame(id = pca$meta$id, category = pca$meta$category)
meta$sdev <- c(pca$sdev[1:100], rep(NA, nrow(meta) - 100))
meta$var_ratio <- c(pca$var_ratio[1:100], rep(NA, nrow(meta) - 100))
write.csv(meta, file.path(out_dir, "pca_meta.csv"), row.names = FALSE)
write.csv(pca$k_accuracy, file.path(out_dir, "pca_k_accuracy.csv"), row.names = FALSE)

cat("저장 완료:", out_dir, "\n")
print(file.info(list.files(out_dir, pattern = "^(pca_|shoes_)", full.names = TRUE))["size"])
