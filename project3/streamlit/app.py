# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> st.markdown(..., unsafe_allow_html=True), components.html 금지
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
# ============================================================

import streamlit as st

st.set_page_config(page_title="Cart To Chart", layout="wide")

st.title("Cart To Chart")   # 앱 제목 = 팀 이름

tab_pca, tab_data1, tab_data2, tab_ai = st.tabs(["PCA", "Data 1", "Data 2", "AI"])

with tab_pca:
    st.header("PCA")
    st.info("신발 사진 PCA (Shiny 버전 정리 후 옮길 예정)")

with tab_data1:
    st.header("Data 1")
    st.info("Project 1 데이터셋 전체 분석 (준비 중)")

with tab_data2:
    st.header("Data 2")
    st.info("새 데이터셋 EDA (준비 중)")

with tab_ai:
    st.header("AI")
    st.info("윤리 서약, AI vs 우리 비교, 소감, 기여 (준비 중)")
