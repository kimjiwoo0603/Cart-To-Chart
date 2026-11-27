# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색과 모양은 .streamlit/config.toml 테마,
#       움직임은 st.empty() 자리에 글자 그림을 바꿔 끼우는 방식(time.sleep)으로만 만든다.
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
#
# 콘셉트: "CART TO CHART MART"
#   - 인트로: 셔터가 올라가며 마트가 문을 연다 -> 오늘의 영수증이 한 줄씩 출력된다
#   - 영수증 = 이 앱의 목차 (진열대마다 무엇을 파는지 = 무엇을 분석했는지)
#   - 왼쪽 바 = 아마존 남색 간판 + 매장 안내도, 아래에 내 쇼핑 리스트(영수증 모양)
#   - 각 페이지 = 진열대(Aisle), 맨 위 가격표에 한 줄 결론
#   - AI 페이지 = 계산대(Checkout), 팀원별 영수증
# ============================================================

import time
from datetime import datetime, timedelta, timezone

import pandas as pd
import plotly.express as px
import streamlit as st

st.set_page_config(page_title="Cart To Chart Mart", page_icon="🛒", layout="wide")

MEMBERS = ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]
W = 38  # 영수증 한 줄의 글자 수
KST = timezone(timedelta(hours=9))  # 영수증 시각은 한국 시간


# ---------------- 데이터 읽기 ----------------
# 위젯을 누를 때마다 스크립트 전체가 다시 돌기 때문에
# @st.cache_data 로 파일은 처음 한 번만 읽고 결과를 재사용한다.
@st.cache_data
def load_reviews():
    return pd.read_csv("data/weekly_reviews.csv", parse_dates=["week"])


reviews = load_reviews()
weekly_total = reviews.groupby("week", as_index=False)["review_count"].sum()
TOTAL_REVIEWS = int(reviews["review_count"].sum())


# ---------------- 영수증 만들기 도우미 ----------------
def line(left, right="", width=W):
    """왼쪽 글자와 오른쪽 글자 사이를 점으로 채워 width 글자 한 줄을 만든다."""
    dots = "." * max(1, width - len(left) - len(right))
    return f"{left}{dots}{right}" if right else left


def center(text):
    return text.center(W)


DASH = "-" * W
BARCODE = "| ||| | || |||| | ||| || | |||| || |"


def today_receipt():
    """첫 화면 영수증 = 앱 목차. 진열대마다 '상품'(분석 내용)과 '가격'(핵심 숫자)."""
    now = datetime.now(KST)
    return [
        center("CART TO CHART MART"),
        center("Ewha Univ. Big Data Visualization"),
        center(f"{now:%Y-%m-%d %H:%M}  RECEIPT #P3"),
        DASH,
        "AISLE 1  SHOES (PCA)",
        line("  shoe photos", "2,000"),
        line("  pixels per photo", "4,096"),
        "AISLE 2  REVIEWS (DATA 1)",
        line("  weekly reviews", f"{TOTAL_REVIEWS:,}"),
        line("  product types", str(reviews["product_type"].nunique())),
        "AISLE 3  NEW FINDS (DATA 2)",
        line("  fresh dataset", "EDA"),
        "AISLE 4  CHECKOUT (AI)",
        line("  honest AI receipt", "5 members"),
        DASH,
        line("ITEMS", "4 aisles"),
        line("TOTAL", "INSIGHTS"),
        DASH,
        center("THANK YOU FOR SHOPPING!"),
        center(BARCODE),
    ]


def print_receipt(box, lines, animate):
    """영수증을 한 줄씩 '출력'한다. animate=False 면 한 번에 보여 준다."""
    if not animate:
        box.code("\n".join(lines), language=None)
        return
    for i in range(1, len(lines) + 1):
        box.code("\n".join(lines[:i]), language=None)
        time.sleep(0.09)


# ---------------- 인트로: 마트 문 열기 ----------------
# 같은 자리(st.empty)에 그림을 바꿔 끼워서 셔터가 올라가는 것처럼 보이게 한다.
STORE_SIGN = [
    " ______________________________________ ",
    "|                                      |",
    "|        CART  TO  CHART  MART         |",
    "|______________________________________|",
]
STORE_INSIDE = [
    "| [AISLE 1]    [AISLE 2]    [AISLE 3]  |",
    "|   shoes       reviews     new data   |",
    "|                                      |",
    "|  [_] [_]     [_] [_]     [_] [_]     |",
    "|                                      |",
    "|           ~ CHECKOUT : AI ~          |",
    "|______________________________________|",
]
SHUTTER = "|======================================|"


def intro_motion():
    caption = st.empty()   # 위쪽 설명 문장
    stage = st.empty()     # 그림이 바뀌는 자리

    # 1) 셔터가 한 줄씩 올라간다
    caption.markdown("#### 🔑 Good morning! The store is opening...")
    n = len(STORE_INSIDE)
    for shut in range(n, -1, -1):
        rows = STORE_INSIDE[: n - shut] + [SHUTTER] * shut
        stage.code("\n".join(STORE_SIGN + rows), language=None)
        time.sleep(0.16)

    # 2) OPEN 표시 + 카트가 들어온다
    caption.markdown("#### 🟢 **OPEN.** Grab a cart: every aisle is one part of our project.")
    for x in range(0, 30, 3):
        walk = " " * x + "_\\__/  ->"
        stage.code("\n".join(STORE_SIGN + STORE_INSIDE + ["", " " * 15 + "[ OPEN ]", walk]), language=None)
        time.sleep(0.07)
    time.sleep(0.4)

    # 3) 오늘의 영수증 출력 (= 이 앱에서 볼 수 있는 것 전부)
    caption.markdown("#### 🧾 Printing today's receipt: everything this app has on its shelves")
    print_receipt(stage, today_receipt(), animate=True)
    time.sleep(0.8)
    stage.empty()
    caption.empty()


# ---------------- 쇼핑 리스트 (둘러본 진열대 기록) ----------------
# st.session_state 는 새로고침 전까지 값을 기억하는 사전(dict)이다.
if "visited" not in st.session_state:
    st.session_state.visited = set()


def visit(name):
    st.session_state.visited.add(name)


# ---------------- 공통 조각 ----------------
def price_tag(aisle, name, emoji, question, owners, answer=None):
    """모든 진열대 맨 위: 진열대 번호 + 제목 + 질문 + 담당자 + 노란 가격표(한 줄 결론)
    answer 를 아직 모르면(위젯 값을 받아야 하는 경우) 가격표 자리를 돌려주고 나중에 채운다."""
    st.caption(f"AISLE {aisle}  /  {name.upper()}")
    st.title(f"{emoji} {name}")
    st.markdown(f"##### {question}")
    st.markdown(" ".join(f":orange-badge[:material/badge: {o}]" for o in owners))
    tag = st.empty()
    if answer:
        show_tag(tag, answer)
    return tag


def show_tag(tag, answer):
    tag.warning(f"**🏷️ Today's answer:** {answer}", icon="💡")


def footer():
    st.divider()
    seen = len(st.session_state.visited)
    st.caption(f"🧾 CART TO CHART MART · aisles visited {seen} of 5 · "
               "Ewha Statistical Graphics with Big Data · Fall 2026 · Thank you for shopping!")


# ============================================================
# 🏪 입구 (첫 화면)
# ============================================================
def page_entrance():
    visit("Entrance")
    first_time = not st.session_state.get("intro_done")
    if first_time:
        intro_motion()
        st.session_state.intro_done = True
        st.toast("Welcome! Your cart is ready.", icon="🛒")

    st.caption("ENTRANCE  /  WELCOME")
    st.title("🛒 Cart To Chart Mart")
    st.markdown("##### We shop through what people **buy**, **search** and **say** online, "
                "and check out with charts.")

    left, right = st.columns([2, 3], gap="large")

    # 왼쪽: 오늘의 영수증 = 앱 전체 목차
    with left:
        st.markdown("**🧾 Today's receipt** · what this app sells")
        print_receipt(st.empty(), today_receipt(), animate=False)

    # 오른쪽: 매장 안내(진열대 바로가기) + 오늘의 특가(핵심 숫자)
    with right:
        st.markdown("**🗺️ Store directory** · click an aisle to walk in")
        a1, a2 = st.columns(2)
        a3, a4 = st.columns(2)
        shelves = [
            (a1, "👟", "Aisle 1 · Shoes", "PCA turns 4,096 pixels into a few numbers.", "PCA"),
            (a2, "📦", "Aisle 2 · Reviews", "Amazon reviews, week by week.", "Data 1"),
            (a3, "🔎", "Aisle 3 · New finds", "A fresh dataset, explored.", "Data 2"),
            (a4, "🧾", "Checkout · AI", "How we used AI, honestly.", "AI"),
        ]
        for col, emoji, title, text, key in shelves:
            with col.container(border=True):
                st.markdown(f"### {emoji}")
                st.markdown(f"**{title}**")
                st.caption(text)
                st.page_link(PAGES[key], label="Walk in", icon=":material/shopping_cart:")

        st.markdown("**🔥 Today's specials** · numbers worth knowing")
        s1, s2 = st.columns(2)
        with s1.container(border=True):
            st.metric("💬 Reviews on our shelves", f"{TOTAL_REVIEWS:,}",
                      chart_data=weekly_total["review_count"].tail(52), chart_type="area",
                      help="Small chart: the last 52 weeks")
        peak = weekly_total.loc[weekly_total["review_count"].idxmax()]
        with s2.container(border=True):
            st.metric("📅 Busiest shopping week", f"{peak['week']:%Y-%m-%d}",
                      help=f"{int(peak['review_count']):,} reviews that week")

    st.write("")
    st.subheader("📈 Store traffic: reviews per week, all aisles")
    with st.container(border=True):
        fig = px.area(weekly_total, x="week", y="review_count",
                      labels={"week": "Week", "review_count": "Reviews per week"})
        fig.add_annotation(x=peak["week"], y=peak["review_count"], text="Busiest week",
                           showarrow=True, arrowhead=2, arrowcolor="#FF9900",
                           font=dict(color="#FF9900"))
        fig.update_traces(line_color="#232F3E", fillcolor="rgba(35,47,62,0.15)")
        fig.update_layout(margin=dict(l=10, r=10, t=30, b=10), height=300)
        st.plotly_chart(fig, width="stretch")

    st.subheader("🧭 How to shop here")
    h1, h2, h3 = st.columns(3)
    h1.info("**1. Pick an aisle** on the store sign at the left.", icon="🗺️")
    h2.info("**2. Read the yellow price tag**: every aisle starts with its answer.", icon="🏷️")
    h3.info("**3. Fill your cart** with the controls. Charts update instantly.", icon="🛒")
    footer()


# ============================================================
# 👟 Aisle 1 · PCA  (정세은: 심화 / 안서연: 설명)
# ============================================================
def page_pca():
    visit("PCA")
    price_tag(1, "Shoes · PCA", "👟", "Can a few numbers describe a shoe photo?",
              ["Jeong Seeun", "An Seoyeon"], "(main finding, e.g. how many components are enough)")

    st.markdown("**How a photo goes through the till**")
    a, b, c = st.columns(3)
    with a.container(border=True):
        st.markdown("### 🖼️")
        st.markdown("**1. Scan the photo**  \nA 64 x 64 shoe photo.")
    with b.container(border=True):
        st.markdown("### 🔢")
        st.markdown("**2. 4,096 numbers**  \nEvery pixel becomes one number.")
    with c.container(border=True):
        st.markdown("### 📉")
        st.markdown("**3. A few PC scores**  \nPCA keeps the directions where shoes differ most.")

    left, right = st.columns([1, 2])
    with left.container(border=True):
        st.subheader("🎛️ Controls")
        st.slider("Number of components (K)", 1, 100, 34)
        st.selectbox("Photo", ["(photos will be added)"])
    with right.container(border=True):
        st.subheader("🖼️ Result")
        st.info("PCA results will appear here (read from a precomputed file).", icon="⏳")

    st.markdown("**🏷️ Labels on this shelf (key terms)**")
    t1, t2, t3 = st.columns(3)
    t1.container(border=True).markdown("**Eigenshoe**  \n(to be written)")
    t2.container(border=True).markdown("**PC1 / PC2**  \n(to be written)")
    t3.container(border=True).markdown("**Score vs weight**  \n(to be written)")
    footer()


# ============================================================
# 📦 Aisle 2 · Data 1  (남지원)
# P2 주간 리뷰 요약으로 만든 동작하는 미리보기 (틀 확인용)
# ============================================================
def page_data1():
    visit("Data 1")
    types = sorted(reviews["product_type"].unique())
    tag = price_tag(2, "Reviews · Data 1", "📦", "How did Amazon reviews change week by week?",
                    ["Nam Jiwon"])

    with st.container(border=True):
        f1, f2 = st.columns([3, 1])
        chosen = f1.multiselect("🛒 Put product types in your cart", types, default=types[:3])
        measure = f2.segmented_control(
            "Show", ["review_count", "avg_rating"], default="review_count",
            format_func=lambda m: "Reviews" if m == "review_count" else "Rating")

    # 위젯이 돌려준 값(chosen, measure)은 그냥 Python 변수라 바로 쓸 수 있다
    sub = reviews[reviews["product_type"].isin(chosen)]
    if sub.empty or measure is None:
        show_tag(tag, "your cart is empty.")
        st.info("Put at least one product type in your cart above.", icon="🛒")
        footer()
        return

    peak = sub.loc[sub["review_count"].idxmax()]
    show_tag(tag, f"the busiest week was **{peak['week']:%Y-%m-%d}** "
                  f"({peak['product_type']}, {peak['review_count']:,} reviews).")

    k1, k2, k3 = st.columns(3)
    by_week = sub.groupby("week")[["review_count", "avg_rating"]].mean()
    with k1.container(border=True):
        st.metric("💬 Reviews in your cart", f"{sub['review_count'].sum():,}",
                  chart_data=by_week["review_count"].tail(52), chart_type="bar")
    with k2.container(border=True):
        st.metric("⭐ Average rating", f"{sub['avg_rating'].mean():.2f}",
                  chart_data=by_week["avg_rating"].tail(52), chart_type="line")
    with k3.container(border=True):
        st.metric("🔥 Busiest week", f"{peak['week']:%Y-%m-%d}", help=peak["product_type"])

    left, right = st.columns([5, 2])
    with left.container(border=True):
        fig = px.line(sub, x="week", y=measure, color="product_type",
                      labels={"week": "Week", "review_count": "Reviews per week",
                              "avg_rating": "Average rating", "product_type": "Product"})
        fig.update_layout(margin=dict(l=10, r=10, t=10, b=10), legend_title_text="",
                          hovermode="x unified", legend=dict(orientation="h", y=-0.2))
        st.plotly_chart(fig, width="stretch")
    # 오른쪽: 장바구니 영수증 (고른 상품별 리뷰 수)
    with right:
        totals = sub.groupby("product_type")["review_count"].sum().sort_values(ascending=False)
        lines = ["YOUR CART".center(24), "-" * 24]
        lines += [line(t[:14].lower(), f"{v:,}", 24) for t, v in totals.items()]
        lines += ["-" * 24, line("TOTAL", f"{totals.sum():,}", 24)]
        st.code("\n".join(lines), language=None)

    st.subheader("🧠 What did we find?")
    st.container(border=True).write("(Findings and insights will be written here.)")
    footer()


# ============================================================
# 🔎 Aisle 3 · Data 2  (김다빈)
# ============================================================
def page_data2():
    visit("Data 2")
    price_tag(3, "New finds · Data 2", "🔎", "What can a new dataset teach us that we did not know?",
              ["Kim Dabin"], "(the most surprising thing we learned)")
    a, b = st.columns(2)
    with a.container(border=True):
        st.subheader("🏷️ Product label (about the data)")
        st.write("(Source, size, variables)")
    with b.container(border=True):
        st.subheader("📊 First look")
        st.info("Charts will appear here.", icon="⏳")
    with st.container(border=True):
        st.subheader("🧠 What did we learn")
        st.write("(Insights)")
    footer()


# ============================================================
# 🧾 Checkout · AI  (김지우)
# ============================================================
def page_ai():
    visit("AI")
    price_tag(4, "Checkout · AI", "🧾", "How did we use AI, and what did we do ourselves?",
              ["Kim Jiwoo"], "(our honest summary)")

    left, right = st.columns([3, 2], gap="large")
    with left:
        with st.container(border=True):
            st.subheader("✍️ Ethics statement")
            st.write("(Statement)")
            st.caption("Signed: " + " · ".join(MEMBERS))
        st.subheader("⚖️ AI vs. us, aisle by aisle")
        st.dataframe(
            pd.DataFrame({
                "Aisle": ["👟 PCA", "📦 Data 1", "🔎 Data 2", "🧾 AI"],
                "What AI did": ["", "", "", ""],
                "What we did": ["", "", "", ""],
            }),
            hide_index=True, width="stretch",
        )
    # 오른쪽: 팀 전체 영수증 (기여는 문장으로만, 비율 숫자 없음)
    with right:
        st.markdown("**🧾 Team receipt: who did what**")
        lines = [center("CART TO CHART MART"), center("TEAM RECEIPT"), DASH]
        for name in MEMBERS:
            lines += [name.upper(), "  (what this member did)", ""]
        lines += [DASH, center("THANK YOU FOR SHOPPING!"), center(BARCODE)]
        st.code("\n".join(lines), language=None)

    st.subheader("💭 Reflections")
    cols = st.columns(len(MEMBERS))
    for col, name in zip(cols, MEMBERS):
        with col.container(border=True, height="stretch"):
            st.markdown(f"**{name}**")
            st.write("(1-2 paragraphs)")
    footer()


# ---------------- 매장 안내도 (왼쪽 남색 간판 = 목차) ----------------
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", icon="🏪", default=True),
    "PCA": st.Page(page_pca, title="Aisle 1 · Shoes (PCA)", icon="👟", url_path="pca"),
    "Data 1": st.Page(page_data1, title="Aisle 2 · Reviews (Data 1)", icon="📦", url_path="data1"),
    "Data 2": st.Page(page_data2, title="Aisle 3 · New finds (Data 2)", icon="🔎", url_path="data2"),
    "AI": st.Page(page_ai, title="Checkout · AI", icon="🧾", url_path="ai"),
}

nav = st.navigation({
    "🛒 CART TO CHART MART": [PAGES["Entrance"]],
    "🛍️ AISLES": [PAGES["PCA"], PAGES["Data 1"], PAGES["Data 2"]],
    "💳 CHECKOUT": [PAGES["AI"]],
})

# 현재 페이지를 그린다 (여기서 visit() 이 불리므로 쇼핑 리스트는 그 다음에 그림)
nav.run()

with st.sidebar:
    names = [("Entrance", "ENTRANCE"), ("PCA", "AISLE 1 SHOES"), ("Data 1", "AISLE 2 REVIEWS"),
             ("Data 2", "AISLE 3 NEW FINDS"), ("AI", "CHECKOUT AI")]
    seen = len(st.session_state.visited)
    lines = ["  MY SHOPPING LIST", "-" * 22]
    lines += [f"[{'x' if k in st.session_state.visited else ' '}] {label}" for k, label in names]
    lines += ["-" * 22, f"IN CART       {seen} / 5"]
    st.code("\n".join(lines), language=None)
    st.progress(seen / 5)
    if seen == 5:
        st.caption("🎉 You visited every aisle. See you again!")
    if st.button("🔑 Open the store again (replay intro)", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])
