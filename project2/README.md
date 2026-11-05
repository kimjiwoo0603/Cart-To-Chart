# Project 2 (R Shiny)

## 폴더 구조

```
project2/
  app.R               # (예정) library() + pca.rds 읽기 + 5개 탭 조립
  R/                  # Shiny가 자동으로 불러옴
    pca_helpers.R     # 김지우: PCA 공용 함수
    tab_search.R      # (예정) A 정세은
    tab_explain.R     # (예정) B 안서연
    tab_ourshoes.R    # (예정) C 김지우
    tab_data1.R       # (예정) D 남지원
    tab_ai.R          # (예정) E 김다빈
  build/
    build_pca.R       # 김지우: 로컬에서 한 번만 실행 -> data/pca.rds
  data/               # git에 올리지 않음
```

## 처음 준비

1. 사이버캠퍼스의 `P2_for_students.zip`에서 `shoes/`, `shoes_meta.csv`, `selfcheck/`를 `project2/data/`에 복사
2. `pca.rds`는 김지우가 공유한 파일을 `project2/data/`에 넣기 (직접 만들려면 project2 폴더에서 `Rscript build/build_pca.R`, 약 2~3분)
3. 패키지: `install.packages(c("shiny", "magick"))` (app.R 안에는 install.packages() 넣지 않기)

## 공용 함수 (R/pca_helpers.R)

| 함수 | 입력 | 출력 |
| --- | --- | --- |
| `load_pca()` | `data/pca.rds` 경로 | mean, rotation, scores, sdev, var_ratio, meta, k_accuracy |
| `read_shoe(path)` | 카탈로그/self-check png | 4,096 벡터 |
| `prepare_upload(path)` | 업로드 jpg/png | 64x64 흑백으로 맞춘 4,096 벡터 |
| `vec_to_matrix(x)` | 4,096 벡터 | 64x64 행렬 |
| `get_scores(x, pca, K)` | 사진 벡터 | 앞 K개 PC 점수 |
| `reconstruct(x, pca, K)` | 사진 벡터 | 복원한 4,096 벡터 |
| `find_matches(x, pca, K, n, exclude_id, method)` | 사진 벡터 | rank, id, category, distance (가까운 순) |
| `predict_category(matches, rule)` | find_matches 결과 | 예측 카테고리 |
| `search_shoe(x, pca, K, ...)` | 사진 벡터 | matches, best_id, prediction, correct, reconstructed |

선택지: `method = "euclidean"`(기본) / `"cosine"`, `rule = "majority"`(top 5 다수결, 기본) / `"nearest"`(1등만).

## 규칙

- 자기 담당 파일만 고치기. input ID는 탭 이름으로 시작 (`search_K`, `explain_...`)
- 데이터는 `data/` 안에 두고 상대경로로 읽기 (`C:/Users/...` 금지)
- shinyapps.io Token/Secret은 공유하지 않기
