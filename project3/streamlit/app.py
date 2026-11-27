# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색과 둥근 모서리는 .streamlit/config.toml 테마로만 꾸밈
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
# 구조: 위에서 아래로 한 번에 실행되는 스크립트 하나
#       (사이드바 -> 첫 화면 카드 -> 탭 4개)
# ============================================================

import pandas as pd
import plotly.express as px
import streamlit as st

st.set_page_config(
    page_title="Cart To Chart",
    page_icon=":material/shopping_cart:",
    layout="wide",
)


# ---------------- 데이터 읽기 ----------------
# 위젯을 누를 때마다 스크립트 전체가 다시 돌기 때문에
# @st.cache_data 로 파일은 처음 한 번만 읽고 그 결과를 재사용한다.
@st.cache_data
def load_reviews():
    df = pd.read_csv("data/weekly_reviews.csv", parse_dates=["week"])
    return df


reviews = load_reviews()


# ---------------- 공통 함수: 탭 머리말 ----------------
# 모든 탭이 같은 모양으로 시작하도록 "제목 + 한 줄 설명 + 담당자 배지"를 묶었다.
def tab_header(title, summary, owners):
    st.header(title)
    st.write(summary)
    # :violet-badge[...] 는 Streamlit 마크다운 문법 (HTML 아님)
    st.markdown(" ".join(f":violet-badge[:material/person: {name}]" for name in owners))


# ---------------- 사이드바 ----------------
with st.sidebar:
    st.title(":material/shopping_cart: Cart To Chart")
    st.caption("Ewha Statistical Graphics with Big Data, Fall 2026")
    st.divider()
    st.subheader("How to use")
    st.markdown(
        "1. Pick a tab at the top\n"
        "2. Change the widgets on the left of each tab\n"
        "3. Open the **Learn more** boxes for explanations"
    )
    st.divider()
    st.subheader("Team")
    st.markdown("Kim Jiwoo · Kim Dabin · Jeong Seeun · Nam Jiwon · An Seoyeon")


# ---------------- 첫 화면 ----------------
st.title("Cart To Chart")
st.markdown("#### From shopping carts to charts: shoe photos, Amazon purchases and reviews")

# 숫자 카드 4개 (테두리가 있는 카드 = st.container(border=True))
c1, c2, c3, c4 = st.columns(4)
with c1.container(border=True):
    st.metric("Shoe photos", "2,000", help="64 x 64 grayscale images")
with c2.container(border=True):
    st.metric("Pixels per photo", "4,096", help="Each photo becomes one row with 4,096 numbers")
with c3.container(border=True):
    st.metric("Review weeks", f"{reviews['week'].nunique():,}")
with c4.container(border=True):
    st.metric("Product types", reviews["product_type"].nunique())

st.space("small")

tab_pca, tab_d1, tab_d2, tab_ai = st.tabs([
    ":material/scatter_plot: PCA",
    ":material/insights: Data 1",
    ":material/travel_explore: Data 2",
    ":material/smart_toy: AI",
])


# ============================================================
# PCA 탭  (정세은: 심화 / 안서연: 설명)
# ============================================================
with tab_pca:
    tab_header(
        "PCA on shoe photos",
        "We summarise 4,096 pixels with a few principal components and use them to find similar shoes.",
        ["Jeong Seeun", "An Seoyeon"],
    )
    left, right = st.columns([1, 2])
    with left.container(border=True):
        st.subheader(":material/tune: Controls")
        st.slider("Number of components (K)", 1, 100, 34)
        st.selectbox("Photo", ["(photos will be added)"])
    with right.container(border=True):
        st.subheader(":material/image: Result")
        st.info("PCA results will appear here (read from a precomputed file).", icon=":material/hourglass_top:")

    with st.expander(":material/school: Learn more: key terms"):
        st.markdown(
            "- **Eigenshoe**: (to be written)\n"
            "- **PC1 / PC2**: (to be written)\n"
            "- **Score vs weight**: (to be written)"
        )


# ============================================================
# Data 1 탭  (남지원: Project 1 데이터 전체 분석)
# 아래 그래프는 P2의 주간 리뷰 요약으로 만든 미리보기 (틀 확인용)
# ============================================================
with tab_d1:
    tab_header(
        "Data 1: Amazon reviews over time",
        "Weekly review counts and ratings for six product types (preview with Project 2 data).",
        ["Nam Jiwon"],
    )

    left, right = st.columns([1, 3])
    with left.container(border=True):
        st.subheader(":material/filter_alt: Filters")
        types = sorted(reviews["product_type"].unique())
        chosen = st.multiselect("Product types", types, default=types[:3])
        measure = st.radio("Show", ["review_count", "avg_rating"],
                           format_func=lambda m: "Reviews per week" if m == "review_count" else "Average rating")

    # 위젯이 돌려준 값(chosen, measure)은 그냥 Python 변수라 바로 쓸 수 있다
    sub = reviews[reviews["product_type"].isin(chosen)]

    with right:
        if sub.empty:
            st.warning("Choose at least one product type.", icon=":material/warning:")
        else:
            k1, k2, k3 = st.columns(3)
            with k1.container(border=True):
                st.metric("Total reviews", f"{sub['review_count'].sum():,}")
            with k2.container(border=True):
                st.metric("Average rating", f"{sub['avg_rating'].mean():.2f}")
            with k3.container(border=True):
                peak = sub.loc[sub["review_count"].idxmax()]
                st.metric("Busiest week", peak["week"].strftime("%Y-%m-%d"), help=peak["product_type"])

            with st.container(border=True):
                fig = px.line(sub, x="week", y=measure, color="product_type",
                              labels={"week": "Week", "review_count": "Reviews per week",
                                      "avg_rating": "Average rating", "product_type": "Product"})
                fig.update_layout(margin=dict(l=10, r=10, t=10, b=10), legend_title_text="")
                st.plotly_chart(fig, width="stretch")

    with st.expander(":material/lightbulb: What did we find?"):
        st.write("(Findings and insights will be written here.)")


# ============================================================
# Data 2 탭  (김다빈: 새 데이터셋 EDA)
# ============================================================
with tab_d2:
    tab_header(
        "Data 2: Exploratory data analysis",
        "A dataset we did not use in Project 2. What did we learn that we did not know before?",
        ["Kim Dabin"],
    )
    a, b = st.columns(2)
    with a.container(border=True):
        st.subheader(":material/dataset: About the data")
        st.write("(Source, size, variables)")
    with b.container(border=True):
        st.subheader(":material/bar_chart: First look")
        st.info("Charts will appear here.", icon=":material/hourglass_top:")
    with st.container(border=True):
        st.subheader(":material/emoji_objects: What did we learn")
        st.write("(Insights)")


# ============================================================
# AI 탭  (김지우)
# ============================================================
with tab_ai:
    tab_header(
        "AI: how we used it",
        "Ethics statement, AI vs. our work for each tab, reflections and contributions.",
        ["Kim Jiwoo"],
    )
    s1, s2, s3, s4 = st.tabs(["Ethics statement", "AI vs. us", "Reflections", "Contributions"])
    with s1:
        with st.container(border=True):
            st.write("(Statement, signed by all members)")
    with s2:
        st.dataframe(
            pd.DataFrame({
                "Tab": ["PCA", "Data 1", "Data 2", "AI"],
                "What AI did": ["", "", "", ""],
                "What we did": ["", "", "", ""],
            }),
            hide_index=True, width="stretch",
        )
    with s3:
        for name in ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]:
            with st.expander(name):
                st.write("(1-2 paragraphs)")
    with s4:
        for name in ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]:
            with st.container(border=True):
                st.markdown(f"**{name}**: (what this member did)")
