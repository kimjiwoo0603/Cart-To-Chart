# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색은 .streamlit/config.toml, 그림(인덱스 파일, 바코드)은 design.py 의 plotly,
#       움직임은 st.empty() 자리를 바꿔 그리는 방식(time.sleep)으로만 만든다.
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
#
# 콘셉트: "CART TO CHART MART" 의 팀 파일철
#   - 인트로: 셔터가 올라가며 마트가 열리고 -> 오늘의 영수증(= 앱 목차)이 출력된다
#   - 맨 위 인덱스 파일 탭 = 페이지 메뉴 (왼쪽 바 없음). 지금 페이지 탭만 주황으로 올라온다
#   - 입구의 바코드를 누르면 빨간 스캔선이 그어지고 그 진열대로 들어간다
#   - 각 페이지 맨 위 가격표 = 한 줄 결론
# ============================================================

import time
from datetime import datetime, timedelta, timezone

import pandas as pd
import plotly.express as px
import streamlit as st

from design import FIXED, NAVY, ORANGE, barcode, center, index_folder, line

st.set_page_config(page_title="Cart To Chart Mart", page_icon=":material/shopping_cart:",
                   layout="wide", initial_sidebar_state="collapsed")

MEMBERS = ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]
KST = timezone(timedelta(hours=9))  # 영수증 시각은 한국 시간
DASH = "-" * 38

# 탭 순서 = 페이지 순서. (키, 탭 글자, 바코드 번호)
TABS = [("Entrance", "ENTRANCE", "880000"),
        ("PCA", "01  PCA", "880101"),
        ("Data 1", "02  DATA 1", "880202"),
        ("Data 2", "03  DATA 2", "880303"),
        ("AI", "04  AI", "880404")]


# ---------------- 데이터 읽기 ----------------
# 위젯을 누를 때마다 스크립트 전체가 다시 돌기 때문에
# @st.cache_data 로 파일은 처음 한 번만 읽고 결과를 재사용한다.
@st.cache_data
def load_reviews():
    return pd.read_csv("data/weekly_reviews.csv", parse_dates=["week"])


reviews = load_reviews()
weekly_total = reviews.groupby("week", as_index=False)["review_count"].sum()
TOTAL_REVIEWS = int(reviews["review_count"].sum())

if "visited" not in st.session_state:   # 둘러본 페이지 기록 (새로고침 전까지 유지)
    st.session_state.visited = set()


# ---------------- 영수증 ----------------
def today_receipt():
    """오늘의 영수증 = 앱 목차. 칸마다 '상품'(분석 내용)과 '가격'(핵심 숫자)."""
    now = datetime.now(KST)
    return [
        center("CART TO CHART MART"),
        center("Ewha Univ. Big Data Visualization"),
        center(f"{now:%Y-%m-%d %H:%M}  RECEIPT #P3"),
        DASH,
        "01  SHOES (PCA)",
        line("    shoe photos", "2,000"),
        line("    pixels per photo", "4,096"),
        "02  REVIEWS (DATA 1)",
        line("    weekly reviews", f"{TOTAL_REVIEWS:,}"),
        line("    product types", str(reviews["product_type"].nunique())),
        "03  NEW FINDS (DATA 2)",
        line("    fresh dataset", "EDA"),
        "04  CHECKOUT (AI)",
        line("    honest AI receipt", "5 members"),
        DASH,
        line("ITEMS", "4 sections"),
        line("TOTAL", "INSIGHTS"),
        DASH,
        center("THANK YOU FOR SHOPPING!"),
    ]


# ---------------- 인트로: 마트 문 열기 ----------------
# 같은 자리(st.empty)에 글자 그림을 바꿔 끼워서 셔터가 올라가는 것처럼 보이게 한다.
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

    caption.markdown("#### Good morning. The store is opening...")
    n = len(STORE_INSIDE)
    for shut in range(n, -1, -1):                   # 셔터가 한 줄씩 올라간다
        stage.code("\n".join(STORE_SIGN + STORE_INSIDE[: n - shut] + [SHUTTER] * shut), language=None)
        time.sleep(0.16)

    caption.markdown("#### **OPEN.** Every aisle is one part of our project.")
    for x in range(0, 30, 3):                        # 카트가 들어온다
        cart = " " * x + "_\\__/  ->"
        stage.code("\n".join(STORE_SIGN + STORE_INSIDE + ["", " " * 15 + "[ OPEN ]", cart]), language=None)
        time.sleep(0.07)
    time.sleep(0.4)

    caption.markdown("#### Printing today's receipt: everything this app has on its shelves")
    lines = today_receipt()
    for i in range(1, len(lines) + 1):               # 영수증이 한 줄씩 출력된다
        stage.code("\n".join(lines[:i]), language=None)
        time.sleep(0.09)
    time.sleep(0.8)
    stage.empty()
    caption.empty()


# ---------------- 공통 조각 ----------------
def index_nav(current):
    """맨 위 인덱스 파일. 탭(막대)을 누르면 그 페이지로 이동한다."""
    keys = [k for k, _, _ in TABS]
    st.session_state.visited.add(current)
    event = st.plotly_chart(
        index_folder([t for _, t, _ in TABS], keys.index(current)),
        key=f"index_{current}", on_select="rerun", selection_mode="points", config=FIXED)
    points = event.selection.points
    if points and keys[points[0]["point_index"]] != current:
        st.switch_page(PAGES[keys[points[0]["point_index"]]])


def page_header(no, section, title, question, owners):
    """페이지 머리말: 인덱스 번호 + 제목 + 질문 + 담당자. 가격표(한 줄 결론) 자리를 돌려준다."""
    st.caption(f"INDEX {no}  /  {section}")
    st.title(title)
    st.markdown(f"##### {question}")
    st.caption("SHELF STAFF  ·  " + "  ·  ".join(o.upper() for o in owners))
    return st.empty()


def price_tag(slot, answer):
    slot.warning(f"**TODAY'S ANSWER** — {answer}", icon=":material/sell:")


def footer():
    st.divider()
    left, right = st.columns([4, 1])
    left.caption(f"CART TO CHART MART  ·  pages visited {len(st.session_state.visited)} of {len(TABS)}  ·  "
                 "Ewha Statistical Graphics with Big Data  ·  Fall 2026")
    if right.button("Replay opening", icon=":material/replay:", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])


def scan_card(key, title, text, code):
    """바코드 카드. 바코드 그림이 들어간 자리(slot)와 클릭 결과(event)를 돌려준다."""
    with st.container(border=True):
        st.caption(f"AISLE {code[-2:]}")
        st.markdown(f"**{title}**")
        st.caption(text)
        slot = st.empty()
        event = slot.plotly_chart(barcode(code), key=f"scan_{key}", on_select="rerun",
                                  selection_mode="points", config=FIXED)
        st.caption(f"{code[:3]} {code[3:]} 0001  ·  tap the barcode")
    return slot, event


def scan_and_enter(key, code, slot):
    """빨간 스캔선이 가운데서 양쪽으로 그어지고 -> SCANNED -> 그 페이지로 이동."""
    for s in (0.15, 0.4, 0.7, 1.0):
        slot.plotly_chart(barcode(code, scan=s), key=f"scan_{key}_{s}", config=FIXED)
        time.sleep(0.07)
    slot.plotly_chart(barcode(code, scan=1.0, done=True), key=f"scan_{key}_done", config=FIXED)
    time.sleep(0.6)
    st.switch_page(PAGES[key])


# ============================================================
# 입구 (첫 화면)
# ============================================================
def page_entrance():
    if not st.session_state.get("intro_done"):
        intro_motion()
        st.session_state.intro_done = True
        st.toast("Welcome. Your cart is ready.", icon=":material/shopping_cart:")

    index_nav("Entrance")
    st.caption("INDEX 00  /  ENTRANCE")
    st.title("Cart To Chart Mart")
    st.markdown("##### We shop through what people **buy**, **search** and **say** online, "
                "and check out with charts.")

    st.subheader("Scan an item to walk into its aisle")
    cols = st.columns(4)
    cards = [("PCA", "Shoes · PCA", "4,096 pixels become a few numbers."),
             ("Data 1", "Reviews · Data 1", "Amazon reviews, week by week."),
             ("Data 2", "New finds · Data 2", "A fresh dataset, explored."),
             ("AI", "Checkout · AI", "How we used AI, honestly.")]
    codes = dict((k, c) for k, _, c in TABS)
    scanned = None
    for col, (key, title, text) in zip(cols, cards):
        with col:
            slot, event = scan_card(key, title, text, codes[key])
        if event.selection.points:
            scanned = (key, codes[key], slot)

    st.write("")
    left, right = st.columns([2, 3], gap="large")
    with left:
        st.subheader("Today's receipt")
        st.code("\n".join(today_receipt()), language=None)
    with right:
        st.subheader("Today's specials")
        s1, s2 = st.columns(2)
        with s1.container(border=True):
            st.metric("Reviews on our shelves", f"{TOTAL_REVIEWS:,}",
                      chart_data=weekly_total["review_count"].tail(52), chart_type="area",
                      help="Small chart: the last 52 weeks")
        peak = weekly_total.loc[weekly_total["review_count"].idxmax()]
        with s2.container(border=True):
            st.metric("Busiest shopping week", f"{peak['week']:%Y-%m-%d}",
                      help=f"{int(peak['review_count']):,} reviews that week")
        with st.container(border=True):
            st.markdown("**Store traffic** · reviews per week, all aisles")
            fig = px.area(weekly_total, x="week", y="review_count",
                          labels={"week": "Week", "review_count": "Reviews per week"})
            fig.add_annotation(x=peak["week"], y=peak["review_count"], text="Busiest week",
                               showarrow=True, arrowhead=2, arrowcolor=ORANGE, font=dict(color=ORANGE))
            fig.update_traces(line_color=NAVY, fillcolor="rgba(35,47,62,0.15)")
            fig.update_layout(margin=dict(l=10, r=10, t=20, b=10), height=260)
            st.plotly_chart(fig, width="stretch")

    st.subheader("How to shop here")
    h1, h2, h3 = st.columns(3)
    h1.info("**Pull a tab** on the file at the top to open any section.", icon=":material/folder_open:")
    h2.info("**Read the price tag**: every section starts with its answer.", icon=":material/sell:")
    h3.info("**Fill your cart** with the controls. Charts update instantly.", icon=":material/shopping_cart:")
    footer()

    # 바코드를 눌렀으면, 화면을 다 그린 다음에 스캔 효과를 보여 주고 이동한다
    if scanned:
        scan_and_enter(*scanned)


# ============================================================
# 01 PCA  (정세은: 심화 / 안서연: 설명)
# ============================================================
def page_pca():
    index_nav("PCA")
    tag = page_header("01", "SHOES · PCA", "Shoes", "Can a few numbers describe a shoe photo?",
                      ["Jeong Seeun", "An Seoyeon"])
    price_tag(tag, "(main finding, e.g. how many components are enough)")

    st.markdown("**How a photo goes through the till**")
    a, b, c = st.columns(3)
    with a.container(border=True):
        st.markdown("**STEP 1 · Scan the photo**  \nA 64 x 64 grayscale shoe photo.")
    with b.container(border=True):
        st.markdown("**STEP 2 · 4,096 numbers**  \nEvery pixel becomes one number in a row.")
    with c.container(border=True):
        st.markdown("**STEP 3 · A few PC scores**  \nPCA keeps the directions where shoes differ most.")

    left, right = st.columns([1, 2])
    with left.container(border=True):
        st.markdown("**Controls**")
        st.slider("Number of components (K)", 1, 100, 34)
        st.selectbox("Photo", ["(photos will be added)"])
    with right.container(border=True):
        st.markdown("**Result**")
        st.info("PCA results will appear here (read from a precomputed file).", icon=":material/hourglass_top:")

    st.markdown("**Shelf labels · key terms**")
    t1, t2, t3 = st.columns(3)
    t1.container(border=True).markdown("**Eigenshoe**  \n(to be written)")
    t2.container(border=True).markdown("**PC1 / PC2**  \n(to be written)")
    t3.container(border=True).markdown("**Score vs weight**  \n(to be written)")
    footer()


# ============================================================
# 02 Data 1  (남지원) — P2 주간 리뷰 요약으로 만든 동작하는 미리보기
# ============================================================
def page_data1():
    index_nav("Data 1")
    tag = page_header("02", "REVIEWS · DATA 1", "Reviews", "How did Amazon reviews change week by week?",
                      ["Nam Jiwon"])

    types = sorted(reviews["product_type"].unique())
    with st.container(border=True):
        f1, f2 = st.columns([3, 1])
        chosen = f1.multiselect("Put product types in your cart", types, default=types[:3])
        measure = f2.segmented_control(
            "Show", ["review_count", "avg_rating"], default="review_count",
            format_func=lambda m: "Reviews" if m == "review_count" else "Rating")

    # 위젯이 돌려준 값(chosen, measure)은 그냥 Python 변수라 바로 쓸 수 있다
    sub = reviews[reviews["product_type"].isin(chosen)]
    if sub.empty or measure is None:
        price_tag(tag, "your cart is empty. Add at least one product type.")
        footer()
        return

    peak = sub.loc[sub["review_count"].idxmax()]
    price_tag(tag, f"the busiest week was **{peak['week']:%Y-%m-%d}** "
                   f"({peak['product_type']}, {peak['review_count']:,} reviews).")

    k1, k2, k3 = st.columns(3)
    by_week = sub.groupby("week")[["review_count", "avg_rating"]].mean()
    with k1.container(border=True):
        st.metric("Reviews in your cart", f"{sub['review_count'].sum():,}",
                  chart_data=by_week["review_count"].tail(52), chart_type="bar")
    with k2.container(border=True):
        st.metric("Average rating", f"{sub['avg_rating'].mean():.2f}",
                  chart_data=by_week["avg_rating"].tail(52), chart_type="line")
    with k3.container(border=True):
        st.metric("Busiest week", f"{peak['week']:%Y-%m-%d}", help=peak["product_type"])

    left, right = st.columns([5, 2])
    with left.container(border=True):
        fig = px.line(sub, x="week", y=measure, color="product_type",
                      labels={"week": "Week", "review_count": "Reviews per week",
                              "avg_rating": "Average rating", "product_type": "Product"})
        fig.update_layout(margin=dict(l=10, r=10, t=10, b=10), legend_title_text="",
                          hovermode="x unified", legend=dict(orientation="h", y=-0.2))
        st.plotly_chart(fig, width="stretch")
    with right:   # 장바구니 영수증 (고른 상품별 리뷰 수)
        totals = sub.groupby("product_type")["review_count"].sum().sort_values(ascending=False)
        lines = [center("YOUR CART", 24), "-" * 24]
        lines += [line(t[:14].lower(), f"{v:,}", 24) for t, v in totals.items()]
        lines += ["-" * 24, line("TOTAL", f"{totals.sum():,}", 24)]
        st.code("\n".join(lines), language=None)

    st.markdown("**What did we find?**")
    st.container(border=True).write("(Findings and insights will be written here.)")
    footer()


# ============================================================
# 03 Data 2  (김다빈)
# ============================================================
def page_data2():
    index_nav("Data 2")
    tag = page_header("03", "NEW FINDS · DATA 2", "New finds",
                      "What can a new dataset teach us that we did not know?", ["Kim Dabin"])
    price_tag(tag, "(the most surprising thing we learned)")
    a, b = st.columns(2)
    with a.container(border=True):
        st.markdown("**Product label · about the data**")
        st.write("(Source, size, variables)")
    with b.container(border=True):
        st.markdown("**First look**")
        st.info("Charts will appear here.", icon=":material/hourglass_top:")
    with st.container(border=True):
        st.markdown("**What did we learn**")
        st.write("(Insights)")
    footer()


# ============================================================
# 04 AI  (김지우) — 계산대
# ============================================================
def page_ai():
    index_nav("AI")
    tag = page_header("04", "CHECKOUT · AI", "Checkout",
                      "How did we use AI, and what did we do ourselves?", ["Kim Jiwoo"])
    price_tag(tag, "(our honest summary)")

    left, right = st.columns([3, 2], gap="large")
    with left:
        with st.container(border=True):
            st.markdown("**Ethics statement**")
            st.write("(Statement)")
            st.caption("Signed: " + " · ".join(MEMBERS))
        st.markdown("**AI vs. us, section by section**")
        st.dataframe(pd.DataFrame({"Section": ["01 PCA", "02 Data 1", "03 Data 2", "04 AI"],
                                   "What AI did": [""] * 4, "What we did": [""] * 4}),
                     hide_index=True, width="stretch")
    with right:   # 팀 영수증 (기여는 문장으로만, 비율 숫자 없음)
        st.markdown("**Team receipt · who did what**")
        lines = [center("CART TO CHART MART"), center("TEAM RECEIPT"), DASH]
        for name in MEMBERS:
            lines += [name.upper(), "    (what this member did)", ""]
        lines += [DASH, center("THANK YOU FOR SHOPPING!")]
        st.code("\n".join(lines), language=None)
        st.plotly_chart(barcode("880404"), config=FIXED, key="ai_barcode")

    st.markdown("**Reflections**")
    cols = st.columns(len(MEMBERS))
    for col, name in zip(cols, MEMBERS):
        with col.container(border=True, height="stretch"):
            st.markdown(f"**{name}**")
            st.write("(1-2 paragraphs)")
    footer()


# ---------------- 페이지 등록 ----------------
# position="hidden": 왼쪽 바 메뉴는 숨기고, 위쪽 인덱스 파일로만 이동한다.
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", default=True),
    "PCA": st.Page(page_pca, title="01 PCA", url_path="pca"),
    "Data 1": st.Page(page_data1, title="02 Data 1", url_path="data1"),
    "Data 2": st.Page(page_data2, title="03 Data 2", url_path="data2"),
    "AI": st.Page(page_ai, title="04 AI", url_path="ai"),
}
st.navigation(list(PAGES.values()), position="hidden").run()
