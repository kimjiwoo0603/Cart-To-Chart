# ============================================================
# pca_helpers.R  (담당: 김지우)
# ------------------------------------------------------------
# 모든 탭이 같이 쓰는 PCA 공용 함수.
# Shiny는 R/ 폴더 안의 .R 파일을 자동으로 불러오므로 app.R에서 source() 할 필요 없음.
#
# 사진 한 장 = 64 x 64 흑백 = 4,096개 숫자 (행 순서, 0 = 검정 ~ 255 = 흰색)
#
# 함수 목록
#   load_pca()          data/pca.rds 읽기
#   read_shoe()         카탈로그/self-check 사진(64x64 흑백) -> 4,096 벡터
#   prepare_upload()    업로드 사진(컬러, 아무 크기) -> 64x64 흑백 -> 4,096 벡터
#   vec_to_matrix()     4,096 벡터 -> 64x64 행렬 (그림 그릴 때)
#   get_scores()        사진의 PC 점수 (앞 K개)
#   reconstruct()       평균 신발 + 앞 K개 eigenshoe로 사진 복원
#   find_matches()      가장 가까운 카탈로그 사진 n개
#   predict_category()  top n으로 카테고리 예측
#   search_shoe()       위 단계를 한 번에 (Shoe Search / Our Shoes 탭용)
#
# [처음 읽는 사람을 위한 안내]
# PCA 를 "어떻게 계산하나"는 build/build_pca.R (앱 밖에서 한 번만 실행)
# PCA 를 "어떻게 쓰나"는 이 파일. 앱은 pca.rds 를 읽기만 하고 다시 계산하지 않는다 (빠름).
#
# 한 장의 사진이 검색되기까지 (search_shoe 안의 순서)
#   사진 -> 64x64 흑백 -> 4,096 숫자 (read_shoe / prepare_upload)
#        -> 평균 신발을 빼고 eigenshoe 와 곱하기 = PC 점수 K개 (get_scores)
#        -> 카탈로그 2,000장의 점수와 거리 비교 (find_matches)
#        -> 가까운 5장의 카테고리 다수결 (predict_category)
#
# 주의: data/pca.rds 와 data/shoes 사진은 git 에 없음 (용량 큼).
#       로컬 실행은 app.R 맨 위 [로컬에서 실행하는 법] 참고.
# ============================================================

library(magick)


# ------------------------------------------------------------
# 0. pca.rds 읽기
#    build/build_pca.R 이 만든 리스트:
#      mean       길이 4,096   평균 신발 (x̄)
#      rotation   4,096 x 100  eigenshoe(고유벡터), 열 하나가 PC 하나
#      scores     2,000 x 100  카탈로그 사진들의 PC 점수
#      sdev       PC별 표준편차 (전체)
#      var_ratio  PC별 분산 설명 비율 (전체, 합 = 1)
#      meta       id, category (2,000행)
#      k_accuracy K별 카탈로그 자기 제외 정확도 (기본 K 고를 때 참고)
# ------------------------------------------------------------
load_pca <- function(path = "data/pca.rds") {
  readRDS(path)
}


# ------------------------------------------------------------
# 1. 사진 -> 4,096 벡터
# ------------------------------------------------------------

# magick 이미지(64x64 흑백) -> 4,096 벡터 (행 순서). 과제 템플릿 app.R 의 코드와 같음.
img_to_vec <- function(img) {
  as.numeric(t(matrix(as.integer(image_data(img, channels = "gray")), 64, 64)))
}

# 카탈로그 / self-check 사진: 이미 64x64 흑백이라 그대로 읽기
read_shoe <- function(path) {
  img_to_vec(image_read(path))
}

# 업로드 사진: 크기·색이 제각각이라 카탈로그와 같은 형태로 맞춤
#   (1) 투명 배경 -> 흰색   (2) 흑백 변환
#   (3) 긴 변 기준으로 흰 여백을 채워 정사각형 (신발 비율 유지; 카탈로그 배경이 흰색이라 흰색으로 채움)
#   (4) 64x64로 축소
prepare_upload <- function(path) {
  img <- image_read(path)[1]                     # 여러 프레임(gif 등)이면 첫 장만
  img <- image_orient(img)                       # 휴대폰 사진의 회전 정보(EXIF) 반영
  img <- image_flatten(image_background(img, "white"))
  img <- image_convert(img, colorspace = "gray")
  info <- image_info(img)
  side <- max(info$width, info$height)
  img <- image_extent(img, sprintf("%dx%d", side, side), gravity = "center", color = "white")
  img <- image_resize(img, "64x64!")
  img_to_vec(img)
}

# 4,096 벡터 -> 64x64 행렬 (행 = 사진의 위->아래). 그림 그릴 때 사용.
#   예) image(t(vec_to_matrix(x))[, 64:1], col = gray.colors(256, 0, 1), axes = FALSE)
#   또는 as.raster(vec_to_matrix(x) / 255) 를 plot()
vec_to_matrix <- function(x) {
  matrix(x, nrow = 64, ncol = 64, byrow = TRUE)
}


# ------------------------------------------------------------
# 2. PC 점수와 복원
# ------------------------------------------------------------

# 점수 = (x - x̄) %*% 앞 K개 eigenshoe   -> 길이 K 벡터
get_scores <- function(x, pca, K) {
  as.numeric((x - pca$mean) %*% pca$rotation[, 1:K, drop = FALSE])
}

# 복원 = x̄ + 점수 %*% t(앞 K개 eigenshoe)   -> 4,096 벡터
#   화면에 그릴 때는 0~255 밖으로 나간 값을 잘라 줌
reconstruct <- function(x, pca, K, clip = TRUE) {
  z <- get_scores(x, pca, K)
  r <- pca$mean + as.numeric(pca$rotation[, 1:K, drop = FALSE] %*% z)
  if (clip) r <- pmin(pmax(r, 0), 255)
  r
}


# ------------------------------------------------------------
# 3. 매칭과 예측
# ------------------------------------------------------------

# 가장 가까운 카탈로그 사진 n개
#   method     "euclidean"(기본): 앞 K개 점수 공간에서의 유클리드 거리
#              "cosine": 1 - 코사인 유사도 (밝기 차이보다 모양 방향을 봄)
#   exclude_id 카탈로그 사진으로 검색할 때 그 사진 자신을 빼기 위한 id (과제 요구)
#   반환: rank, id, category, distance 열을 가진 data.frame (가까운 순)
find_matches <- function(x, pca, K, n = 5, exclude_id = NULL,
                         method = c("euclidean", "cosine")) {
  method <- match.arg(method)
  z  <- get_scores(x, pca, K)
  ZK <- pca$scores[, 1:K, drop = FALSE]

  d <- if (method == "euclidean") {
    sqrt(rowSums(sweep(ZK, 2, z)^2))
  } else {
    1 - as.numeric(ZK %*% z) / (sqrt(rowSums(ZK^2)) * sqrt(sum(z^2)))
  }

  if (!is.null(exclude_id)) d[pca$meta$id %in% exclude_id] <- Inf
  idx <- order(d)[1:n]

  data.frame(rank     = seq_len(n),
             id       = pca$meta$id[idx],
             category = pca$meta$category[idx],
             distance = d[idx],
             row.names = NULL)
}

# 카테고리 예측
#   rule "majority"(기본): top n 중 가장 많은 카테고리, 동점이면 1등 사진의 카테고리
#        "nearest": 1등 사진의 카테고리
predict_category <- function(matches, rule = c("majority", "nearest")) {
  rule <- match.arg(rule)
  if (rule == "nearest") return(matches$category[1])
  counts <- table(matches$category)
  top <- names(counts)[counts == max(counts)]
  if (length(top) == 1) top else matches$category[1]
}

# 한 번에: 사진 벡터 -> 매칭 + 예측 + 복원
#   true_category 를 주면 정답 여부(correct)도 계산
search_shoe <- function(x, pca, K, n = 5, exclude_id = NULL,
                        method = "euclidean", rule = "majority",
                        true_category = NULL) {
  m <- find_matches(x, pca, K, n = n, exclude_id = exclude_id, method = method)
  pred <- predict_category(m, rule = rule)
  list(matches       = m,
       best_id       = m$id[1],
       prediction    = pred,
       correct       = if (is.null(true_category)) NA else pred == true_category,
       reconstructed = reconstruct(x, pca, K))
}
