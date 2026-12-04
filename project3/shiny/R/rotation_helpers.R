# ============================================================
# rotation_helpers.R  (담당: 안서연)
# ------------------------------------------------------------
# Explain PCA 8단계(Rotated shoes)에서 쓰는 사진 회전·정렬 함수.
# build/build_rotation.R (정확도 미리 계산)과 앱(예시 그림)이 같이 씀.
# 사진 = 4,096 벡터 (행 순서, 0 = 검정 ~ 255 = 흰색), vec_to_matrix() 는 pca_helpers.R
#
#   rotate_vec(v, deg)   사진을 deg 도 반시계로 회전 (크기·캔버스 그대로, 바깥은 흰색)
#   normalize_box(v)     신발을 감싸는 상자를 잘라 긴 변 56칸으로 맞추고 가운데에 놓기
#   long_axis_angle(v)   신발의 긴 축이 수평선과 이루는 각도 (픽셀 좌표의 2x2 PCA)
#   align_vec(v)         긴 축을 수평으로 돌리고, 밑창이 아래로 오게 한 뒤 normalize_box
# ============================================================

# 최근접 픽셀로 직접 회전 (magick 은 회전하면 캔버스가 커져서 신발이 작아지므로 쓰지 않음)
rotate_vec <- function(v, deg) {
  if (deg == 0) return(v)
  m <- vec_to_matrix(v); th <- deg * pi / 180
  r0 <- 32.5; c0 <- 32.5
  rr <- row(m) - r0; cc <- col(m) - c0
  # 출력 픽셀 (r, c) 가 원본 어디서 왔는지 (역회전)
  sr <- round( cos(th) * rr + sin(th) * cc + r0)
  sc <- round(-sin(th) * rr + cos(th) * cc + c0)
  ok <- sr >= 1 & sr <= 64 & sc >= 1 & sc <= 64
  out <- matrix(255, 64, 64); out[ok] <- m[cbind(sr[ok], sc[ok])]
  as.numeric(t(out))
}

# 크기·위치 정규화: 어두운 픽셀(< 230)을 감싸는 상자 -> 긴 변 56칸 -> 64x64 가운데
normalize_box <- function(v) {
  m <- vec_to_matrix(v); dk <- m < 230
  if (!any(dk)) return(v)
  r <- range(which(rowSums(dk) > 0)); c <- range(which(colSums(dk) > 0))
  sub <- m[r[1]:r[2], c[1]:c[2], drop = FALSE]
  h <- nrow(sub); w <- ncol(sub); s <- 56 / max(h, w)
  nh <- max(1, round(h * s)); nw <- max(1, round(w * s))
  ri <- pmin(h, pmax(1, round((seq_len(nh) - 0.5) / s + 0.5)))
  ci <- pmin(w, pmax(1, round((seq_len(nw) - 0.5) / s + 0.5)))
  out <- matrix(255, 64, 64); r0 <- (64 - nh) %/% 2; c0 <- (64 - nw) %/% 2
  out[r0 + seq_len(nh), c0 + seq_len(nw)] <- sub[ri, ci, drop = FALSE]
  as.numeric(t(out))
}

# 긴 축 각도: 어두운 정도(255 - 값)를 무게로 한 픽셀 좌표의 2x2 공분산 -> 첫 고유벡터
#   무게 30 미만(거의 흰 배경)은 0 으로 버림. 좌표: 가로 = 열, 세로 = 위로 갈수록 +
long_axis_angle <- function(v) {
  m <- vec_to_matrix(v); w <- pmax(255 - m, 0); w[w < 30] <- 0
  if (sum(w) == 0) return(0)
  s <- sum(w)
  xx <- col(m) - sum(w * col(m)) / s
  yy <- -(row(m) - sum(w * row(m)) / s)
  C <- matrix(c(sum(w * xx^2), sum(w * xx * yy), sum(w * xx * yy), sum(w * yy^2)), 2) / s
  e <- eigen(C)$vectors[, 1]
  atan2(e[2], e[1]) * 180 / pi
}

# 정렬: 긴 축을 수평으로 -> 고유벡터는 부호가 정해지지 않아 위아래가 뒤집힐 수 있으므로
#   아래쪽(밑창)이 더 무겁도록 필요하면 180도 더 -> 크기·위치 정규화
align_vec <- function(v) {
  v2 <- rotate_vec(v, -long_axis_angle(v))
  w2 <- pmax(255 - vec_to_matrix(v2), 0)
  rs <- rowSums(w2)
  if (sum(rs) == 0) return(v)                      # 신발 픽셀이 없는(전부 흰) 사진은 그대로
  cm <- sum(rs * seq_len(64)) / sum(rs)
  if (sum(rs[seq_len(64) > cm]) < sum(rs[seq_len(64) < cm])) v2 <- rotate_vec(v2, 180)
  normalize_box(v2)
}
