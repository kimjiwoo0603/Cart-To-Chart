# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색은 .streamlit/config.toml (검정 바탕, 주황은 글자/테두리만), 마트 정면 그림은 design.py 의 plotly,
#       움직임 = plotly 애니메이션과 마우스 효과(브라우저 안에서 처리, 서버 계산 없음).
# 실행: 이 폴더(project3/streamlit)에서  streamlit run app.py
#
# 콘셉트: "CART TO CHART MART" 의 팀 파일철
#   - 인트로: 화면 가득 마트 정면. 간판의 PUSH TO OPEN -> 문이 열리고 안으로 확대 -> Walk in 으로 입장
#   - 왼쪽 = 내 장바구니(목차). 페이지 하나가 상품 하나, 둘러본 상품은 체크 표시
#   - 입구의 바코드: 마우스를 올리면 빨간 스캔선, 아래 Scan 버튼(스캐너 아이콘)을 누르면 SCANNED 후 그 진열대로 이동
#   - 각 페이지 맨 위 가격표 = 한 줄 결론, 맨 아래 = 이전/다음 통로 버튼
# ============================================================

import time
from pathlib import Path
from datetime import datetime, timedelta, timezone

import pandas as pd
import streamlit as st

import eot                      # Data 1 / Data 2 / Data 1+2 의 데이터와 그래프 (eot.py)
from design import FIXED, barcode, center, cheer_art, door, hero_art, line, sign

st.set_page_config(page_title="Cart To Chart Mart", page_icon=":material/shopping_cart:",
                   layout="wide", initial_sidebar_state=250)   # 숫자 = 왼쪽 바 너비(px)

MEMBERS = ["Kim Jiwoo", "Kim Dabin", "Jeong Seeun", "Nam Jiwon", "An Seoyeon"]
HERE = Path(__file__).parent       # 이 파일이 있는 폴더
KST = timezone(timedelta(hours=9))  # 영수증 시각은 한국 시간
DASH = "-" * 38

# 장바구니 상품 = 페이지. (키, 상품 이름, 한 줄 설명, 아이콘)
ITEMS = [("Entrance", "Entrance", "Today's receipt and specials", ":material/storefront:"),
         ("PCA", "01  Shoes · PCA", "4,096 pixels become a few numbers.", ":material/footprint:"),
         ("Data 1", "02  Reviews · Data 1", "When and why reviews turn negative after a search spike.", ":material/reviews:"),
         ("Data 2", "03  Searches · Data 2", "Is this search spike truly unusual? 10 years, STL.", ":material/search_insights:"),
         ("Insight", "04  Final insight · Data 1+2", "Our final insight, and a toy to plan for a spike.", ":material/lightbulb:"),
         ("AI", "05  Checkout · AI", "How we used AI, honestly.", ":material/point_of_sale:")]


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
        line("    Amazon reviews", "553,604"),
        line("    word columns (p > n)", "73,550"),
        "03  SEARCHES (DATA 2)",
        line("    months of Google Trends", "120"),
        line("    toilet paper 2020 surprise", "32x"),
        "04  FINAL INSIGHT (DATA 1+2)",
        line("    early warning", "1-4 months"),
        "05  CHECKOUT (AI)",
        line("    honest AI receipt", "5 members"),
        DASH,
        line("ITEMS", "5 aisles"),
        line("TOTAL", "INSIGHTS"),
        DASH,
        center("THANK YOU FOR SHOPPING!"),
    ]


# ---------------- 인트로: 자동문 ----------------
# 화면 가득 마트 정면(design.door). 유리문의 PUSH TO OPEN 을 누르면 문이 열리고 매장 안으로 확대된다.
# 움직임은 plotly 가 브라우저 안에서 처리 -> 부드럽고 깜박임 없음, 서버 계산 0.
# (주의) 이 그림에는 on_select 를 걸지 않는다. 걸면 애니메이션 중 앱이 다시 실행돼 문이 닫힌 그림으로 돌아간다.
def intro_door():
    # 휴대폰인지: 브라우저가 보내는 User-Agent 글자에 Mobi/Android/iPhone 이 있으면 휴대폰 그림 사용
    agent = st.context.headers.get("User-Agent", "")
    mobile = any(word in agent for word in ("Mobi", "Android", "iPhone"))
    st.plotly_chart(door(mobile), config=FIXED)
    # 레드카펫 바로 아래, 화면 폭 가득 큰 버튼 -> 카펫을 따라 걸어 들어가는 느낌.
    # (버튼 색은 Python 설정으로 빨강을 줄 수 없어서 테두리 버튼 + 걷는 사람 아이콘)
    if st.button("**WALK IN** · on the red carpet", icon=":material/directions_walk:", width="stretch"):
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
    """가격표 = 회색 상자 + 주황 글자 제목 (주황으로 채우지 않음)."""
    with slot.container(border=True):
        st.markdown(f":orange[:material/sell: **TODAY'S ANSWER**]  \n{answer}")


def footer(current):
    """맨 아래: 이전 통로 / 다음 통로 버튼 -> 순서대로 둘러보기 쉽게."""
    keys = [k for k, *_ in ITEMS]
    i = keys.index(current)
    st.divider()
    prev_col, mid, next_col = st.columns([2, 3, 2])
    if i > 0:
        prev_col.page_link(PAGES[keys[i - 1]], label=f"Back: {ITEMS[i - 1][1]}", icon=":material/arrow_back:")
    if i < len(keys) - 1:
        next_col.page_link(PAGES[keys[i + 1]], label=f"Next: {ITEMS[i + 1][1]}", icon=":material/arrow_forward:")
    mid.caption(f"CART TO CHART MART  ·  pages visited {len(st.session_state.visited)} of {len(ITEMS)}  ·  "
                "Ewha Statistical Graphics with Big Data  ·  Fall 2026")
    if mid.button("Replay opening", icon=":material/replay:", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])


def item_card(key, name, text):
    """입구의 상품 카드. 바코드 그림에 마우스를 올리면 빨간 스캔선이 생기고,
    아래 Scan 버튼(바코드 스캐너 아이콘)을 누르면 SCANNED 그림으로 바뀐 뒤 그 페이지로 이동한다.
    (예전에는 바코드 그림 자체를 클릭해서 plotly '점 선택'으로 받았는데, 점에서 조금만 벗어나거나
     같은 곳을 다시 누르면 선택이 풀려서 이동이 안 됐다 -> 항상 확실히 반응하는 st.button 으로 바꿈)"""
    no, title = name.split(maxsplit=1)
    code = f"8801{no}"
    with st.container(border=True, height="stretch"):
        st.markdown(f":orange[AISLE {no}]  \n**{title}**")
        st.caption(text)
        slot = st.empty()                            # 바코드 그림 자리 (스캔 후 SCANNED 그림으로 교체)
        slot.plotly_chart(barcode(code), config=FIXED)
        scanned = st.button("Scan", key=f"scan_{key}", icon=":material/barcode_scanner:", width="stretch")
    if scanned:
        slot.plotly_chart(barcode(code, done=True), config=FIXED)
        time.sleep(0.25)                             # SCANNED 를 잠깐 보여 주고 이동
        st.switch_page(PAGES[key])


# ============================================================
# 입구 (첫 화면)
# ============================================================
def page_entrance():
    if not st.session_state.get("intro_done"):
        intro_door()
        return                     # 입장 전에는 문만 보여 준다

    cart_nav("Entrance")
    # 입구 = 이 사이트가 말하려는 이야기 한 편 (Shiny Home 과 같은 구성)
    #   1) 배너: 최종 결론 한 문장 + 카트 캐릭터  2) 이야기 3줄 (Data 2 -> Data 1 -> Data 1+2)
    #   3) 통로 바코드 카드  4) 영수증(접기)
    with st.container(border=True):
        art, words = st.columns([5, 7], vertical_alignment="center")
        art.plotly_chart(hero_art(), config=FIXED)
        with words:
            st.caption("CART TO CHART MART")
            st.markdown("## An unusual search spike is an")
            st.markdown("# :orange[early warning.]")
            st.markdown("#### Check quality now. Prepare stock and delivery for the next :orange[1-4 months.]")
            st.caption("What shoppers put in their carts, turned into charts. For sellers and inventory planners.")

    st.subheader("How we know, in three steps")
    r = eot.stl_ratio()
    tp, wp = round(r.loc["TOILET_PAPER", "ratio"]), round(r.loc["SURFACE_CLEANING_WIPE", "ratio"])
    story_row(f"{tp}x", "Data 2 · 10 years of Google searches",
              "In spring 2020, searches for toilet paper jumped like never before.",
              f"{tp}x bigger than any other surprise in 10 years (wipes {wp}x). "
              "Cups and blankets had bigger surprises in other years.", "Data 2", "Data 2")
    story_row("1-4 mo", "Data 1 · 553,604 Amazon reviews",
              "Then reviews turned negative, but not all at once.",
              "Hobby goods like puzzles right away (25% -> 36%). Stockpile goods like toilet paper 1-4 months later (33% -> 46%).",
              "Data 1", "Data 1")
    story_row("Plan", "Data 1 + 2 · the takeaway", "So a seller can prepare before reviews turn bad.",
              "Pick your kind of product and the date searches jumped; get a dated checklist based on 2020.",
              "Insight", "Data 1+2")

    st.subheader("Pick an aisle", divider="orange")
    st.caption("Hover a barcode to see the scanner line, then press Scan to walk in.")
    for col, (key, name, text, _) in zip(st.columns(5), ITEMS[1:]):
        with col:
            item_card(key, name, text)
    with st.expander("Today's receipt", icon=":material/receipt_long:"):
        st.code("\n".join(today_receipt()), language=None)
    footer("Entrance")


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
    footer("PCA")


# ============================================================
# 공통 조각 (Data 1, Data 2, Data 1+2 에서 같이 씀)
# ============================================================
def answer_block(question, answer, note=None):
    """큰 답 블록: 질문(작은 주황) -> 답(아주 큰 글씨) -> 한 줄 메모. 아이콘 칸 대신 (Shiny answer_block 과 같음)."""
    st.markdown(f":orange[**{question}**]")
    st.markdown(f"## {answer}")
    if note:
        st.caption(note)
    st.divider()


def big_list(items):
    """번호 목록: [(큰 한 줄, 작은 근거), ...] -> 1 / 2 / 3 이 크게."""
    for i, (main, note) in enumerate(items, 1):
        no, text = st.columns([1, 14], vertical_alignment="center")
        no.markdown(f"## :orange[{i}]")
        text.markdown(f"#### {main}  \n:gray[{note}]")


def story_row(big, label, text, sub, page, link):
    """Home 이야기 한 줄: 큰 숫자 + 이름표 | 문장 + 설명 | 그 페이지로 가는 링크."""
    st.divider()
    a, b, c = st.columns([2.2, 7, 1.6], vertical_alignment="center")
    a.markdown(f"## :orange[{big}]")
    a.caption(label.upper())
    b.markdown(f"#### {text}  \n:gray[{sub}]")
    c.page_link(PAGES[page], label=link, icon=":material/arrow_forward:")


def learned(main, *more):
    """단계 맨 아래 '무엇을 배웠나': 굵은 한 줄 + 작은 근거 목록."""
    with st.container(border=True):
        st.markdown(f":orange[:material/lightbulb: **WHAT WE LEARNED**]  \n**{main}**")
        if more:
            st.caption("\n".join(f"- {m}" for m in more))


def how(*lines):
    """단계 맨 위 '어떻게 했나' 1~2줄."""
    st.markdown(":orange[**How we did it**]  \n" + "  \n".join(lines))


def strip(title, big, *notes, good=False):
    """결과 한 줄 띠: 테두리 상자 + 큰 글씨. good=True 면 주황 체크 아이콘."""
    mark = ":orange[:material/check_circle:]" if good else ":material/info:"
    with st.container(border=True):
        st.markdown(f"{mark} {title}  ·  **:orange[{big}]**" + "".join(f"  \n:gray[{n}]" for n in notes))


def show(fig, key=None):
    st.plotly_chart(fig, config=eot.FIXED, key=key)


# ============================================================
# 02 Data 1  (남지원 · 김지우) — 리뷰 55만 개: 검색 급증 뒤 언제, 무엇에 대해 부정적이 되나
# 탭: Your guess / Overview / Our analysis (6단계) / Try it yourself
# 숫자와 문장은 Shiny R/tab_data1.R 과 같다
# ============================================================
D1_STEPS = ["1. Question & data", "2. Measuring", "3. When?", "4. How much?", "5. About what?", "6. What we learned"]
D1_EXAMPLES = {
    "Complaint": "Two pieces were missing and the box was damaged. I was angry and disappointed, what a waste. I returned it.",
    "Praise": "Love this puzzle! Great quality, the pieces fit perfectly and my kids had so much fun.",
    "Mixed": "I was happy with how evenly the pan bakes, but the coating started peeling after a month. Disappointed."}
D1_REG = ["Fun puzzle for the family, nice quality.", "Great puzzle, but one piece was missing.",
          "The puzzle was fine but two pieces were missing."]
CHOICES = list(eot.NAMES)          # 상품 코드 6개 (화면에는 eot.label 로 이름 + 그룹)
pct = lambda x: f"{100 * x:.0f}%"


def page_data1():
    cart_nav("Data 1")
    tag = page_header("02", "REVIEWS · DATA 1", "Reviews",
                      "When Google searches for a product spike, do its reviews turn negative?",
                      ["Nam Jiwon", "Kim Jiwoo"])
    price_tag(tag, "**not where the spike is biggest.** Hobby goods got more negative right away (quality); "
                   "stockpile goods 5-16 weeks later (stock and delivery).")
    d = eot.load()
    guess, overview, analysis, try_it = st.tabs(["Your guess", "Overview", "Our analysis", "Try it yourself"])

    # ---- 0. Your guess: 답을 보기 전에 맞혀 보기 ----
    with guess:
        st.markdown("##### Quiz: in spring 2020 (COVID-19 lockdown), Google searches for these six products suddenly jumped.")
        left, right = st.columns([7, 5], gap="large")
        with left.container(border=True):
            st.markdown("**Clue: how much did Google searches jump?**")
            show(eot.clue_chart(d))
            st.caption("Biggest weekly jump in spring 2020, compared with the same weeks of 2016-2019 "
                       "(z = standard deviations above normal).")
        with right.container(border=True):
            st.markdown(":orange[**QUESTION**]  \n**Which product's Amazon reviews got MORE negative during its search spike?**")
            pick = st.radio("Your answer", CHOICES, index=None, format_func=eot.NAMES.get, label_visibility="collapsed")
        if pick:
            g = eot.GROUP[pick]
            msg = {"Stay-home hobby": "Right! Puzzles and baking pans, the goods people used at home every day, "
                                      "got more negative right away.",
                   "Stockpile": "It looks like the obvious answer: toilet paper had by far the biggest search spike. "
                                "But stockpile goods were not significantly more negative during the spike. "
                                "Their complaints came 5-16 weeks later, about stock and delivery.",
                   "Steady": "Blankets and cups changed only a little. Everyone was slightly more negative in spring 2020, "
                             "so we use these two as the baseline."}[g]
            strip("You picked", eot.NAMES[pick], msg, good=g == "Stay-home hobby")
            with st.container(border=True):
                st.markdown("**Change in negative reviews during each product's search spike**")
                show(eot.guess_chart(d, pick))
                st.caption("2020 spike weeks minus the same weeks one year earlier. * = significant after Holm correction.")

    # ---- 1. Overview: 한눈에 보는 결론 ----
    with overview:
        answer_block("When Google searches for a product spike, do its reviews turn negative?",
                     "Yes, but not where the spike is biggest. How the product is used decides when, and about what.",
                     "553,604 Amazon reviews of 6 household products, July 2018 - December 2021, lined up with Google Trends.")
        for col, (grp, pt, before, after, when, what) in zip(st.columns(2), [
                ("Stay-home hobby goods", "PUZZLES", "25%", "36%", "Right away", "The product: missing pieces, poor quality"),
                ("Stockpile goods", "TOILET_PAPER", "33%", "46%", "5-16 weeks later",
                 "Buying: out of stock, late delivery, substitute brands")]):
            with col.container(border=True):
                st.badge(grp, color="orange" if "hobby" in grp else "gray")
                m1, m2 = st.columns(2)
                m1.metric(f"{eot.NAMES[pt]}: negative reviews", after, f"from {before} in 2019", delta_color="off")
                m2.markdown(f":orange[**When**]  \n{when}  \n:orange[**About**]  \n{what}")
                show(eot.week_chart(d, [pt], h=220, peak=True), key=f"mini_{pt}")
        st.markdown(":gray[**How:** find each product's spring 2020 search spike, compare with the same weeks a year "
                    "earlier, classify every review with our classifier, test it, and recheck in winter 2020.]")
        st.page_link(PAGES["Insight"], label="Make a plan for your product (Data 1+2 toy)", icon=":material/checklist:")

    # ---- 2. Our analysis: 6단계, 한 번에 한 단계 ----
    with analysis:
        if "d1_step" not in st.session_state:
            st.session_state.d1_step = D1_STEPS[0]

        def move(k):        # Previous / Next 버튼: 단계 번호를 하나 옮김 (버튼 콜백 = 다시 그리기 전에 실행)
            i = D1_STEPS.index(st.session_state.d1_step or D1_STEPS[0])
            st.session_state.d1_step = D1_STEPS[min(max(i + k, 0), len(D1_STEPS) - 1)]

        st.markdown("##### How did we get from 553,604 reviews to the answer?")
        # format_func: "1. ..." 이 마크다운 번호 목록으로 바뀌지 않게 점 앞에 \\ 를 붙임
        step = st.pills("Step", D1_STEPS, key="d1_step", label_visibility="collapsed",
                                    format_func=lambda s: s.replace(". ", "\\. ", 1)) or D1_STEPS[0]
        analysis_step(d, step)
        p, _, n = st.columns([1, 4, 1])
        p.button("Previous", icon=":material/arrow_back:", on_click=move, args=(-1,), width="stretch")
        n.button("Next step", icon=":material/arrow_forward:", on_click=move, args=(1,), width="stretch")
        d1_terms()

    # ---- 3. Try it yourself: 리뷰를 직접 써서 넣어 보기 ----
    with try_it:
        d1_try()
    footer("Data 1")


def analysis_step(d, step):
    """Our analysis 의 한 단계 그리기. 단계마다: 어떻게 했나 -> 그래프 -> 배운 것."""
    if step == D1_STEPS[0]:
        how("Reviews: all 553,604 reviews of six products, July 2018 - December 2021 (Amazon Reviews 2023).",
            "Spike: the 4 weeks after each product's biggest Google search jump in spring 2020.")
        left, right = st.columns([7, 5])
        with left.container(border=True):
            st.markdown("**How much did Google searches jump in spring 2020?**")
            show(eot.clue_chart(d, colored=True), key="a_search")
            st.caption("z = how unusual the jump was (standard deviations above the same weeks of 2016-2019).")
        with right.container(border=True):
            st.markdown("**Three kinds of products**")
            for icon, name, prods, words in [("inventory_2", "Stockpile", "Toilet paper, Wipes", "Panic buying · Stored at home"),
                                             ("extension", "Stay-home hobby", "Puzzles, Baking pan", "Used for hours · Lockdown hobby"),
                                             ("coffee", "Steady", "Blanket, Cup", "Little change · Baseline")]:
                st.markdown(f":orange[:material/{icon}:] **{name}**  ·  {prods}  \n:gray[{words}]")
        learned("Search shocks differed hugely: toilet paper z = 53, puzzles z = 7, cups z = 2.",
                "Question: does a bigger search shock mean more unhappy buyers?")

    elif step == D1_STEPS[1]:
        how("Goal: tell which reviews are negative without reading half a million of them.",
            "Main tool: our own classifier. Two ready-made tools are only baselines.")
        with st.container(border=True):
            st.markdown(":orange[**Our classifier: learned from 2018 star ratings**]")
            st.markdown(":orange[:material/school:] **1. Learn** · 51,680 reviews from 2018 with stars: "
                        "1-2 stars = negative, 4-5 = positive  \n"
                        ":orange[:material/balance:] **2. Weigh the words** · each of 73,550 words and word pairs gets a weight "
                        "(more columns than reviews, p > n)  \n"
                        ":orange[:material/check:] **3. Decide** · add up the weights -> chance of 1-2 stars; above 50% = negative")
            ex = "Returned it. Two pieces were not in the box."
            p, _, w = eot.score(ex)
            st.code(f'"{ex}"\n' + "   ".join(f"{t} {c:+.1f}" for t, c in w["contrib"].head(3).items())
                    + f"\nchance {100 * p:.0f}%  ->  negative", language=None)
            st.markdown("#### :orange[Finds 8 in 10 negative reviews (F1 0.84)]")
        left, right = st.columns(2)
        with left.container(border=True):
            st.markdown("**Out of 10 truly negative reviews, how many did each tool find?**")
            show(eot.recall_chart(d))
            st.caption("48 toilet paper reviews that two of us labelled by hand.")
        with right.container(border=True, height="stretch"):
            st.markdown("**Baselines (ready-made tools)**")
            st.markdown(":material/menu_book: **VADER: a word dictionary**  \n"
                        ":gray[Gives the review above 0 points (no dictionary word) -> missed]")
            st.markdown(":material/smart_toy: **LLM: Mistral-7B, asked (not trained)**  \n"
                        ":gray[Names the emotion in each review; careful but misses most negatives]")
            st.caption("Both were right when they flagged a review, but missed 6 in 10.")
        with st.expander("Inside the classifier: how one review becomes a chance (logistic regression)",
                         icon=":material/calculate:"):
            text = st.radio("Example", D1_REG, index=1, label_visibility="collapsed")
            steps, curve, z, p, _ = eot.reg_charts(text)
            a, b = st.columns([7, 5])
            with a:
                show(steps, key="reg_steps")
            with b:
                show(curve, key="reg_curve")
            st.markdown(f"Total score **{z:+.1f}** -> chance of 1-2 stars **:orange[{100 * p:.0f}%]** -> "
                        + ("**counted as negative**" if p > .5 else "not negative"))
            st.caption("Left: start at the intercept, each word adds TF-IDF x weight. "
                       "Right: the logistic curve turns the total into a chance.")
        with st.expander("Words the classifier relies on most", icon=":material/text_fields:"):
            show(eot.words_chart(d), key="words")
            st.caption("Orange words push a review towards 1-2 stars, grey words away from it.")
        with st.expander("How the two baselines work", icon=":material/menu_book:"):
            a, b = st.columns(2)
            with a.container(border=True):
                st.markdown("**1 · VADER** · a word dictionary  \n"
                            "Each word has a fixed score. Add them up; at or below -0.05 counts as negative.")
                st.code('"Returned it. Two pieces were not in the box."\nno word in the dictionary\n'
                        "score 0.00  ->  not negative", language=None)
                st.markdown("**Found 39% of the negative reviews**")
            with b.container(border=True):
                st.markdown("**2 · LLM (Mistral-7B)** · an AI that reads the review  \n"
                            "We give it instructions and a review; it names each emotion and the words that caused it.")
                st.code('emotion: Anger\ntrigger: "...the first 2 puzzles we did were\n  missing pieces. What a waste of time."\n'
                        "Anger is a negative emotion  ->  negative", language=None)
                st.markdown("**Found 39% of the negative reviews**")
            pt = st.selectbox("LLM emotions by product", CHOICES, index=CHOICES.index("BAKING_PAN"), format_func=eot.label)
            show(eot.llm_chart(pt), key="llm")
            st.caption("100 reviews per product and period, so only large changes are significant "
                       "(baking pan joy 87% -> 72%, p = .014).")
        with st.expander("Full accuracy table", icon=":material/table:"):
            st.dataframe(eot.perf_table(d), hide_index=True, width="stretch")
            st.caption("Held-out test: 20% of 2018 reviews, star rating as the answer.")
        learned("Our classifier finds twice as many negative reviews as the baselines.",
                "From here on, negative review = classifier chance above 50%.")

    elif step == D1_STEPS[2]:
        how("Each week's share of negative reviews: 2020 (orange) laid over the same weeks of 2019 (grey).",
            "Same weeks = seasons cancel out. A gap = something changed in 2020.")
        with st.container(border=True):
            a, b, c = st.columns([5, 4, 3])
            pt = a.selectbox("Product", CHOICES, index=CHOICES.index("PUZZLES"), format_func=eot.label,
                             help="Stockpile = bought in panic, Stay-home hobby = used for hours at home, "
                                  "Steady = small search change (baseline).")
            measure = b.pills("Negative review measured by", ["neg_rate4", "neg_vader_rate4"],
                                          default="neg_rate4",
                                          format_func=lambda m: "Classifier" if m == "neg_rate4" else "VADER",
                                          help="Classifier = our main measure. VADER = baseline word dictionary.")
            all6 = c.toggle("Show all 6 products")
        measure = measure or "neg_rate4"
        if not all6:
            ph = d["phases"].query("product_type == @pt").set_index("phase")
            sig = lambda r: " (significant)" if r["holm_p"] < .05 else " (not significant)"
            s4, s16 = ph.loc["spike4"], ph.loc["post5_16"]
            strip(eot.NAMES[pt], f"{pct(s4['neg_base'])} -> {pct(s4['neg_spike'])}", "during the spike" + sig(s4),
                  f"5-16 weeks after: {pct(s16['neg_base'])} -> {pct(s16['neg_spike'])}{sig(s16)}",
                  good=s4["holm_p"] < .05 or s16["holm_p"] < .05)
        with st.container(border=True):
            st.markdown("**Share of negative reviews, 2019 vs 2020 (4-week moving average)**")
            show(eot.week_chart(d, CHOICES if all6 else [pt], measure, h=520 if all6 else 360, peak=not all6), key="week")
            st.caption("Orange band = this product's spring 2020 search spike. Light band = 5-16 weeks after.")
        learned("Hobby goods rose right away. Stockpile goods rose about a month later.",
                "Blankets and cups rose a little: everyone was slightly more negative in 2020.")

    elif step == D1_STEPS[3]:
        how("Periods: 8 weeks before, the 4-week spike, 5-16 and 17-30 weeks after. 2020 vs 2019 in each.",
            "Is it more than luck? A test per product (24 tests, so Holm-corrected) and a regression against blankets and cups.")
        opts = list(eot.PHASES) + ["winter"]
        phase = st.pills("Period (weeks from the start of each product's spike)", opts, default="spike4",
                                     format_func=lambda p: eot.PHASES.get(p, "Winter 2020 recheck"),
                                     help="8 weeks before checks that the lines were parallel before the spike.") or "spike4"
        a, b = st.columns([7, 5])
        with a.container(border=True):
            st.markdown("**Negative reviews: 2019 (grey) -> 2020 (orange)**")
            show(eot.dumbbell(d, phase), key="dumb")
            st.caption("* = more than luck (significant after Holm correction).")
        with b.container(border=True):
            st.markdown("**Extra rise compared with blankets and cups**")
            show(eot.or_chart(d, phase), key="or")
            st.caption("Above 1 = rose more than blankets and cups. Bars = 95% CI.")
        with st.expander("What is the Holm correction?", icon=":material/balance:"):
            a, b = st.columns([5, 7])
            a.markdown("**Why.** 24 tests at once: about a 71% chance that at least one looks significant by pure luck, "
                       "like rolling a die many times and getting a six.  \n\n"
                       "**How.** Sort the 24 p-values. The smallest must beat 0.05 / 24 = 0.0021, the next 0.05 / 23, "
                       "and so on. Stop at the first fail.")
            a.caption("Winter recheck = a separate set of 6 tests (first bar 0.05 / 6).")
            b.caption("The six products for the period chosen above. Rank = place among all the tests.")
            b.dataframe(eot.holm_table(d, phase), hide_index=True, width="stretch")
        learned("Hobby goods rose 1.4 times more than the baseline during the spike. Stockpile goods caught up 5-16 weeks later.",
                "Spike: puzzles 25% -> 36%, baking pans 13% -> 22%, toilet paper 36% -> 38% (not significant).",
                "5-16 weeks after: toilet paper 33% -> 46%, wipes 18% -> 33%.",
                "Winter 2020: hobby goods again 1.2 times more (p = .017). Not a one-off.")

    elif step == D1_STEPS[4]:
        how("Topic word lists (e.g. 'missing piece', 'out of stock', 'shipping', 'covid'): "
            "how many reviews mention each, 2020 vs 2019.")
        four = ["PUZZLES", "BAKING_PAN", "TOILET_PAPER", "SURFACE_CLEANING_WIPE"]
        a, b = st.columns([1, 1])
        pt = a.selectbox("Product", four, format_func=eot.label, key="why_pt")
        b.caption("Hobby goods: the 4-week spike. Stockpile goods: 5-16 weeks after.")
        if pt == "PUZZLES":
            r = d["complain"].query("product_type == @pt and complaint == 'missing_parts'").iloc[0]
            strip("Puzzles", f"{100 * r['share_base']:.1f}% -> {100 * r['share_spike']:.1f}%",
                  "of reviews say pieces were missing (more than doubled)", good=True)
        elif eot.GROUP[pt] == "Stockpile":
            r = d["content"].query("product_type == @pt and content == 'new_product_share'").iloc[0]
            strip(eot.NAMES[pt], f"{pct(r['share_neg_spike'])} negative",
                  f"for products first sold after the spike (substitutes), vs {pct(r['share_neg_base'])} for products sold before",
                  good=True)
        else:
            r = d["complain"].query("product_type == @pt and complaint == 'defect'").iloc[0]
            strip(eot.NAMES[pt], f"{100 * r['share_base']:.1f}% -> {100 * r['share_spike']:.1f}%",
                  "of reviews mention broken, rusted or damaged pans", good=True)
        a, b = st.columns([7, 5])
        with a.container(border=True):
            st.markdown("**How often reviews mention each topic**")
            show(eot.topic_chart(d, pt), key="topic")
            st.caption("* = more than luck (significant after Holm correction).")
        with b.container(border=True, height="stretch"):
            st.markdown("**In their own words (2020 reviews)**")
            for _, q in d["quotes"].query("product_type == @pt").iterrows():
                st.markdown(f"> \"{q['text']}\"  \n> :gray[{q['rating']:.0f} stars, {q['review_date']}]")
        learned("Puzzles: complaints about the product. Toilet paper: complaints about buying it.",
                "Puzzles: 'missing pieces' 4.5% -> 10.7% of reviews.",
                "Toilet paper: out of stock 0% -> 11%, delivery 7% -> 12%, COVID 0% -> 13%; quality unchanged.",
                "Substitute toilet paper brands (first sold after the spike): 78% negative vs 42%.")

    else:
        big_list([("A bigger search spike does not mean more complaints.",
                   "Toilet paper: biggest jump, no extra negativity during it."),
                  ("Hobby goods: quality complaints, right away.", "Used for hours at home, so defects show up fast."),
                  ("Stockpile goods: stock and delivery complaints, 1-4 months later.",
                   "Empty shelves, late parcels, substitute brands.")])
        with st.container(border=True):
            st.markdown(":orange[**Why use it:**] Google searches are free and daily. They tell a seller who should "
                        "prepare, and when, before reviews turn bad.")
            st.page_link(PAGES["Insight"], label="Try it: make a plan for a spike", icon=":material/checklist:")
        a, b = st.columns([7, 5])
        with a.container(border=True, height="stretch"):
            st.markdown("**What we would try next**\n"
                        "- **First-time buyers?** join with purchase histories (MIT Open E-commerce)\n"
                        "- **Check word lists** by hand, like the classifier\n"
                        "- **Other shocks** e.g. 2021 supply shortages")
        with b.container(border=True, height="stretch"):
            st.markdown("**Limit**  \nShows when and about what complaints rose, not that the search spike caused them.")
            st.caption("(First-time buyers could not be tested: 95% of reviewers had no earlier review in the category.)")


def d1_terms():
    """용어 설명 + 참고 자료 (접어 둠)."""
    with st.expander("Shelf labels · key terms", icon=":material/sell:"):
        terms = {
            "Negative review": "A review that our classifier judges as likely to be a 1-2 star review, using only its words. "
                               "It learned which words go with low stars from 2018 reviews. If the chance is above 50%, "
                               "we count the review as negative.",
            "TF-IDF": "A way to turn text into numbers. A word gets a high score in a review when it appears often in that "
                      "review but rarely in other reviews, so common words like 'the' count for little.",
            "F1": "A single accuracy score for finding negative reviews. It balances: of the reviews we flagged, how many "
                  "were really negative, and of the really negative ones, how many we found. 0 = useless, 1 = perfect.",
            "AUC": "Pick one negative and one positive review at random. AUC is the chance that the model gives the "
                   "negative one the higher score. 0.5 = coin flip, 1 = always right.",
            "Odds ratio": "Odds compare negative reviews to the rest: 25 negative out of 100 gives odds 25 / 75 = 0.33. "
                          "The odds ratio divides the odds after by the odds before. 1 = no change, above 1 = more negative.",
            "Holm correction": "We ran 24 tests at once (6 products x 4 periods), so a few small p-values could appear by "
                               "luck. Holm makes the cut-off stricter depending on how many tests we ran.",
            "z (search shock)": "How unusual a week's search interest was: the number of standard deviations above the "
                                "same weeks of earlier years. Larger z = bigger surprise jump."}
        cols = st.columns(2)
        for i, (k, v) in enumerate(terms.items()):
            cols[i % 2].markdown(f":orange[**{k}**]  \n{v}")
    with st.expander("References and data sources", icon=":material/menu_book:"):
        a, b = st.columns(2)
        a.markdown("**Papers and methods**\n"
                   "- Attri et al. (2025), Findings of EMNLP. [Emotion and cause extraction]"
                   "(https://aclanthology.org/2025.findings-emnlp.295) - the LLM method we followed\n"
                   "- Hutto & Gilbert (2014), ICWSM. [VADER](https://doi.org/10.1609/icwsm.v8i1.14550) - the baseline dictionary\n"
                   "- Mohammad & Turney (2013). [NRC Emotion Lexicon](https://saifmohammad.com/WebPages/NRC-Emotion-Lexicon.htm)"
                   " - emotion words in Try it yourself\n"
                   "- Holm (1979). [Holm-Bonferroni method](https://en.wikipedia.org/wiki/Holm%E2%80%93Bonferroni_method)"
                   " - correction for 24 tests (6 products x 4 periods)")
        b.markdown("**Data and tools**\n"
                   "- Hou et al. (2024). [Amazon Reviews 2023](https://amazon-reviews-2023.github.io) - all reviews of the six products\n"
                   "- Google. [Google Trends](https://trends.google.com/trends/) - search interest, used to find each spike\n"
                   "- Mistral AI. [Mistral-7B-Instruct-v0.2](https://huggingface.co/mistralai/Mistral-7B-Instruct-v0.2)"
                   " - the LLM, run on Google Colab\n"
                   "- scikit-learn. [TfidfVectorizer](https://scikit-learn.org/1.8/modules/generated/"
                   "sklearn.feature_extraction.text.TfidfVectorizer.html) - reviews into word columns")


def d1_try():
    st.markdown("##### Write a review and see which feelings it carries, and how many stars it would get.")
    st.caption("An emotion dictionary finds the feeling words (the same 8 emotions as our LLM analysis). "
               "Our models, trained on 2018 reviews, guess the stars.")
    if "d1_text" not in st.session_state:
        st.session_state.d1_text = D1_EXAMPLES["Complaint"]
        st.session_state.d1_scored = D1_EXAMPLES["Complaint"]

    def use_example(k):     # 예시 버튼: 글을 넣고 바로 채점
        st.session_state.d1_text = st.session_state.d1_scored = D1_EXAMPLES[k]

    left, right = st.columns([4, 8], gap="large")
    with left.container(border=True):
        st.markdown("**Your review**")
        cols = st.columns(3)
        for col, k in zip(cols, D1_EXAMPLES):
            col.button(k, key=f"ex_{k}", on_click=use_example, args=(k,), type="tertiary")
        # form: 버튼을 누를 때만 다시 계산 (글자를 칠 때마다 계산하지 않음)
        with st.form("d1_form", border=False):
            text = st.text_area("Your review", key="d1_text", height=170, label_visibility="collapsed")
            st.caption("Write it like an Amazon review: what happened to the product, and how you felt.")
            if st.form_submit_button("Read my review", icon=":material/search:"):
                st.session_state.d1_scored = text
    text = st.session_state.d1_scored
    rows, pos, neg = eot.emotions(text)
    p, star, w = eot.score(text)
    with right:
        n = {e: len(v) for e, v in rows.items()}
        top = [e for e in n if n[e] == max(n.values())] if max(n.values()) else []
        main = ("No clear feeling" if not top else " + ".join(t.title() for t in top) if len(top) <= 3 else "Mixed feelings")
        words = lambda x: ", ".join(dict.fromkeys(x)) or "none"
        strip("Main feeling", main, f"Negative words: {words(neg)}", f"Positive words: {words(pos)}",
              good=len(neg) > len(pos))
        a, b = st.columns([7, 5])
        with a.container(border=True):
            st.markdown("**Emotions in your words (NRC dictionary)**")
            show(eot.emotion_chart(rows), key="try_emo")
            st.caption("Orange = negative emotions. Words right after 'not', 'never', 'don't' are skipped.")
        with b.container(border=True, height="stretch"):
            st.markdown("**How many stars would this person give?**")
            st.metric("Guessed stars", f"{star:.1f} / 5")
            st.progress(star / 5)
            st.markdown(f"Negative chance **:orange[{100 * p:.0f}%]**  ·  " +
                        ("**:orange[Our analysis: counted as negative]**" if p > .5 else "Our analysis: not counted as negative"))
            top = w.head(5)
            if not top.empty:
                show(eot.hbar(list(top.index), list(top["contrib"]), [f"{c:+.1f}" for c in top["contrib"]],
                              [eot.ORANGE if c > 0 else eot.GREY for c in top["contrib"]], "Push towards 1-2 stars", h=200,
                              xmax=max(top["contrib"].max(), 0.1) * 1.4),
                     key="try_words")
            mae, within = eot.star_perf()
            st.caption(f"Learned from 55,099 star-rated 2018 reviews. On held-out reviews the guess is off by {mae} stars "
                       f"on average, within 1 star {within}% of the time.")


# ============================================================
# 03 Data 2  (김다빈) — 10년 구글 검색량 + STL: 2020년 봄 급증은 정말 특이했나
# STL 결과는 Shiny(R stl, s.window = 7, robust) 에서 계산해 저장한 파일을 읽음 -> 두 앱 숫자 동일
# ============================================================
def page_data2():
    cart_nav("Data 2")
    r = eot.stl_ratio()
    x = lambda pt: round(r.loc[pt, "ratio"])
    when = lambda pt: f"{pd.Timestamp(r.loc[pt, 'other_month']):%b %Y}"
    tag = page_header("03", "SEARCHES · DATA 2", "Searches", "Was the spring 2020 search spike really unusual?",
                      ["Kim Dabin"])
    price_tag(tag, f"for toilet paper (**{x('TOILET_PAPER')}x**) and wipes (**{x('SURFACE_CLEANING_WIPE')}x**), "
                   "nothing like it in 10 years. For cups and blankets, other trends were bigger.")
    answer_block("Was the spring 2020 search spike really unusual?",
                 f"Only for stockpile goods: toilet paper {x('TOILET_PAPER')}x and wipes {x('SURFACE_CLEANING_WIPE')}x "
                 "bigger than any other surprise in 10 years.",
                 "Google Trends, US, monthly, Jan 2016 - Dec 2025, 6 keywords (not used in Project 2). "
                 "STL splits each series into trend + season + remainder; the remainder is the surprise.")
    with st.container(border=True):
        a, b = st.columns([5, 7])
        pt = a.selectbox("Product", CHOICES, index=CHOICES.index("PUZZLES"), format_func=eot.label, key="d2_pt")
        b.caption("Shaded = spring 2020 (March - June).")
    left, right = st.columns([8, 4])
    with left.container(border=True):
        st.markdown("**STL: searches = trend + season + remainder**")
        show(eot.stl_chart(pt), key="stl")
        st.caption("Search interest 0-100 (100 = the product's busiest month in 10 years). Each panel has its own scale.")
    with right.container(border=True, height="stretch"):
        st.markdown("**How to read it**")
        for icon, t, n in [("show_chart", "Data", "what Google reports each month"),
                           ("trending_up", "Trend", "the slow change over years (a smooth curve through the data)"),
                           ("autorenew", "Season", "the pattern that repeats every 12 months, e.g. blankets every winter"),
                           ("bolt", "Remainder", "what is left = the surprise. Big spikes here are not explained by trend or season")]:
            st.markdown(f":orange[:material/{icon}:] **{t}**  \n:gray[{n}]")
        st.code("searches = trend\n         + season\n         + remainder", language=None)
        st.caption("STL = Seasonal-Trend decomposition using Loess. Loess draws a smooth curve by fitting many small local lines.")

    with st.expander("Another way: differencing", icon=":material/remove:"):
        a, b = st.columns([8, 4])
        with a:
            col = st.pills("Difference", ["diff1", "diff12"], default="diff12", label_visibility="collapsed",
                                       format_func=lambda c: "1-month difference" if c == "diff1" else "12-month difference")
            show(eot.diff_chart(pt, col or "diff12"), key="diff")
        b.markdown("**1-month difference:** this month minus last month. Removes the trend, but the season stays.  \n\n"
                   "**12-month difference:** this month minus the same month last year. Removes the season. "
                   "This is what Data 1 did (2020 minus the same weeks of 2019).  \n\n"
                   "**Why STL here:** it keeps all three parts, so we can see how big the surprise was compared with "
                   "the normal season.")

    left, right = st.columns([7, 5])
    with left.container(border=True):
        st.markdown("**How many times bigger was the spring 2020 surprise?**")
        show(eot.ratio_chart(), key="ratio")
        st.caption("Biggest STL remainder in March-June 2020 divided by the biggest remainder in any other year. "
                   "Above 1 = 2020 was the biggest.")
    with right.container(border=True, height="stretch"):
        st.markdown(":orange[:material/lightbulb: **WHAT DID YOU LEARN**]  \n**Only stockpile goods had a once-in-10-years shock.**")
        st.markdown(f"- Toilet paper {x('TOILET_PAPER')}x and wipes {x('SURFACE_CLEANING_WIPE')}x any other year: "
                    "normal seasons could not have warned anyone.\n"
                    f"- Puzzles ({r.loc['PUZZLES', 'ratio']:.1f}x) and baking pans ({r.loc['BAKING_PAN', 'ratio']:.1f}x): "
                    f"2020 was the biggest, but other years came close ({when('PUZZLES')}, {when('BAKING_PAN')}).\n"
                    f"- Cups and blankets: another month surprised more ({when('DRINKING_CUP')}, {when('BLANKET')}), "
                    "so 2020 was not special for them.\n"
                    "- So a jump means most in a product that is usually quiet.")
    footer("Data 2")


# ============================================================
# 04 Data 1+2  (김지우) — 최종 인사이트 + 토이
# 탭 1 Final insight: 카트 캐릭터 배너, 큰 결론 한 줄, 3칸(신호 -> 시점 -> 할 일), How it works, 비교 표(접기)
# 탭 2 Toy: 상품 정보를 넣으면 언제 무엇을 대비할지. 2020년 실제 결과의 그룹 평균 (예측 모델 아님)
# ============================================================
def page_insight():
    cart_nav("Insight")
    st.badge("AISLE 04  ·  DATA 1 + 2", icon=":material/shopping_cart:", color="orange")
    final, toy = st.tabs(["Final insight", "Toy: Plan for a spike"])
    r = eot.stl_ratio()

    with final:
        # 1) 배너: 왼쪽 = 카트 캐릭터(막대 + 오르는 선), 오른쪽 = 큰 결론
        with st.container(border=True):
            art, words = st.columns([5, 7], vertical_alignment="center")
            art.plotly_chart(hero_art(), config=FIXED)
            with words:
                st.markdown("## An unusual search spike is an")
                st.markdown("# :orange[early warning.]")
                st.markdown("#### Check quality now. Prepare stock and delivery for the next :orange[1-4 months.]")
                st.badge("Stay ahead of the next spike!", icon=":material/campaign:", color="gray")
        # 2) 3칸: 검색 급증(Data 2) -> 불만 시점(Data 1) -> 할 일
        a, b, c = st.columns(3)
        with a.container(border=True, height="stretch"):
            st.markdown(":orange[:material/query_stats: **1. Search spike**] (Data 2)")
            st.markdown("#### Is interest suddenly rising?")
            st.markdown(f"Toilet paper, spring 2020: **:orange[{round(r.loc['TOILET_PAPER', 'ratio'])}x]** bigger "
                        "than any other surprise in 10 years.")
        with b.container(border=True, height="stretch"):
            st.markdown(":orange[:material/calendar_month: **2. When complaints rise**] (Data 1)")
            st.markdown("#### When do complaints come?")
            st.markdown(":orange-badge[Hobby goods] Right away (25% -> 36%)  \n\n"
                        ":gray-badge[Stockpile goods] 5-16 weeks later (33% -> 46%)")
        with c.container(border=True, height="stretch"):
            st.markdown(":orange[:material/inventory_2: **3. What to do**] (Action)")
            st.markdown("#### Be ready in advance!")
            st.markdown(":orange[:material/check_circle:] Check product quality  \n"
                        ":orange[:material/check_circle:] Secure stock  \n"
                        ":orange[:material/check_circle:] Plan delivery schedule")
        # 3) How it works: 3단계 + 응원하는 카트
        with st.container(border=True):
            st.markdown(":orange[:material/lightbulb:] **How it works**")
            s1, s2, s3, cheer = st.columns([3, 3, 3, 5], vertical_alignment="center")
            for col, (icon, t, n) in zip((s1, s2, s3), [
                    ("search", "1 · Analyse search data", "Spot a jump that is not just the season (STL)"),
                    ("show_chart", "2 · Know the timing", "Hobby goods now, stockpile goods 1-4 months later"),
                    ("notifications_active", "3 · Take action", "Prepare early, before reviews turn bad")]):
                col.markdown(f"### :orange[:material/{icon}:]\n**{t}**  \n:gray[{n}]")
            cheer.plotly_chart(cheer_art(), config=FIXED)
        # 4) 방법 비교 표 (접어 둠)
        with st.expander("How Data 1 and Data 2 read time differently", icon=":material/table:"):
            st.table(pd.DataFrame({
                "": ["Series", "Role of Google Trends", "How seasons are removed", "What we look at", "Question"],
                "Data 1 (reviews)": ["Weekly share of negative reviews, 2018-2021", "Only a calendar: when did the spike start?",
                                     "Seasonal difference: 2020 minus the same weeks of 2019",
                                     "Before / during / after the spike, tested", "What happened AFTER the spike?"],
                "Data 2 (searches)": ["Monthly Google searches, 2016-2025", "The thing we analyse",
                                      "STL: estimate the season and take it out", "The remainder: how big was the surprise?",
                                      "Was the spike itself unusual?"]}).set_index(""))

    with toy:
        st.markdown("##### Your product's searches just jumped. What should you prepare, and when?")
        st.caption("A toy, not a forecast: it replays what happened to our six products in 2020.")
        left, right = st.columns([4, 8], gap="large")
        with left.container(border=True):
            st.markdown("**Your product**")
            # form: Make my plan 을 누를 때만 다시 계산 (Shiny 의 eventReactive 와 같은 역할)
            with st.form("plan_form", border=False):
                kind = st.radio("1. How do people use it?", ["Stockpile", "Stay-home hobby", "Steady"], format_func={
                    "Stockpile": "They stock up and store it (like toilet paper)",
                    "Stay-home hobby": "They use it for hours at home (like puzzles)",
                    "Steady": "Neither, an everyday item (like cups)"}.get)
                z = st.slider("2. How unusual is this week's search? (z)", 0, 60, 20,
                              help="Same scale as the Data 1 clue chart: cups reached 2, puzzles 7, toilet paper 53 in spring 2020.")
                usual = st.radio("3. Does it often jump anyway?", ["no", "yes"],
                                 format_func={"no": "No, it is usually steady", "yes": "Yes, seasons or trends move it"}.get,
                                 help="In 10 years of Google Trends, toilet paper and wipes never jumped like 2020, "
                                      "while cups jumped more in a later fashion trend.")
                start = st.date_input("Searches started jumping on", value=datetime(2020, 3, 15).date())
                st.form_submit_button("Make my plan", icon=":material/checklist:")
        level = "Watch" if z < 3 else "Check" if usual == "yes" else "Act"
        with right:
            strip("Signal", {"Watch": "Watch", "Check": "Check first", "Act": "Act now"}[level],
                  {"Watch": "Small jump (z below 3, like cups in 2020). Keep an eye on reviews.",
                   "Check": "Big jump, but this product often jumps with seasons or trends. Check it is not the usual pattern first.",
                   "Act": "Big jump in a usually steady product: a real warning, like toilet paper in 2020."}[level],
                  good=level == "Act")
            # 순서 (2026-12-03 지우 피드백): 신호 -> 주의 한 줄 -> 체크리스트(눌러서 체크) -> 그래프(접어 둠)
            weeks, dates, rise = eot.plan_peak(kind, pd.Timestamp(start))
            if kind == "Steady":
                st.markdown(f"#### No special warning: everyday goods rose only a few points (+{rise:.0f} pts) in 2020.")
            else:
                st.markdown(f"#### :orange[:material/warning:] Watch for negative reviews **{weeks}** ({dates}): "
                            f"about :orange[+{rise:.0f} pts] vs last year.")
            with st.container(border=True):
                st.markdown(":orange[**Your checklist**] · tick what is done")
                if level != "Act":
                    st.caption("Weak signal: treat this as a watch list for now." if level == "Watch"
                               else "Confirm the jump is unusual before acting.")
                items = eot.plan_items(kind, pd.Timestamp(start))
                done = 0
                for k, (when_, who, what) in enumerate(items):
                    # 체크하면 줄을 그어 '끝낸 일' 로 보이게 (계산에는 안 씀)
                    key = f"plan_{kind}_{k}"
                    text = f":orange[{when_}] **{who}:** {what}"
                    checked = st.session_state.get(key, False)
                    done += checked
                    st.checkbox(f"~~{text}~~" if checked else text, key=key)
                st.caption(f"{done} of {len(items)} done" if done else "Tick each task when it is done.")
            with st.expander("Why these dates? Negative reviews after the jump in 2020", icon=":material/show_chart:"):
                show(eot.plan_chart(kind, pd.Timestamp(start)), key="plan")
                st.caption("Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). "
                           "Values = average change vs one year earlier.")
        with st.container(border=True):
            st.caption("**How far can you trust it?** The numbers are averages of 2 products per group in one event "
                       "(spring 2020). Good for showing the pattern; not tested on other products or other shocks.")
    footer("Insight")


# ============================================================
# 05 AI  (김지우) — 계산대
# ============================================================
def page_ai():
    cart_nav("AI")
    tag = page_header("05", "CHECKOUT · AI", "Checkout",
                      "How did we use AI, and what did we do ourselves?", ["Kim Jiwoo"])
    price_tag(tag, "(our honest summary)")

    left, right = st.columns([3, 2], gap="large")
    with left:
        with st.container(border=True):
            st.markdown("**Ethics statement**")
            st.write("(Statement)")
            st.caption("Signed: " + " · ".join(MEMBERS))
        st.markdown("**:orange[AI vs. us]** · section by section")
        st.dataframe(pd.DataFrame({"Section": ["01 PCA", "02 Data 1", "03 Data 2", "04 Data 1+2", "05 AI"],
                                   "What AI did": [""] * 5, "What we did": [""] * 5}),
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
    footer("AI")


# ---------------- 페이지 등록 ----------------
# position="hidden": 기본 메뉴는 숨기고, 왼쪽 장바구니 목차(st.page_link)로 이동한다.
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", default=True),
    "PCA": st.Page(page_pca, title="01 PCA", url_path="pca"),
    "Data 1": st.Page(page_data1, title="02 Data 1", url_path="data1"),
    "Data 2": st.Page(page_data2, title="03 Data 2", url_path="data2"),
    "Insight": st.Page(page_insight, title="04 Data 1+2", url_path="insight"),
    "AI": st.Page(page_ai, title="05 AI", url_path="ai"),
}
st.navigation(list(PAGES.values()), position="hidden").run()
