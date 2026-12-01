# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색은 .streamlit/config.toml, 마트 정면 그림은 design.py 의 plotly,
#       움직임 = plotly 애니메이션과 마우스 효과(브라우저 안에서 처리, 서버 계산 없음).
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
#
# 콘셉트: "CART TO CHART MART" 의 팀 파일철
#   - 인트로: 화면 가득 마트 정면. 간판의 PUSH TO OPEN -> 문이 열리고 안으로 확대 -> Walk in 으로 입장
#   - 왼쪽 = 내 장바구니(목차). 페이지 하나가 상품 하나, 둘러본 상품은 체크 표시
#   - 입구의 바코드: 마우스를 올리면 빨간 스캔선, 누르면 SCANNED 후 그 진열대로 이동
#   - 각 페이지 맨 위 가격표 = 한 줄 결론
# ============================================================

import time
from pathlib import Path
from datetime import datetime, timedelta, timezone

import pandas as pd
import plotly.express as px
import streamlit as st

from design import FIXED, NAVY, ORANGE, barcode, center, door, line, sign

st.set_page_config(page_title="Cart To Chart Mart", page_icon=":material/shopping_cart:",
                   layout="wide", initial_sidebar_state=250)   # 숫자 = 왼쪽 바 너비(px)

MEMBERS = ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]
HERE = Path(__file__).parent       # 이 파일이 있는 폴더
KST = timezone(timedelta(hours=9))  # 영수증 시각은 한국 시간
DASH = "-" * 38

# 장바구니 상품 = 페이지. (키, 상품 이름, 한 줄 설명, 아이콘)
ITEMS = [("Entrance", "Entrance", "Today's receipt and specials", ":material/storefront:"),
         ("PCA", "01  Shoes · PCA", "4,096 pixels become a few numbers.", ":material/footprint:"),
         ("Data 1", "02  Reviews · Data 1", "Amazon reviews, week by week.", ":material/reviews:"),
         ("Data 2", "03  New finds · Data 2", "A fresh dataset, explored.", ":material/search_insights:"),
         ("AI", "04  Checkout · AI", "How we used AI, honestly.", ":material/point_of_sale:")]


# ---------------- 데이터 읽기 ----------------
# 위젯을 누를 때마다 스크립트 전체가 다시 돌기 때문에
# @st.cache_data 로 파일은 처음 한 번만 읽고 결과를 재사용한다.
@st.cache_data
def load_reviews():
    # app.py 가 있는 폴더 기준 경로 -> 배포 서버(다른 폴더에서 실행)에서도 파일을 찾는다
    df = pd.read_csv(HERE / "data" / "weekly_reviews.csv", parse_dates=["week"])
    weekly = df.groupby("week", as_index=False)["review_count"].sum()   # 합계도 한 번만 계산
    return df, weekly


reviews, weekly_total = load_reviews()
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


# ---------------- 인트로: 자동문 ----------------
# 화면 가득 마트 정면(design.door). 간판의 PUSH TO OPEN 을 누르면 문이 열리고 매장 안으로 확대된다.
# 움직임은 plotly 가 브라우저 안에서 처리 -> 부드럽고 깜박임 없음, 서버 계산 0.
# (주의) 이 그림에는 on_select 를 걸지 않는다. 걸면 애니메이션 중 앱이 다시 실행돼 문이 닫힌 그림으로 돌아간다.
def intro_door():
    st.plotly_chart(door(), config=FIXED)
    if st.button("Walk in", icon=":material/shopping_cart:", type="primary", width="stretch"):
        st.session_state.intro_done = True
        st.rerun()


# ---------------- 공통 조각 ----------------
def cart_nav(current):
    """왼쪽 '내 장바구니' = 목차. st.page_link 라 그림 없이 바로 뜬다 (빠름).
    둘러본 상품은 체크 아이콘, 아직 안 본 상품은 카트 담기 아이콘."""
    st.session_state.visited.add(current)
    seen = st.session_state.visited
    with st.sidebar:
        st.plotly_chart(sign(), config=FIXED)
        st.markdown("### :orange[My cart]")
        st.caption("PROJECT 3 · EWHA BIG DATA VISUALIZATION")
        for key, name, _, icon in ITEMS:
            mark = icon if key == current else (
                ":material/check_circle:" if key in seen else ":material/add_shopping_cart:")
            st.page_link(PAGES[key], label=name, icon=mark)
        st.divider()
        st.caption(f"Items checked: {len(seen)} of {len(ITEMS)}")
        st.progress(len(seen) / len(ITEMS))


def page_header(no, section, title, question, owners):
    """페이지 머리말: 통로 번호 + 제목 + 질문 + 담당자. 가격표(한 줄 결론) 자리를 돌려준다."""
    st.badge(f"AISLE {no}  ·  {section}", icon=":material/shopping_cart:", color="orange")
    st.title(title)
    st.markdown(f"##### {question}")
    st.caption("SHELF STAFF  ·  " + "  ·  ".join(o.upper() for o in owners))
    return st.empty()


def price_tag(slot, answer):
    slot.warning(f"**TODAY'S ANSWER** — {answer}", icon=":material/sell:")


def footer():
    st.divider()
    left, right = st.columns([4, 1])
    left.caption(f"CART TO CHART MART  ·  pages visited {len(st.session_state.visited)} of {len(ITEMS)}  ·  "
                 "Ewha Statistical Graphics with Big Data  ·  Fall 2026")
    if right.button("Replay opening", icon=":material/replay:", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])


def item_card(key, name, text):
    """입구의 상품 카드. 바코드에 마우스를 올리면 빨간 스캔선, 누르면 SCANNED 후 그 페이지로 이동.
    아래 Add to cart 링크로도 이동할 수 있다."""
    no, title = name.split(maxsplit=1)
    code = f"8801{no}"
    with st.container(border=True, height="stretch"):
        st.badge(f"AISLE {no}", color="orange")
        st.markdown(f"**{title}**")
        st.caption(text)
        slot = st.empty()
        event = slot.plotly_chart(barcode(code), key=f"scan_{key}", on_select="rerun",
                                  selection_mode="points", config=FIXED)
        st.page_link(PAGES[key], label="Add to cart", icon=":material/add_shopping_cart:")
    if event.selection.points:                       # 바코드를 눌렀다
        slot.plotly_chart(barcode(code, done=True), config=FIXED)
        time.sleep(0.35)
        st.switch_page(PAGES[key])


# ============================================================
# 입구 (첫 화면)
# ============================================================
def page_entrance():
    if not st.session_state.get("intro_done"):
        intro_door()
        return                     # 입장 전에는 문만 보여 준다

    cart_nav("Entrance")
    st.badge("AISLE 00  ·  ENTRANCE", icon=":material/storefront:", color="orange")
    st.title("Cart To :orange[Chart] Mart")
    st.markdown("##### We shop through what people **buy**, **search** and **say** online, "
                "and check out with charts.")

    st.subheader("Pick an item to walk into its aisle", divider="orange")
    st.caption("Hover a barcode to scan it, tap to walk in.")
    for col, (key, name, text, _) in zip(st.columns(4), ITEMS[1:]):
        with col:
            item_card(key, name, text)

    st.write("")
    left, right = st.columns([2, 3], gap="large")
    with left:
        st.subheader("Today's receipt", divider="orange")
        st.code("\n".join(today_receipt()), language=None)
    with right:
        st.subheader("Today's specials", divider="orange")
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

    st.subheader("How to shop here", divider="orange")
    h1, h2, h3 = st.columns(3)
    h1.info("**Open your cart** at the left: every section is one item.", icon=":material/shopping_cart:")
    h2.info("**Read the price tag**: every section starts with its answer.", icon=":material/sell:")
    h3.info("**Use the controls**: charts update instantly.", icon=":material/tune:")
    footer()



# ============================================================
# 01 PCA  (정세은: 심화 / 안서연: 설명)
# ============================================================
def page_pca():
    cart_nav("PCA")
    tag = page_header("01", "SHOES · PCA", "Shoes", "Can a few numbers describe a shoe photo?",
                      ["Jeong Seeun", "An Seoyeon"])
    price_tag(tag, "(main finding, e.g. how many components are enough)")

    st.subheader("How a photo goes through the till", divider="orange")
    a, b, c = st.columns(3)
    with a.container(border=True):
        st.markdown("**:orange[STEP 1]** · **Scan the photo**  \nA 64 x 64 grayscale shoe photo.")
    with b.container(border=True):
        st.markdown("**:orange[STEP 2]** · **4,096 numbers**  \nEvery pixel becomes one number in a row.")
    with c.container(border=True):
        st.markdown("**:orange[STEP 3]** · **A few PC scores**  \nPCA keeps the directions where shoes differ most.")

    left, right = st.columns([1, 2])
    with left.container(border=True):
        st.markdown("**Controls**")
        st.slider("Number of components (K)", 1, 100, 34)
        st.selectbox("Photo", ["(photos will be added)"])
    with right.container(border=True):
        st.markdown("**Result**")
        st.info("PCA results will appear here (read from a precomputed file).", icon=":material/hourglass_top:")

    st.subheader("Shelf labels · key terms", divider="orange")
    t1, t2, t3 = st.columns(3)
    t1.container(border=True).markdown("**Eigenshoe**  \n(to be written)")
    t2.container(border=True).markdown("**PC1 / PC2**  \n(to be written)")
    t3.container(border=True).markdown("**Score vs weight**  \n(to be written)")
    footer()


# ============================================================
# 02 Data 1  (남지원) — P2 주간 리뷰 요약으로 만든 동작하는 미리보기
# ============================================================
def page_data1():
    cart_nav("Data 1")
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

    st.subheader("What did we find?", divider="orange")
    st.container(border=True).write("(Findings and insights will be written here.)")
    footer()


# ============================================================
# 03 Data 2  (김다빈)
# ============================================================
def page_data2():
    cart_nav("Data 2")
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
    cart_nav("AI")
    tag = page_header("04", "CHECKOUT · AI", "Checkout",
                      "How did we use AI, and what did we do ourselves?", ["Kim Jiwoo"])
    price_tag(tag, "(our honest summary)")

    left, right = st.columns([3, 2], gap="large")
    with left:
        with st.container(border=True):
            st.markdown("**Ethics statement**")
            st.write("(Statement)")
            st.caption("Signed: " + " · ".join(MEMBERS))
        st.markdown("**:orange[AI vs. us]** · section by section")
        st.dataframe(pd.DataFrame({"Section": ["01 PCA", "02 Data 1", "03 Data 2", "04 AI"],
                                   "What AI did": [""] * 4, "What we did": [""] * 4}),
                     hide_index=True, width="stretch")
    with right:   # 팀 영수증 (기여는 문장으로만, 비율 숫자 없음)
        st.markdown("**:orange[Team receipt]** · who did what")
        lines = [center("CART TO CHART MART"), center("TEAM RECEIPT"), DASH]
        for name in MEMBERS:
            lines += [name.upper(), "    (what this member did)", ""]
        lines += [DASH, center("THANK YOU FOR SHOPPING!")]
        st.code("\n".join(lines), language=None)

    st.subheader("Reflections", divider="orange")
    cols = st.columns(len(MEMBERS))
    for col, name in zip(cols, MEMBERS):
        with col.container(border=True, height="stretch"):
            st.markdown(f"**{name}**")
            st.write("(1-2 paragraphs)")
    footer()


# ---------------- 페이지 등록 ----------------
# position="hidden": 기본 메뉴는 숨기고, 왼쪽 장바구니 목차(st.page_link)로 이동한다.
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", default=True),
    "PCA": st.Page(page_pca, title="01 PCA", url_path="pca"),
    "Data 1": st.Page(page_data1, title="02 Data 1", url_path="data1"),
    "Data 2": st.Page(page_data2, title="03 Data 2", url_path="data2"),
    "AI": st.Page(page_ai, title="04 AI", url_path="ai"),
}
st.navigation(list(PAGES.values()), position="hidden").run()
