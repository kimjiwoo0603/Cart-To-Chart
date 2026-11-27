# Project 3 - Python Streamlit 앱 (담당: 김지우)

**규칙: Python만 사용.** HTML, JavaScript, CSS를 직접 넣지 않습니다.
(`st.markdown(..., unsafe_allow_html=True)`, `components.html()` 사용 금지)

```
streamlit/
  app.py              # 앱 본체 (탭: PCA, Data 1, Data 2, AI)
  requirements.txt    # 필요한 패키지
  .streamlit/config.toml   # 색상 테마
  data/               # git에 안 올림
```

## VS Code에서 처음 준비 (Windows, 한 번만)

1. **Python 설치**: https://www.python.org/downloads/ 에서 3.12 설치
   - 설치 첫 화면에서 **"Add python.exe to PATH" 체크** 꼭 하기
2. **VS Code 확장 설치**: VS Code 왼쪽 네모 4개 아이콘(Extensions) -> `Python` (Microsoft) 설치
3. **폴더 열기**: VS Code `File > Open Folder` -> `Cart-To-Chart\project3\streamlit`
4. **터미널 열기**: 위 메뉴 `Terminal > New Terminal`
5. **가상환경 만들기** (터미널에 한 줄씩):
   ```
   python -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   ```
   - `activate`에서 "스크립트를 실행할 수 없습니다" 오류가 나면 먼저
     `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` 입력 후 `Y`, 다시 activate
   - 줄 앞에 `(.venv)` 가 보이면 성공
6. **인터프리터 선택**: `Ctrl+Shift+P` -> `Python: Select Interpreter` -> `.venv` 고르기
7. **설치 확인**: 터미널에 `streamlit hello` -> 브라우저에 데모 앱이 뜨면 성공 (`Ctrl+C`로 끄기)

## 앱 실행 (매번)

```
.venv\Scripts\activate
streamlit run app.py
```

브라우저에 `http://localhost:8501` 이 열립니다. `app.py`를 저장하면 화면 오른쪽 위 **Rerun** (또는 Always rerun)으로 바로 반영됩니다. 끌 때는 터미널에서 `Ctrl+C`.

## Streamlit 동작 방식 (수업 내용)

- Shiny처럼 ui/server가 없고 **스크립트 하나를 위에서 아래로** 실행. `st.` 한 줄이 화면에 하나씩 순서대로 그려짐
- 위젯은 값을 바로 돌려줌: `region = st.selectbox(...)` -> `region`은 그냥 Python 변수
- 위젯을 건드릴 때마다 **스크립트 전체가 처음부터 다시 실행**됨
- 그래서 데이터 읽기, PCA처럼 느린 계산은 함수로 만들고 위에 `@st.cache_data`를 붙여 한 번만 실행
  (모델 객체처럼 큰 것은 `@st.cache_resource`)

## 메모

- PCA는 미리 계산한 결과를 읽기만 하기 (`@st.cache_data`로 한 번만 읽기)
- 패키지를 새로 쓰면 `requirements.txt`에 한 줄 추가
