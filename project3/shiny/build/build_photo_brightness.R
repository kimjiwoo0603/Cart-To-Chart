# ============================================================
# build_photo_brightness.R  (담당: 안서연)
# ------------------------------------------------------------
# Explain PCA 탭 3단계(Eigenshoes)의 "PC1 score vs 사진 밝기" 산점도용 표를 미리 만든다.
# 사진 밝기 = 픽셀 4,096개의 평균 (0 = 검정 ~ 255 = 흰색)
# 사진 2,000장을 읽는 데 약 9초가 걸려 앱 안에서 계산하지 않고 CSV로 저장해 읽기만 한다.
#
# 실행: project3/shiny 폴더에서  Rscript build/build_photo_brightness.R
#   필요: data/shoes/0001.png ~ 2000.png, data/shoes_meta.csv
#   결과: data/photo_brightness.csv (id, brightness) 2,000행, git에 올림(.gitignore 예외)
#   행 순서 = shoes_meta.csv 순서 = pca.rds 의 scores 행 순서
# ============================================================

source("R/pca_helpers.R")   # read_shoe()

meta  <- read.csv("data/shoes_meta.csv")
paths <- file.path("data/shoes", sprintf("%04d.png", meta$id))
stopifnot(all(file.exists(paths)))

brightness <- vapply(paths, function(f) mean(read_shoe(f)), numeric(1))
out <- data.frame(id = meta$id, brightness = round(unname(brightness), 3))

# [점검] pca.rds 의 사진 순서와 같은지
pca <- readRDS("data/pca.rds")
stopifnot(identical(pca$meta$id, out$id))

write.csv(out, "data/photo_brightness.csv", row.names = FALSE)
cat("저장 완료: data/photo_brightness.csv (", nrow(out), "행 )\n")
cat("cor(PC1 score, brightness) =", round(cor(pca$scores[, 1], out$brightness), 3), "\n")
