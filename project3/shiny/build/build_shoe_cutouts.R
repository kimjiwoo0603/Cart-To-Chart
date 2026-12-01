# ============================================================
# build_shoe_cutouts.R  (담당: 김지우)
# ------------------------------------------------------------
# Our Shoes 신발장에 올릴 "배경 없는" 신발 사진을 한 번만 만든다.
#   data/our_shoes/*.jpg  ->  www/our_shoes_cut/*.png (흰 배경을 투명하게)
# 방법: 사진 네 모서리에서 시작해 이어진 흰색(비슷한 색 2% 이내. 더 크면 흰 운동화가 같이 지워짐)만 투명하게 칠함
#   -> 신발 안쪽의 흰 부분(흰 운동화 등)은 배경과 이어져 있지 않으면 그대로 남음
# 검색(Shoe Search)은 원본 사진을 그대로 씀. 이 그림은 화면 표시용
# 실행: project3/shiny 폴더에서  Rscript build/build_shoe_cutouts.R
# 사진을 새로 넣으면 이 파일을 다시 실행
# ============================================================
library(magick)
dir.create("www/our_shoes_cut", recursive = TRUE, showWarnings = FALSE)

for (f in list.files("data/our_shoes", pattern = "\\.(jpe?g|png)$", ignore.case = TRUE)) {
  img <- image_read(file.path("data/our_shoes", f)) |> image_scale("400x")   # 화면용이라 작게
  img <- image_border(img, "white", "2x2")             # 가장자리를 흰색으로 이어 줌 (모서리가 막혀도 한 번에 칠해지게)
  img <- image_fill(img, "none", point = "+0+0", fuzz = 2)
  # 테두리에 남는 흰 띠 없애기: 투명도(알파) 경계를 2픽셀 안쪽으로 줄이고 살짝 흐리게
  mask <- image_channel(img, "alpha") |> image_morphology("Erode", "Disk:2") |> image_blur(0, 0.8)
  img <- image_composite(img, mask, operator = "CopyOpacity")
  img <- image_trim(img)                                # 투명한 테두리 잘라내기
  image_write(img, file.path("www/our_shoes_cut", sub("\\.[^.]+$", ".png", f)), format = "png")
}
cat("저장:", list.files("www/our_shoes_cut"), "\n")
