# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색과 모양은 .streamlit/config.toml 테마, 움직임은 time.sleep + st.empty 로만 만듦
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
#
# 콘셉트: "Cart To Chart 마트"
#   - 앱 = 마트, 각 탭 = 진열대(Aisle), 왼쪽 바 = 매장 안내도(목차)
#   - 첫 화면: 카트가 진열대를 지나 차트가 되는 인트로 모션 (한 번만)
#   - 왼쪽 아래 "쇼핑 리스트": 둘러본 진열대가 체크되고 카트가 채워짐
# ============================================================

import time

import pandas as pd
import plotly.express as px
import streamlit as st

st.set_page_config(
    page_title="Cart To Chart",
    page_icon="🛒",
    layout="wide",
)

MEMBERS = ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]

# 진열대(페이지) 목록: (이름, 이모지, 한 줄 설명)
AISLES = [
    ("Entrance", "🏪", "Start here: what this app is about"),
    ("PCA", "👟", "How 4,096 pixels shrink to a few numbers"),
    ("Data 1", "📦", "Amazon reviews week by week"),
    ("Data 2", "🔎", "A brand-new dataset, explored"),
    ("AI", "🤖", "How we used AI, and our receipt"),
]


# ---------------- 데이터 읽기 ----------------
# 위젯을 누를 때마다 스크립트 전체가 다시 돌기 때문에
# @st.cache_data 로 파일은 처음 한 번만 읽고 그 결과를 재사용한다.
@st.cache_data
def load_reviews():
    return pd.read_csv("data/weekly_reviews.csv", parse_dates=["week"])


reviews = load_reviews()
weekly_total = reviews.groupby("week", as_index=False)["review_count"].sum()


# ---------------- 쇼핑 리스트 (둘러본 진열대 기록) ----------------
# st.session_state 는 새로고침 전까지 값을 기억하는 사전(dict)이다.
if "visited" not in st.session_state:
    st.session_state.visited = set()


def visit(name):
    st.session_state.visited.add(name)


# ---------------- 공통 조각 ----------------
def aisle_header(number, name, emoji, question, owners):
    """모든 진열대가 같은 모양으로 시작: 번호 + 제목 + 핵심 질문 + 담당자"""
    st.caption(f"AISLE {number}  ·  {emoji}  {name.upper()}")
    st.title(f"{emoji} {name}")
    st.markdown(f"### {question}")
    st.markdown(" ".join(f":violet-badge[:material/person: {o}]" for o in owners))
    st.write("")


def footer():
    st.divider()
    st.caption("🧾 Thank you for shopping at **Cart To Chart** · Ewha Statistical Graphics with Big Data · Fall 2026")


# ---------------- 인트로 모션 ----------------
# 카트(🛒)가 진열대를 따라 오른쪽으로 이동하며 상품을 담고,
# 끝에 도착하면 차트(📊)가 되고, 막대그래프가 아래에서 자라난다.
# st.empty() 는 "같은 자리"를 계속 새 내용으로 바꿔 그리는 상자다.
def intro_motion():
    road = st.empty()
    items = ["👟", "📦", "⭐", "💬", "📈"]
    length = 20
    for step in range(length + 1):
        # 카트 뒤쪽 길에는 지나온 자리에 담은 상품이 놓인다
        passed = "".join(items[i % len(items)] if i % 4 == 0 else "·" for i in range(step))
        ahead = "·" * (length - step)
        road.markdown(f"## {passed}🛒{ahead}📊")
        time.sleep(0.07)
    road.markdown("## 🛒 ➜ 📊   **From cart to chart!**")

    # 막대그래프가 0에서 실제 값까지 자라는 장면 (실제 리뷰 수 데이터)
    totals = reviews.groupby("product_type")["review_count"].sum().sort_values()
    bars = st.empty()
    for frac in [0.1, 0.25, 0.45, 0.65, 0.85, 1.0]:
        bars.bar_chart(totals * frac, horizontal=True, height=220, color="#6741D9")
        time.sleep(0.12)
    time.sleep(0.4)
    road.empty()
    bars.empty()


# ============================================================
# 🏪 입구 (첫 화면)
# ============================================================
def page_entrance():
    visit("Entrance")

    # 처음 들어왔을 때 한 번만 인트로를 보여 준다
    if not st.session_state.get("intro_done"):
        intro_motion()
        st.session_state.intro_done = True
        st.toast("Welcome to the Cart To Chart market!", icon="🛒")

    st.caption("WELCOME TO THE CART TO CHART MARKET")
    st.title("🛒 Cart To Chart")
    st.markdown("### We follow what people **buy**, **search** and **say** online, and turn it into charts.")
    st.write("Five students, one shopping cart, four aisles of data. Everything below is visible at once: "
             "scroll down, or jump to any aisle from the store map on the left.")

    # 숫자 카드: 작은 추세선(sparkline)까지 같이 보여 준다
    c1, c2, c3, c4 = st.columns(4)
    with c1.container(border=True):
        st.metric("👟 Shoe photos", "2,000", help="64 x 64 grayscale images")
    with c2.container(border=True):
        st.metric("🔢 Numbers per photo", "4,096", help="Each pixel is one number")
    with c3.container(border=True):
        st.metric("💬 Reviews counted", f"{reviews['review_count'].sum():,}",
                  chart_data=weekly_total["review_count"].tail(52), chart_type="area",
                  help="Small chart: the last 52 weeks")
    with c4.container(border=True):
        st.metric("📦 Product types", reviews["product_type"].nunique())

    st.write("")
    st.subheader("🗺️ Store map: what you will find in each aisle")
    cols = st.columns(4)
    for col, (name, emoji, line) in zip(cols, AISLES[1:]):
        with col.container(border=True, height="stretch"):
            st.markdown(f"## {emoji}")
            st.markdown(f"**{name}**")
            st.caption(line)
            st.page_link(PAGES[name], label=f"Go to {name}", icon=":material/arrow_forward:")

    st.write("")
    st.subheader("📈 The whole market at a glance")
    peak = weekly_total.loc[weekly_total["review_count"].idxmax()]
    with st.container(border=True):
        fig = px.area(weekly_total, x="week", y="review_count",
                      labels={"week": "Week", "review_count": "Reviews per week"})
        fig.add_annotation(x=peak["week"], y=peak["review_count"],
                           text=f"Busiest week: {peak['week']:%Y-%m-%d}", showarrow=True, arrowhead=2)
        fig.update_traces(line_color="#6741D9")
        fig.update_layout(margin=dict(l=10, r=10, t=30, b=10), height=320)
        st.plotly_chart(fig, width="stretch")
        st.caption("All six product types added together. Hover over the line to see each week.")

    st.write("")
    st.subheader("🧭 How to shop this app")
    s1, s2, s3 = st.columns(3)
    s1.info("**1. Pick an aisle**  \nUse the store map on the left.", icon="🗺️")
    s2.info("**2. Read the one-line answer**  \nEvery aisle starts with its main finding.", icon="💡")
    s3.info("**3. Play with the controls**  \nCharts change right away.", icon="🎛️")

    footer()


# ============================================================
# 👟 PCA  (정세은: 심화 / 안서연: 설명)
# ============================================================
def page_pca():
    visit("PCA")
    aisle_header(1, "PCA", "👟", "Can a few numbers describe a shoe photo?", ["Jeong Seeun", "An Seoyeon"])

    st.success("**In one line:** (main finding will go here, e.g. how many components are enough)", icon="💡")

    # PCA가 하는 일을 3단계 그림처럼 보여 준다 (클릭 없이 바로 보이게)
    a, b, c = st.columns(3)
    with a.container(border=True):
        st.markdown("#### 🖼️ 1. Photo")
        st.write("A 64 x 64 shoe photo.")
    with b.container(border=True):
        st.markdown("#### 🔢 2. 4,096 numbers")
        st.write("Every pixel becomes one number in a long row.")
    with c.container(border=True):
        st.markdown("#### 📉 3. A few PC scores")
        st.write("PCA keeps only the directions where photos differ the most.")

    left, right = st.columns([1, 2])
    with left.container(border=True):
        st.subheader("🎛️ Controls")
        st.slider("Number of components (K)", 1, 100, 34)
        st.selectbox("Photo", ["(photos will be added)"])
    with right.container(border=True):
        st.subheader("🖼️ Result")
        st.info("PCA results will appear here (read from a precomputed file).", icon=":material/hourglass_top:")

    st.subheader("📚 Key terms")
    t1, t2, t3 = st.columns(3)
    t1.container(border=True).markdown("**Eigenshoe**  \n(to be written)")
    t2.container(border=True).markdown("**PC1 / PC2**  \n(to be written)")
    t3.container(border=True).markdown("**Score vs weight**  \n(to be written)")

    footer()


# ============================================================
# 📦 Data 1  (남지원: Project 1 데이터 전체 분석)
# 아래는 P2 주간 리뷰 요약으로 만든 동작하는 미리보기 (틀 확인용)
# ============================================================
def page_data1():
    visit("Data 1")
    aisle_header(2, "Data 1", "📦", "How did Amazon reviews change week by week?", ["Nam Jiwon"])

    # 필터는 위쪽 한 줄에 두어 그래프를 넓게 보이게 한다
    with st.container(border=True):
        f1, f2 = st.columns([3, 1])
        types = sorted(reviews["product_type"].unique())
        chosen = f1.multiselect("🛍️ Product types in your cart", types, default=types[:3])
        measure = f2.segmented_control(
            "Show", ["review_count", "avg_rating"], default="review_count",
            format_func=lambda m: "Reviews" if m == "review_count" else "Rating")

    # 위젯이 돌려준 값(chosen, measure)은 그냥 Python 변수라 바로 쓸 수 있다
    sub = reviews[reviews["product_type"].isin(chosen)]
    if sub.empty or measure is None:
        st.warning("Put at least one product type in your cart.", icon="🛒")
        footer()
        return

    peak = sub.loc[sub["review_count"].idxmax()]
    st.success(f"**In one line:** the busiest week was **{peak['week']:%Y-%m-%d}** "
               f"({peak['product_type']}, {peak['review_count']:,} reviews).", icon="💡")

    k1, k2, k3 = st.columns(3)
    by_week = sub.groupby("week")[["review_count", "avg_rating"]].mean()
    with k1.container(border=True):
        st.metric("💬 Total reviews", f"{sub['review_count'].sum():,}",
                  chart_data=by_week["review_count"].tail(52), chart_type="bar")
    with k2.container(border=True):
        st.metric("⭐ Average rating", f"{sub['avg_rating'].mean():.2f}",
                  chart_data=by_week["avg_rating"].tail(52), chart_type="line")
    with k3.container(border=True):
        st.metric("🔥 Busiest week", f"{peak['week']:%Y-%m-%d}", help=peak["product_type"])

    with st.container(border=True):
        fig = px.line(sub, x="week", y=measure, color="product_type",
                      labels={"week": "Week", "review_count": "Reviews per week",
                              "avg_rating": "Average rating", "product_type": "Product"})
        fig.update_layout(margin=dict(l=10, r=10, t=10, b=10), legend_title_text="", hovermode="x unified")
        st.plotly_chart(fig, width="stretch")

    st.subheader("🧠 What did we find?")
    st.container(border=True).write("(Findings and insights will be written here.)")
    footer()


# ============================================================
# 🔎 Data 2  (김다빈: 새 데이터셋 EDA)
# ============================================================
def page_data2():
    visit("Data 2")
    aisle_header(3, "Data 2", "🔎", "What can a new dataset teach us that we did not know?", ["Kim Dabin"])
    st.success("**In one line:** (the most surprising thing we learned)", icon="💡")

    a, b = st.columns(2)
    with a.container(border=True):
        st.subheader("🏷️ About the data")
        st.write("(Source, size, variables)")
    with b.container(border=True):
        st.subheader("📊 First look")
        st.info("Charts will appear here.", icon=":material/hourglass_top:")
    with st.container(border=True):
        st.subheader("🧠 What did we learn")
        st.write("(Insights)")
    footer()


# ============================================================
# 🤖 AI  (김지우)  — 기여는 "영수증" 모양으로
# ============================================================
def page_ai():
    visit("AI")
    aisle_header(4, "AI", "🤖", "How did we use AI, and what did we do ourselves?", MEMBERS[:1])

    with st.container(border=True):
        st.subheader("✍️ Ethics statement")
        st.write("(Statement)")
        st.caption("Signed: " + " · ".join(MEMBERS))

    st.subheader("⚖️ AI vs. us, tab by tab")
    st.dataframe(
        pd.DataFrame({
            "Aisle": [f"{e} {n}" for n, e, _ in AISLES[1:]],
            "What AI did": ["", "", "", ""],
            "What we did": ["", "", "", ""],
        }),
        hide_index=True, width="stretch",
    )

    st.subheader("💭 Reflections")
    cols = st.columns(len(MEMBERS))
    for col, name in zip(cols, MEMBERS):
        with col.container(border=True, height="stretch"):
            st.markdown(f"**{name}**")
            st.write("(1-2 paragraphs)")

    st.subheader("🧾 Our receipt: who did what")
    with st.container(border=True):
        st.caption("CART TO CHART MARKET · RECEIPT")
        for name in MEMBERS:
            st.markdown(f"🛒 **{name}** ·········· (what this member did)")
        st.caption("Thank you for shopping with us!")
    footer()


# ---------------- 매장 안내도 (왼쪽 바 = 목차) ----------------
# st.navigation 은 왼쪽 바에 페이지 목록(목차)을 만들어 준다.
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", icon="🏪", default=True),
    "PCA": st.Page(page_pca, title="Aisle 1 · PCA", icon="👟", url_path="pca"),
    "Data 1": st.Page(page_data1, title="Aisle 2 · Data 1", icon="📦", url_path="data1"),
    "Data 2": st.Page(page_data2, title="Aisle 3 · Data 2", icon="🔎", url_path="data2"),
    "AI": st.Page(page_ai, title="Aisle 4 · AI", icon="🤖", url_path="ai"),
}

nav = st.navigation({
    "🏪 Start": [PAGES["Entrance"]],
    "🛍️ Aisles": [PAGES["PCA"], PAGES["Data 1"], PAGES["Data 2"]],
    "🧾 Checkout": [PAGES["AI"]],
})

with st.sidebar:
    st.markdown("## 🛒 Cart To Chart")
    st.caption("Store map · click an aisle to visit")

# 현재 페이지를 그린다 (여기서 visit() 이 불리므로 쇼핑 리스트는 그 다음에 그림)
nav.run()

with st.sidebar:
    st.divider()
    st.markdown("**📝 Shopping list**")
    for name, emoji, _ in AISLES:
        done = name in st.session_state.visited
        st.markdown(f"{'✅' if done else '⬜'} {emoji} {name}")
    seen = len(st.session_state.visited)
    st.progress(seen / len(AISLES), text=f"🛒 {seen} of {len(AISLES)} aisles in your cart")
    if seen == len(AISLES):
        st.caption("🎉 You visited every aisle!")
    if st.button("▶ Replay intro", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])
