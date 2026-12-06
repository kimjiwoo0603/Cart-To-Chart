# ============================================================
# app.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 규칙: Python만 사용 (HTML / JavaScript / CSS 직접 넣지 않기)
#       -> unsafe_allow_html, components.html 쓰지 않음
#       색은 .streamlit/config.toml (검정 바탕, 주황은 글자/테두리만), 마트 정면 그림은 design.py 의 plotly,
#       움직임 = plotly 애니메이션과 마우스 효과(브라우저 안에서 처리, 서버 계산 없음).
# [로컬에서 실행하는 법] VS Code 터미널에서 (저장소 맨 위 폴더 Cart-To-Chart 에서, 한 줄씩)
#   cd "C:\Users\kjw06\Desktop\EWHA\2학년\2학기\빅데이터시각화\팀플\Project 1\데이터셋\Cart-To-Chart"
#   .\.venv\Scripts\python.exe -m streamlit run project3/streamlit/app.py
#   (처음 한 번만: .\.venv\Scripts\python.exe -m pip install -r project3/streamlit/requirements.txt)
#   브라우저가 열림. 끝내려면 터미널에서 Ctrl + C
#   배포(Streamlit Community Cloud)는 main 에 올라간 코드를 그대로 씀 -> 머지 후 Reboot app
#
# [파일 지도]
#   app.py      페이지 6개 (Entrance, PCA, Data 1, Data 2, Insight, AI). 맨 아래 PAGES 에서 등록
#   design.py   그림 (마트 정면, 카트 캐릭터) - plotly 도형으로 그림
#   shoes.py    PCA 신발 계산 (Shiny 의 pca_helpers.R 와 같은 일)
#   eot.py      Data 1, Insight 토이 계산 (Shiny 의 tab_data1.R, tab_insight.R 와 같은 숫자)
#   ai_text.py  AI 페이지 글 (Shiny 의 tab_ai.R 과 글자 그대로 같게)
#   data/       앱이 읽는 작은 결과 파일 (git 에 올려야 배포 앱에 보임)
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

import shoes                    # PCA 신발 계산과 그래프 (shoes.py)
import ai_text                  # AI 페이지 글 (ai_text.py)
import eot                      # Data 1 / Data 2 / Insight 의 데이터와 그래프 (eot.py)
from why_text import AXES, TERM_KO, WHY, fx_help   # 그래프·수식·용어 한국어 도움말 (why_text.py)
from design import FIXED, barcode, center, cheer_art, door, hero_art, line, sign

st.set_page_config(page_title="Cart To Chart Mart", page_icon=":material/shopping_cart:",
                   layout="wide", initial_sidebar_state=250)   # 숫자 = 왼쪽 바 너비(px)

HERE = Path(__file__).parent       # 이 파일이 있는 폴더
KST = timezone(timedelta(hours=9))  # 영수증 시각은 한국 시간
DASH = "-" * 38

# 장바구니 상품 = 페이지. (키, 상품 이름, 한 줄 설명, 아이콘)
ITEMS = [("Entrance", "Entrance", "Today's receipt and specials", ":material/storefront:"),
         ("PCA", "01  Shoes · PCA", "4,096 pixels become a few numbers.", ":material/footprint:"),
         ("Data 1", "02  Reviews · Data 1", "When and why reviews turn negative after a search spike.", ":material/reviews:"),
         ("Data 2", "03  Searches · Data 2", "Is this search spike truly unusual? 11 years, STL.", ":material/search_insights:"),
         ("Insight", "04  Insight", "Our final insight, and a toy to plan for a spike.", ":material/lightbulb:"),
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
        line("    months of Google Trends", "132"),
        line("    toilet paper 2020 surprise", f"{round(eot.stl_ratio().loc['TOILET_PAPER', 'ratio'])}x"),
        "04  INSIGHT (DATA 1 + DATA 2)",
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
    """Terms 페이지는 ITEMS 에 없어서 방문 기록에 넣지 않음.
    왼쪽 '내 장바구니' = 목차. st.page_link 라 그림 없이 바로 뜬다 (빠름).
    둘러본 상품은 체크 아이콘, 아직 안 본 상품은 카트 담기 아이콘."""
    if current in PAGES and current != "Terms":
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
        # 용어 사전 (장바구니 상품은 아니라서 목록/진행 막대에는 안 셈)
        st.page_link(PAGES["Terms"], label="Terms (glossary)", icon=":material/menu_book:")
        st.caption(f"Items checked: {len(seen)} of {len(ITEMS)}")
        st.progress(len(seen) / len(ITEMS))


def page_header(no, section, title, question):
    """페이지 머리말: 통로 번호 + 제목 + 질문. 가격표(한 줄 결론) 자리를 돌려준다.
    (담당자 이름은 화면에 쓰지 않음, 2026-12-03 지우 요청)"""
    st.badge(f"AISLE {no}  ·  {section}", icon=":material/shopping_cart:", color="orange")
    st.title(title)
    st.markdown(f"##### {question}")
    return st.empty()


def price_tag(slot, answer):
    """가격표 = 회색 상자 + 주황 글자 제목 (주황으로 채우지 않음)."""
    with slot.container(border=True):
        st.markdown(f":orange[:material/sell: **TODAY'S ANSWER**]  \n{answer}")


def footer(current):
    """맨 아래: 이전 통로 / 다음 통로 버튼 -> 순서대로 둘러보기 쉽게."""
    keys = [k for k, *_ in ITEMS]
    i = keys.index(current) if current in keys else None     # Terms 는 통로가 아니라 이전/다음 없음
    st.divider()
    prev_col, mid, next_col = st.columns([2, 3, 2])
    if i is not None and i > 0:
        prev_col.page_link(PAGES[keys[i - 1]], label=f"Back: {ITEMS[i - 1][1]}", icon=":material/arrow_back:")
    if i is not None and i < len(keys) - 1:
        next_col.page_link(PAGES[keys[i + 1]], label=f"Next: {ITEMS[i + 1][1]}", icon=":material/arrow_forward:")
    mid.caption(f"CART TO CHART MART  ·  pages visited {len(st.session_state.visited)} of {len(ITEMS)}  ·  "
                "Ewha Statistical Graphics with Big Data  ·  Fall 2026")
    if mid.button("Replay opening", icon=":material/replay:", type="tertiary"):
        st.session_state.intro_done = False
        st.switch_page(PAGES["Entrance"])


def why_how_what():
    """입구 흐름 3줄: 왜 했나 -> 어떻게 했나 -> 무엇을 얻었나 (2026-12-06 첫 방문자 피드백).
    결론 배너만으로는 연구의 흐름을 잡기 어려워서 배너 바로 아래에 짧게. Shiny tab_home.R 의 wh_row 3줄과 같은 글."""
    rows = [("WHY", "In spring 2020, searches for some home products jumped overnight. "
                    "Does a spike mean trouble for sellers, and when?"),
            ("HOW", "We matched 553,604 Amazon reviews with Google searches and counted negative reviews with our own "
                    "classifier (Data 1). Then we checked 11 years of searches with STL to see how unusual the spike was (Data 2)."),
            ("WHAT WE GOT", "Hobby goods get quality complaints right away; stockpile goods get stock and delivery "
                            "complaints 1-4 months later. So a spike is an early warning, and the Insight page turns it into a plan.")]
    with st.container(border=True):
        for i, (label, text) in enumerate(rows):
            left, right = st.columns([1, 6])
            left.markdown(f":orange[**{label}**]")
            right.markdown(text)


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
    #   1) 배너: 최종 결론 한 문장 + 카트 캐릭터  2) 3칸 카드 (Data 1 -> Data 2 -> Insight, 2026-12-03 지우 요청)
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

    why_how_what()
    st.subheader("How we know, in three steps")
    insight_cards(go=True)          # Insight 페이지 Final insight 와 같은 3칸 (Data 1 -> Data 2 -> Insight)

    st.subheader("Pick an aisle", divider="orange")
    st.caption("Hover a barcode to see the scanner line, then press Scan to walk in.")
    for col, (key, name, text, _) in zip(st.columns(5), ITEMS[1:]):
        with col:
            item_card(key, name, text)
    with st.expander("Today's receipt", icon=":material/receipt_long:"):
        st.code("\n".join(today_receipt()), language=None)
    # 용어 설명은 Terms 페이지로 옮김 (왼쪽 장바구니 아래, 각 페이지 오른쪽 위 링크로도 열림)
    st.page_link(PAGES["Terms"], label="New to PCA, eigenshoes, odds ratios or STL? All terms are on the Terms page",
                 icon=":material/menu_book:")
    footer("Entrance")


# ============================================================
# Terms 용어 사전 (2026-12-06 첫 방문자 피드백: 입구 맨 아래에 있어 찾기 어려움 -> 따로 페이지)
# Shiny R/tab_terms.R 과 같은 글. 글을 고치면 두 앱 같이 고치기
# ============================================================
# PCA 용어 (안서연 작성): 쉬운 설명 -> 그림 -> 수식 1개
#   그림은 Shiny www/terms 의 png 를 복사한 streamlit/terms/*.png
PCA_TERMS = [
    ("PCA (principal component analysis)",
     ["A way to describe data that has many numbers per item with only a few new numbers. PCA finds the direction in which "
      "the items differ the most (PC1), then the next biggest direction at a right angle to it (PC2), and so on.",
      "Keeping only the first few directions keeps most of the differences and drops the rest. In this app every shoe photo "
      "has 4,096 pixel values, and we keep 34 PCs."],
     "pca_axes.png", r"\text{PC}_j = v_{1j} x_1 + v_{2j} x_2 + \dots + v_{4096,j}\, x_{4096}"),
    ("PC / eigenshoe",
     ["A PC is one of those directions. Because our items are photos, a direction is itself a 64 x 64 picture, so we can draw it.",
      "That picture is an eigenshoe. Red pixels and blue pixels move in opposite directions.",
      "Every shoe is the average shoe plus a little of each eigenshoe."],
     "shoe_recipe.png", r"S\, v_j = \lambda_j\, v_j"),
    ("Score vs weight",
     ["Weight (loading): how much one pixel counts in one PC. Each PC has 4,096 weights, one per pixel. The eigenshoe picture shows them.",
      "Score: where one photo sits along one PC. Each photo gets one score per PC, so 34 scores instead of 4,096 pixels.",
      "In short, weights describe the PC, and scores describe the photo."],
     "score_weight.png", r"z_j = \langle x - \bar{x},\, v_j \rangle, \qquad \sum_{k=1}^{4096} v_{kj}^2 = 1"),
    ("Variance explained",
     ["How much of the total difference between items one PC captures, as a share.",
      "PC1 always captures the most. Here PC1 alone captures 30% and the first 34 PCs capture 82%."],
     None, r"\frac{\lambda_j}{\sum_k \lambda_k}"),
    ("Reconstruction and K",
     ["Reconstruction: rebuilding a photo from only its first K scores.",
      "K is how many PCs we keep. Small K gives a blurry outline, larger K adds detail but also noise.",
      "We use K = 34 because it gave the best shoe-type accuracy in leave-one-out tests."],
     "k_rebuild.png", r"\hat{x} = \bar{x} + \sum_{j=1}^{K} z_j\, v_j"),
]


# Data 1 용어 (리뷰 분석). Data 1 페이지 Our analysis 아래 d1_terms() 도 이 목록을 씀
D1_TERMS = [
    ("Negative review",
     ["A review that our classifier judges as likely to be a 1-2 star review, using only its words.",
      "It learned which words go with low stars from 2018 reviews, where the star rating gives the answer.",
      "If the chance is above 50%, we count the review as negative."], None, None),
    ("Search spike (z)",
     ["How unusual a week's search interest was: the number of standard deviations above the same weeks of earlier "
      "years. Larger z = bigger surprise jump. The spike = the 4 weeks around each product's biggest z in spring 2020."],
     None, None),
    ("TF-IDF",
     ["A way to turn text into numbers. A word gets a high score in a review when it appears often in that review but "
      "rarely in other reviews, so common words like 'the' count for little."], None, None),
    ("F1",
     ["A single accuracy score for finding negative reviews. It balances two questions: of the reviews we flagged, how "
      "many were really negative, and of the really negative ones, how many we found. 0 = useless, 1 = perfect."], None, None),
    ("AUC",
     ["Pick one negative and one positive review at random. AUC is the chance that the model gives the negative one the "
      "higher score. 0.5 = coin flip, 1 = always right."], None, None),
    ("Odds ratio",
     ["Odds compare negative reviews to the rest: 25 negative out of 100 gives odds 25 / 75 = 0.33.",
      "The odds ratio divides the odds after by the odds before. 1 means no change, above 1 means more negative.",
      "In our regression the 'before' is the same weeks one year earlier, and the change in blankets and cups is "
      "subtracted out."], "odds_ratio.png", None),
    ("Holm correction",
     ["We ran 24 tests at once (6 products x 4 periods), so a few small p-values could appear by luck. Holm makes the "
      "cut-off stricter depending on how many tests we ran (see Data 1, step 4, for a worked table)."], None, None),
]
# Data 2 용어 (10년 검색량 STL, 4개 지표)
D2_TERMS = [
    ("Google Trends index",
     ["Google's search interest for a word, scaled 0-100 within the chosen period (100 = the busiest week). It is a "
      "relative index, not a count of searches. We average the weekly values into months."], None, None),
    ("STL (trend + season + remainder)",
     ["STL = Seasonal-Trend decomposition using Loess. It splits each search series into three parts:",
      "Trend = the slow change over years. Season = the pattern that repeats every 12 months (e.g. blankets every "
      "winter). Remainder = what is left, the surprise.",
      "Loess draws a smooth curve by fitting many small local lines."],
     None, r"\text{searches}_t = \text{trend}_t + \text{season}_t + \text{remainder}_t"),
    ("Intensity (x)",
     ["The biggest remainder in March-June 2020 divided by the biggest remainder in any non-2020 month. Above 1 means "
      "spring 2020 was a bigger surprise than anything else in 11 years."], None, None),
    ("Months above usual range",
     ["How many months of 2020 had a remainder above the 95th percentile of non-2020 remainders (0-12). The months need "
      "not be in a row."], None, None),
    ("Seasonality (RMS)",
     ["Root mean square of the seasonal part in non-2020 months: the square root of the mean squared seasonal values. "
      "Larger = bigger yearly ups and downs."], None, None),
    ("Differencing",
     ["This month minus last month. It removes the slow trend but keeps the season, which is why we use STL to see the "
      "surprise on its own."], None, None),
]
TERM_PARTS = {"PCA": ("PCA · shoe photos", PCA_TERMS), "Data 1": ("Data 1 · Amazon reviews", D1_TERMS),
              "Data 2": ("Data 2 · 11 years of Google searches", D2_TERMS)}


def show_terms(terms):
    """용어 목록 -> 접었다 펴는 칸 (쉬운 설명 -> 그림 -> 수식)."""
    for name, lines, img, formula in terms:
        with st.expander(name):
            if name in TERM_KO:   # ? 에 마우스를 올리면 한국어 설명
                st.caption("Short meaning", help=TERM_KO[name])
            for line in lines:
                st.markdown(line)
            if img:
                st.image(str(Path(__file__).parent / "terms" / img), width="stretch")
            if formula:
                st.latex(formula, help=fx_help(formula))


def terms_link(part):
    """페이지 오른쪽 위 작은 링크: 누르면 Terms 페이지의 그 파트를 연다."""
    _, right = st.columns([3, 1])
    if right.button("New word? See Terms", icon=":material/menu_book:", type="tertiary", key=f"terms_{part}"):
        st.session_state.terms_part = part
        st.switch_page(PAGES["Terms"])


def page_terms():
    cart_nav("Terms")
    st.badge("TERMS", icon=":material/menu_book:", color="orange")
    st.title("Terms")
    st.markdown("##### New words on this site, in plain English.")
    st.caption("Pick a part, then click a word to open it. Each one has a short meaning, and some have a picture and a formula.")
    part = st.pills("Part", list(TERM_PARTS), key="terms_part", label_visibility="collapsed") or "PCA"
    title, terms = TERM_PARTS[part]
    st.subheader(title, divider="orange")
    show_terms(terms)
    footer("Terms")


# ============================================================
# 01 PCA  (정세은: Shoe Search 심화 / 안서연: Explain PCA 설명 / 김지우: Our Shoes)
# Shiny 의 PCA 메뉴(Shoe Search, Explain PCA, Our Shoes)와 같은 내용. 계산은 shoes.py
# ============================================================
# 7, 8단계 = 안서연 PR #76 (Shiny tab_explain.R 7, 8단계와 같은 글과 숫자)
EX_STEPS = ["1. Average", "2. Score map", "3. Eigenshoes", "4. Scores", "5. Rebuild", "6. Why K = 34?",
            "7. 75.5% is not good enough!", "8. Rotated shoes"]


def why_tip(title):
    """그래프 위 작은 'Why this chart?' 글자. 옆 ? 에 마우스를 올리면 왜 이 그래프인지 한 줄 (why_text.py, Shiny chart_why.R 과 같은 글).
    2026-12-06 TA 조언: AI 가 추천한 시각화라도 왜 이 방법이어야 하는지 우리가 설명할 수 있어야 함."""
    st.caption("Why this chart?", help=WHY[title])
    axes_note(title)


def why_head(title):
    """화면에 제목이 없던 그래프: 굵은 제목 + ? 도움말(한국어 4칸) + 축 한 줄."""
    st.markdown(f"**{title}**", help=WHY[title])
    axes_note(title)


def axes_note(title):
    """그래프 위 작은 한 줄: x, y 축이 무엇인지 + 지표면 계산식 (why_text.py AXES, Shiny chart_axes 와 같은 글)."""
    st.caption(f":gray[{AXES[title]}]")


def shoe_fig(v, title="", h=230, signed=False, key=None, why=None):
    """사진 한 장. 제목은 그림 밖 글자로 (긴 제목이 잘리지 않고 줄바꿈되게).
    why = 도움말 제목 (화면 제목에 사진 이름 등이 붙어 WHY 키와 다를 때)."""
    if title:
        st.markdown(f"**{title}**")
        why = why or (title if title in WHY else None)
        if why:                     # 제목 아래 'Why this chart?' + 축 설명
            why_tip(why)
    st.plotly_chart(shoes.shoe(v, "", h, signed), config=FIXED, key=key)


def page_pca():
    cart_nav("PCA")
    terms_link("PCA")      # 설명을 읽다가 바로 용어 사전으로
    tag = page_header("01", "SHOES · PCA", "Shoes", "Can 34 numbers describe a shoe photo and find look-alikes?")
    acc = shoes.kacc(shoes.BEST_K)
    price_tag(tag, f"yes. Each 64 x 64 photo (4,096 pixels) becomes **34 PC scores**, and the 5 closest shoes guess the "
                   f"category right **{100 * acc:.1f}%** of the time (leave-one-out on 2,000 catalogue shoes).")
    search, explain, ours = st.tabs(["Shoe Search", "Explain PCA", "Our Shoes"])
    with search:
        pca_search()
    with explain:
        pca_explain()
    with ours:
        pca_ours()
    footer("PCA")


def pca_search():
    d = shoes.load()
    st.markdown("##### Can 34 PCA scores find shoes that look like a chosen photo, and guess its category?")
    # form: Search 를 눌렀을 때만 다시 계산 (Shiny 의 eventReactive 와 같은 역할)
    # Photo source 는 form 밖: 고르는 즉시 화면이 바뀌어 고른 쪽 칸만 보임 (form 안 선택은 Search 전까지 반영 안 됨)
    src = st.radio("Photo source", ["Catalogue", "Upload"], horizontal=True, key="pca_src",
                   help="Catalogue searches exclude the selected shoe itself. Upload: one shoe on a plain background (JPG/PNG).")
    with st.form("search_form"):
        a, b, c, e = st.columns([3, 4, 3, 2], vertical_alignment="bottom")
        cat_id, up = 1, None
        if src == "Catalogue":
            cat_id = a.number_input("Catalogue id", 1, 2000, 1)
        else:
            up = a.file_uploader("Upload a shoe photo", type=["jpg", "jpeg", "png"])
        K = b.slider("Number of PCs (K)", 1, 100, shoes.BEST_K,
                     help="Each photo (4,096 pixels) is summarised by its first K PC scores. K = 34 gave the best leave-one-out accuracy.")
        method = c.selectbox("Distance", ["euclidean", "cosine"], format_func=str.title,
                             help="Euclidean = straight-line distance between score vectors. Cosine = 1 - cosine similarity (compares direction only).")
        go_ = e.form_submit_button("Search", icon=":material/search:", width="stretch")
    if go_ or "pca_sel" not in st.session_state:
        if src == "Upload" and up is None:
            st.warning("Upload a photo first, or pick Catalogue.", icon=":material/upload:")
        elif src == "Upload":
            st.session_state.pca_sel = dict(x=shoes.prepare_upload(up), exclude=None, truth=None, label="Uploaded photo",
                                            K=K, method=method)
        else:
            i = int(cat_id) - 1
            st.session_state.pca_sel = dict(x=d["photos"][i].astype(float), exclude=i, truth=d["cat"][i],
                                            label=f"Catalogue id {i + 1}", K=K, method=method)
    sel = st.session_state.pca_sel
    m = shoes.find_matches(sel["x"], sel["K"], exclude=sel["exclude"], method=sel["method"])
    pred = shoes.predict(m)

    res, expl, accu = st.tabs(["Search results", "PC score explanation", "Accuracy comparison"])
    with res:
        ok = sel["truth"] is not None and pred == sel["truth"]
        note = ("Correctness: unknown (no reference category)." if sel["truth"] is None
                else f"Actual category: {sel['truth']} · {'Correct' if ok else 'Incorrect'}")
        strip("Predicted category", pred, note, f"Best match: catalogue id {m['Id'].iloc[0]} · K = {sel['K']}", good=ok)
        a, b, c = st.columns(3)
        with a.container(border=True):
            shoe_fig(sel["x"], f"Selected photo · {sel['label']}", key="s_sel", why="Selected photo")
        with b.container(border=True):
            shoe_fig(d["photos"][m["Id"].iloc[0] - 1], "Best match", key="s_best")
        with c.container(border=True):
            shoe_fig(shoes.reconstruct(sel["x"], sel["K"]), f"Rebuilt photo (first {sel['K']} PCs)", key="s_reb", why="Rebuilt photo")
        with st.container(border=True):
            why_head("Top 5 closest shoes")
            ph, tb = st.tabs(["Photos", "Table"])
            with ph:
                st.plotly_chart(shoes.grid([d["photos"][i - 1] for i in m["Id"]],
                                           [f"{r.Rank}. {r.Category}" for r in m.itertuples()], 5, 220,
                                           bottom=[f"id {r.Id} · {r.Distance:.2f}" for r in m.itertuples()]),
                                config=FIXED, key="s_top5")
            with tb:
                st.caption("Distance = " + ("straight-line distance between score vectors." if sel["method"] == "euclidean"
                                            else "1 - cosine similarity of score vectors."))
                st.dataframe(m.round({"Distance": 3}), hide_index=True, width="stretch")
        st.caption("Prediction uses the most frequent category in the top 5. Ties use the nearest shoe among tied categories.")

    with expl:
        a, b = st.columns([3, 9])
        j = a.number_input("Principal component", 1, sel["K"], 1,
                           help="Which PC to explain (1 = PC1). Uses the photo chosen above.") - 1
        con = shoes.contributions(sel["x"], j)
        a.metric(f"PC{j + 1} score", f"{con.sum():.1f}")
        with b:
            p1, p2 = st.columns(2)
            with p1.container(border=True):
                shoe_fig(sel["x"], "Selected photo", 260, key="s_ex_photo")
            with p2.container(border=True):
                shoe_fig(con, "Pixel contributions (blue = negative, red = positive)", 260, signed=True, key="s_ex_con",
                         why="Pixel contributions")
        st.caption("Pixel contribution = (pixel intensity - catalogue mean) x PC weight. "
                   "The sum of all contributions is the PC score.")

    with accu:
        # Shiny 는 Self-check 사진으로 비교. Streamlit 에는 Self-check 사진이 없어서 카탈로그 자기 제외 정확도로 비교
        st.caption("The same comparison on the 2,000 catalogue photos: each shoe is searched against the other 1,999 "
                   "(leave-one-out). The Shiny app also runs it on our labelled Self-check photos.")
        a = d["kacc"]
        t = a[a["K"].isin([5, 10, 20, 34, 50])].copy()
        t = t.assign(Distance=t["method"].str.title(), **{"Top-5 majority": (100 * t["majority"]).round(1),
                                                           "Best match only": (100 * t["nearest"]).round(1)})
        best = t.loc[t["Top-5 majority"].idxmax()]
        strip("Best setting", f"K = {best['K']} · {best['Distance']} · top-5 majority",
              f"{best['Top-5 majority']}% of catalogue shoes get the right category.", good=True)
        st.dataframe(t[["K", "Distance", "Top-5 majority", "Best match only"]].rename(
            columns={"Top-5 majority": "Top-5 majority (%)", "Best match only": "Best match only (%)"}),
            hide_index=True, width="stretch")


def math(*parts):
    """수식은 접어 둠 (Shiny explain_math 와 같음). 문자열은 글, r'$$...$$' 는 st.latex."""
    with st.expander("The math", icon=":material/function:"):
        for p in parts:
            if p.startswith("$$"):
                st.latex(p.strip("$"), help=fx_help(p))   # ? = 이 수식이 무슨 뜻인지 한국어 한 줄
            else:
                st.markdown(p)


def note(shows, means=None):
    st.caption(f"**What does this graph show?** {shows}" + (f"  \n**What we see:** {means}" if means else ""))


PC_MEANING = [
    "PC1 is mostly about how dark and filled the shoe is. A high PC1 means a dark, low, wide shoe such as a slipper or loafer; a low PC1 means a light, thin shoe such as a white tall boot. Its scores follow overall brightness very closely (correlation -0.94), so PC1 is as much about colour as about shape. This is why bright shoes are sometimes mistaken for slippers.",
    "PC2 is about height. A high PC2 means the shoe covers the ankle or stands on a high heel (ankle boots, wedges, heeled sandals); a low PC2 means a flat, long shoe (ballet flats, moccasins, slides). Boots have the highest average PC2 and slippers the lowest.",
    "PC3 separates long, low shoes with a dark sole and toe (sneaker-like, high PC3) from shoes whose upper rises at the ankle (low PC3). Shoes score highest on average, boots lowest.",
] + ["PC4 to PC6 capture smaller, local details, such as whether the heel area is open or the top of the foot is covered. They explain only a few percent each and do not match one simple feature, so we do not give them a single name."] * 3
END_MEANING = {
    0: ("Low PC1 (top row): light, thin shoes, mostly white tall boots.",
        "High PC1 (bottom row): dark, low, wide shoes, mostly slippers.", "PC1 reacts to brightness as much as to shape."),
    1: ("Low PC2 (top row): flat, long shoes such as ballet flats and moccasins.",
        "High PC2 (bottom row): shoes that cover the ankle or stand on a high heel, such as ankle boots and wedges.", None)}


def pca_explain():
    d = shoes.load()
    if "pca_sel" not in st.session_state:
        st.session_state.pca_sel = dict(x=d["photos"][0].astype(float), exclude=0, truth=d["cat"][0],
                                        label="Catalogue id 1", K=shoes.BEST_K, method="euclidean")
    sel = st.session_state.pca_sel
    x, K = sel["x"], sel["K"]
    st.markdown("##### For the photo chosen in Shoe Search, how does PCA turn 4,096 pixels into a few scores and find the match?")
    st.caption(f"Using: {sel['label']}, K = {K} (change them in Shoe Search).")
    if "ex_step" not in st.session_state:
        st.session_state.ex_step = EX_STEPS[0]

    def move(k):
        i = EX_STEPS.index(st.session_state.ex_step or EX_STEPS[0])
        st.session_state.ex_step = EX_STEPS[min(max(i + k, 0), len(EX_STEPS) - 1)]

    step = st.pills("Step", EX_STEPS, key="ex_step", label_visibility="collapsed",
                    format_func=lambda s: s.replace(". ", "\\. ", 1)) or EX_STEPS[0]
    pct = 100 * d["var"]

    if step == EX_STEPS[0]:
        st.markdown("PCA starts from the average shoe, which is the pixel-by-pixel mean of all 2,000 catalogue photos. "
                    "Everything after this works on how a photo differs from this average.")
        math("Each photo is a row of 4,096 pixel values $x_i = (x_{i1}, \\dots, x_{i,4096})$, each between 0 (black) and 255 (white). "
             "The average shoe is the mean of each pixel over the $n = 2{,}000$ catalogue photos:",
             r"$$\bar{x} = \frac{1}{n} \sum_{i=1}^{n} x_i$$",
             "Centering, the first step of PCA, subtracts this average from every photo:",
             r"$$\tilde{x}_i = x_i - \bar{x}$$",
             "We do not divide by each pixel's standard deviation, because every pixel already has the same unit (0 to 255).")
        a, b = st.columns([4, 8])
        with a.container(border=True, height="stretch"):
            shoe_fig(d["mean"], "Average shoe", 240, key="ex_mean")
            note("Each pixel is the mean brightness of that pixel over the 2,000 catalogue photos (dark = most shoes cover this pixel).",
                 "The darkest part is the sole and the lower body, where almost every shoe has something. The faint shape rising at the back "
                 "comes from boots only, and the outline is blurry because all four categories are averaged together. No real shoe looks like this.")
        with b.container(border=True, height="stretch"):
            p1, p2 = st.columns(2)
            with p1:
                shoe_fig(x, "My photo", 240, key="ex_me")
            with p2:
                why_tip('My photo minus the average')
                st.plotly_chart(shoes.shoe(x - d["mean"], "My photo minus the average", 240, signed=True), config=FIXED, key="ex_diff")
            note("Red pixels are brighter than the average shoe, blue pixels are darker, white pixels are the same.",
                 "Large coloured areas mean this photo is far from a typical shoe. They usually appear around the ankle (taller or lower "
                 "than average) and over the whole body (darker or lighter than average). These are the two differences PC1 and PC2 pick up next.")

    elif step == EX_STEPS[1]:
        st.markdown(f"Every catalogue shoe placed by its first two scores. PC1 and PC2 together explain {pct[0] + pct[1]:.0f}% of the "
                    "difference between shoes, so shoes that look alike tend to land close to each other.")
        with st.container(border=True):
            st.markdown("**What is a PC score?** A PC score is a coordinate. Drop a perpendicular line from the photo onto each PC axis, "
                        "and the point where it lands is the score on that PC. Far out on the axis means the photo differs from the average "
                        "shoe strongly in the way that PC describes; a negative score means it differs the opposite way.")
            why_head("What is a PC score? (2-pixel toy)")
            st.plotly_chart(shoes.score_toy(), config=FIXED, key="ex_toy")
            note("A toy example with only 2 pixels, already centered. Grey dots are other photos, and PC1 points the way they spread out most. "
                 "Left: the photo is projected at right angles onto the PC1 and PC2 axes. Right: the same photo drawn on the PC axes at its two scores.",
                 "PCA does not move the photos; it only turns the axes we read them on. The map below is the right-hand picture for all 2,000 shoes.")
        math("The score of shoe $i$ on PC $j$ is the inner product of the centered photo and the $j$-th eigenvector $v_j$:",
             r"$$z_{ij} = \langle \tilde{x}_i, v_j \rangle = \sum_{k=1}^{4096} (x_{ik} - \bar{x}_k)\, v_{kj}$$",
             "For all shoes and all PCs at once, with $V = (v_1, v_2, \\dots)$:", r"$$Z = \tilde{X} V$$")
        with st.container(border=True):
            why_tip('Catalogue on PC1 and PC2')
            st.plotly_chart(shoes.score_map(shoes.get_scores(x, 2)), config=FIXED, key="ex_map")
            note("One dot is one catalogue shoe, coloured by category; the gold circle is the photo chosen in Shoe Search.",
                 "Boots stand apart most clearly. They fill the upper part of the map (92% of boots have PC2 above 0), while sandals, shoes "
                 "and slippers overlap in the lower part. Slippers and shoes lean to the right (high PC1), boots to the left.")
        with st.container(border=True):
            st.markdown("**What do the ends of PC1 and PC2 look like?**")
            pc = st.pills("PC", ["PC1", "PC2"], default="PC1", label_visibility="collapsed") or "PC1"
            j = int(pc[-1]) - 1
            why_tip('What do the ends of PC1 and PC2 look like?')
            st.plotly_chart(shoes.ends(j), config=FIXED, key="ex_ends")
            lo, hi, extra = END_MEANING[j]
            st.markdown(f"- {lo}\n- {hi}" + (f"\n\n{extra}" if extra else ""))
            note("The 5 catalogue shoes with the lowest score (top row) and the highest score (bottom row). The number under each photo is its score.")
        with st.container(border=True):
            st.markdown(":orange[**Putting the two together, why do boots stand apart?**]  \n"
                        "The highest-PC2 shoes are ankle boots and wedges, shoes whose upper rises above the ankle. Boots are the only category "
                        "that almost always does this, so almost all of them get a high PC2 and move up on the map. Of the 200 shoes with the "
                        "highest PC2, 158 are boots; of the 200 with the lowest, none are boots. Sandals, shoes and slippers are all low and flat "
                        "and differ in smaller details, so they overlap. Telling them apart needs more PCs, which is why Shoe Search uses K = 34 instead of 2.")

    elif step == EX_STEPS[2]:
        st.markdown("**What is an eigenshoe? An eigenshoe is an eigenvector of the catalogue photos, drawn as a picture.**  \n"
                    "An eigenvector is a list of 4,096 numbers, one per pixel, that points in a direction in which shoe photos differ the most. "
                    "Put back into a 64 x 64 grid it becomes a picture, the eigenshoe. When a photo's score on a PC is high, the eigenshoe's red "
                    "pixels get brighter and its blue pixels get darker.")
        math("PCA looks at the covariance matrix of the centered photos:", r"$$S = \frac{1}{n-1} \tilde{X}^{\top} \tilde{X}$$",
             "The eigenvectors $v_j$ of $S$ are the eigenshoes, and the eigenvalues $\\lambda_j$ say how much the scores vary along them:",
             r"$$S\, v_j = \lambda_j v_j, \qquad \lVert v_j \rVert = 1$$",
             "The % next to each PC is its share of the total variance:", r"$$\text{explained}_j = \frac{\lambda_j}{\sum_k \lambda_k}$$")
        with st.container(border=True):
            why_tip('The first six eigenshoes')
            st.plotly_chart(shoes.eigen6(), config=FIXED, key="ex_eig")
            note("Each picture is one eigenvector. Red = positive loading, blue = negative, white = close to 0.",
                 "PC1 is almost one colour over the whole shoe, so it changes the whole shoe at once. PC2 has opposite colours at the ankle "
                 "and at the toe and heel, so it trades height against length. From PC3 on the colours break into smaller patches.")
        with st.container(border=True):
            st.markdown("**What does one PC change?**")
            j = int((st.selectbox("Pick a PC", [f"PC{i}" for i in range(1, 7)], key="ex_pc")[2:])) - 1
            why_tip('What does one PC change?')
            st.plotly_chart(shoes.pc_change(j), config=FIXED, key="ex_change")
            st.markdown(f"PC{j + 1} ({pct[j]:.1f}%): {PC_MEANING[j]}")
            note("The average shoe with this eigenshoe subtracted (left) or added (right), at 2 standard deviations of the catalogue's scores.")
        bs = shoes.brightness_stats()
        a, b = st.columns(2)
        with a.container(border=True, height="stretch"):
            why_tip('Is PC1 just brightness?')
            st.plotly_chart(shoes.bright_chart(), config=FIXED, key="ex_bright")
            w = bs["within"]
            note("Each dot is one catalogue photo: its brightness against its PC1 score. The line is the straight-line fit.",
                 f"PC1 follows brightness very closely (r = {bs['r']:.2f}, 95% CI {bs['lo']:.2f} to {bs['hi']:.2f}), and inside every "
                 f"category too (r = {min(w):.2f} to {max(w):.2f}). But as a direction PC1 only partly overlaps pure brightness "
                 f"(cosine similarity {bs['cos_b']:.2f}): it ignores the white background and puts its weight on the shoe body. "
                 "At the same brightness, a thin tall boot gets a lower PC1 than a low wide shoe.")
        with b.container(border=True, height="stretch"):
            why_tip('Which PC follows brightness?')
            st.plotly_chart(shoes.bright_pcs_chart(), config=FIXED, key="ex_bpcs")
            note("Size of the correlation |r| between photo brightness and each PC's scores, with 95% CI.",
                 "PC1 has by far the largest correlation; the intervals do not overlap, so brightness is collected almost entirely on PC1.")
        with st.container(border=True):
            why_tip('How much each PC explains')
            st.plotly_chart(shoes.scree(), config=FIXED, key="ex_scree")
            note("Bars = % of the shoe-to-shoe difference each PC explains; line = running total.",
                 f"PC1 alone explains {pct[0]:.1f}% and PC1 + PC2 {pct[0] + pct[1]:.0f}%. The first 34 PCs explain "
                 f"{pct[:34].sum():.0f}% and all 100 stored PCs {pct.sum():.0f}%.")

    elif step == EX_STEPS[3]:
        st.markdown("A score says how much of each eigenshoe is in this photo. These K numbers replace the 4,096 pixels and are what "
                    "Shoe Search compares to find the closest shoes.")
        math(r"$$z_j = \langle x - \bar{x}, v_j \rangle, \quad j = 1, \dots, K$$",
             "Shoe Search then measures distance with these $K$ numbers instead of 4,096 pixels:",
             r"$$d(x, x_i) = \lVert z - z_i \rVert = \sqrt{\sum_{j=1}^{K} (z_j - z_{ij})^2}$$")
        with st.container(border=True):
            why_tip('My photo as K scores')
            st.plotly_chart(shoes.score_bars(x, K), config=FIXED, key="ex_scores")
            note("One bar per PC. Red = positive score, blue = negative score.",
                 "The first few bars are usually the longest, because the first PCs carry the biggest differences between shoes. "
                 "Two photos with similar bars are what Shoe Search calls look-alikes.")

    elif step == EX_STEPS[4]:
        st.markdown("Reconstruction rebuilds a photo as the average shoe plus score x eigenshoe, using only the first K PCs. "
                    "More PCs give a closer copy of the original.")
        math(r"$$\hat{x}^{(K)} = \bar{x} + \sum_{j=1}^{K} z_j\, v_j$$",
             "The % under each picture is the share of variance kept by the first $K$ PCs:",
             r"$$\frac{\lambda_1 + \dots + \lambda_K}{\sum_k \lambda_k}$$")
        with st.container(border=True):
            why_tip('Rebuilding my photo from K PCs')
            st.plotly_chart(shoes.rebuild(x, K), config=FIXED, key="ex_rebuild")
            note("Left is the original; the others are rebuilt from the first K PCs. Star = K chosen in Shoe Search.",
                 "Already with 5 PCs the blurry outline usually shows what kind of shoe it is. Going to 34 PCs sharpens the edges. "
                 "Even 100 PCs miss fine texture such as laces, but those details are not needed to find the category.")

    elif step == EX_STEPS[5]:
        st.markdown("We searched every catalogue shoe against the other 1,999 (leaving itself out) and counted how often the predicted "
                    "category was right, for each K. Too few PCs miss shape details; too many add pixel noise to the distance.")
        math(r"$$\text{Acc}(K) = \frac{1}{n} \sum_{i=1}^{n} \mathbf{1}\big[\hat{y}_i^{(K)} = y_i\big], \qquad K^{*} = \arg\max_K \text{Acc}(K) = 34$$")
        a = shoes.kacc(K)
        if a is not None:
            st.markdown(f"## :orange[{100 * a:.1f}%]")
            st.markdown(f"With K = {K}, Euclidean distance + top-5 majority was right for {100 * a:.1f}% of the 2,000 catalogue shoes.")
        with st.container(border=True):
            why_tip('Overall accuracy by K')
            st.plotly_chart(shoes.kacc_chart(K), config=FIXED, key="ex_kacc")
            note("Each line is one way of searching (distance x prediction rule). Gold line = K chosen in Shoe Search, dashed = best K.",
                 "With 1 PC the search is right only about 30% of the time. Accuracy climbs to about 69% at K = 10 and peaks at 75.5% at K = 34, "
                 "then drops slightly. Cosine distance gives almost the same curve, so the number of PCs matters much more than the distance.")
        with st.container(border=True):
            why_tip('Accuracy by K for each category')
            st.plotly_chart(shoes.catacc_chart(K), config=FIXED, key="ex_cat")
            note("The same search, with accuracy counted separately for the 500 photos of each category.",
                 "Boots jump from 41% to 81% with only 2 PCs (PC2 = does the shoe rise above the ankle?). The other three need many more PCs; "
                 "sandals are best at K = 18 and fall at K = 100, while slippers keep improving. K = 34 is the best balance across categories.")

    elif step == EX_STEPS[6]:
        # 7. 거리 방식의 한계 + PC score 로 학습한 모델 비교 (build/build_model_compare.R 로 미리 계산)
        st.markdown("**Can we beat 75.5% with the same 34 scores? Yes, by letting a model learn which scores matter.**  \n"
                    "Shoe Search finds the 5 closest shoes by Euclidean distance, which adds up the differences on every PC with the "
                    "same weight. It never learns which PCs tell the categories apart. Below we first show where this goes wrong, "
                    "then feed the scores into trained models and compare them fairly.")
        math("With scores $z_i$, the expected squared distance between two random catalogue shoes splits over the PCs. "
             "Each PC takes a share equal to its variance $\\lambda_j$, whatever it says about the category.",
             r"$$\mathbb{E}\,\lVert z_a - z_b \rVert^2 = 2 \sum_{j=1}^{K} \lambda_j, \qquad \text{share of PC } j = \frac{\lambda_j}{\sum_{k=1}^{K} \lambda_k}$$",
             "How much a PC knows about the category is measured by $\\eta^2$, the share of its score variance explained "
             "by the category means $\\bar{z}_{cj}$ (the $R^2$ of a one-way ANOVA).",
             r"$$\eta_j^2 = \frac{\sum_{c} n_c (\bar{z}_{cj} - \bar{z}_{j})^2}{\sum_{i} (z_{ij} - \bar{z}_{j})^2}$$",
             "The neural network (MLP) learns its own weights. Each of 32 hidden units mixes the $K$ standardised scores, "
             "bends the result with a sigmoid $\\sigma$, and the output layer turns the 32 values into probabilities for the 4 categories.",
             r"$$h = \sigma(W_1 z + b_1), \qquad P(\text{category} = c \mid z) = \operatorname{softmax}(W_2 h + b_2)_c$$",
             "All models are compared by 5-fold cross-validation. The photos are split into 5 groups with 100 of each category. "
             "Each group is predicted once by a model trained on the other 4 groups, and the PCA itself is also recomputed from "
             "those 4 groups so the test photos never shape the PCs.")
        t_dist, t_model, t_cat = shoes.model_texts()
        with st.container(border=True):
            st.markdown("**Where does the distance look?**")
            why_tip('Where does the distance look?')
            st.plotly_chart(shoes.dist_share_chart(), config=FIXED, key="ex_dist")
            note("For PC1 to PC10, the grey bar is the share of the Euclidean distance (K = 34) that comes from that PC, "
                 "and the orange bar is how much of that PC is explained by the category (eta squared).", t_dist)
        with st.container(border=True):
            st.markdown("**Distance vs trained models**")
            why_tip('Distance vs trained models')
            st.plotly_chart(shoes.model_cv_chart(), config=FIXED, key="ex_model")
            note("Each line is one way of predicting the category from the first K scores, measured by 5-fold cross-validation. "
                 "The error bars show plus and minus one standard deviation over the 5 folds.", t_model)
        with st.container(border=True):
            st.markdown("**Which categories gain?**")
            why_tip('Which categories gain?')
            st.plotly_chart(shoes.model_cat_chart(), config=FIXED, key="ex_mcat")
            note("Accuracy for each category at K = 34, for the current search (kNN-5) and the neural network (MLP).", t_cat)
        with st.container(border=True):
            st.markdown(":orange[**What this means**]")
            st.markdown("The gain does not come from using a model as such. LDA and logistic regression draw straight boundaries "
                        "between the categories and do worse than the current search, so the categories are not separated by straight "
                        "lines in PC space. The neural network wins because it does two things at once. It learns how much each PC "
                        "matters, and it draws curved boundaries.")
            st.markdown("Keep the size of the gain in mind. It is about 3 to 4 points overall, while the folds differ by 1 to 2 points. "
                        "The network settings were fixed once and not tuned. Cross-validated accuracy for the current search is lower "
                        "than the 75.5% in Step 6 because each model sees only 1,600 training photos and its own PCA.")

    else:
        # 8. 회전된 신발 (정확도는 build/build_rotation.R 로 미리 계산, 예시 그림은 여기서 바로 계산)
        st.markdown("**What if the photo is tilted? PCA on raw pixels breaks down, but lining the shoe up first fixes it.**  \n"
                    "Every catalogue photo shows a shoe standing upright, side on. PCA compares pixels at fixed positions, so a "
                    "tilted shoe puts its dark pixels in places no catalogue shoe uses. Here we rotate photos on purpose, see how "
                    "far accuracy falls, and try a fix that keeps PCA.")
        with st.container(border=True):
            st.markdown("**Rotate, then line up**")
            why_tip('Rotate, then line up')
            st.plotly_chart(shoes.rot_examples(x), config=FIXED, key="ex_rot_ex")
            note("Top row: the photo chosen in Shoe Search rotated by each angle. Bottom row: the same photo after lining it up "
                 "(long axis made horizontal, sole at the bottom, then resized to the same box).",
                 "Whatever the angle, the lined-up photos look almost the same. That is why a search on lined-up photos does not "
                 "care how the photo was tilted.")
        math("The long axis is found with a small PCA on the positions of the shoe's pixels. Each pixel at column $x$ and row $y$ "
             "gets a weight $w = 255 - \\text{pixel value}$, so dark shoe pixels count and the white background does not (weights "
             "below 30 are set to 0). With the weighted centre $(\\bar{x}, \\bar{y})$,",
             r"$$C = \frac{1}{\sum w} \begin{pmatrix} \sum w (x - \bar{x})^2 & \sum w (x - \bar{x})(y - \bar{y}) \\ \sum w (x - \bar{x})(y - \bar{y}) & \sum w (y - \bar{y})^2 \end{pmatrix}$$",
             "The first eigenvector $e = (e_x, e_y)$ of $C$ is the direction in which the pixels spread most, from toe to heel. "
             "The photo is rotated by $-\\theta$, with",
             r"$$\theta = \operatorname{atan2}(e_y, e_x)$$",
             "An eigenvector has no fixed sign, so the shoe may end up upside down. The photo is turned a further 180 degrees if "
             "its upper half is heavier than its lower half, because the sole is the darkest part.")
        t_acc, t_refit = shoes.rot_texts()
        with st.container(border=True):
            st.markdown("**Accuracy by rotation angle**")
            why_tip('Accuracy by rotation angle')
            st.plotly_chart(shoes.rot_acc_chart(), config=FIXED, key="ex_rot_acc")
            note("600 catalogue photos were rotated by each angle and searched against the catalogue (K = 34, Euclidean, "
                 "top-5 majority, leaving the photo itself out). The dotted line is guessing among 4 categories (25%).", t_acc)
        with st.container(border=True):
            st.markdown("**Do we need a new PCA after lining up?**")
            why_tip('Do we need a new PCA after lining up?')
            st.plotly_chart(shoes.rot_refit_chart(), config=FIXED, key="ex_rot_refit")
            note("Both bars line up the catalogue and the rotated photos in the same way. Orange recomputes the PCA from the "
                 "lined-up catalogue; grey keeps the original average shoe and eigenshoes.", t_refit)
        with st.container(border=True):
            st.markdown(":orange[**Limits of lining up**]")
            st.markdown("- Upright photos lose a little (about 2 points at 0 degrees). Standing upright and size were clues too. "
                        "A tall boot is taller than it is long, and lining up lays it down and resizes it like every other shoe.\n"
                        "- Round shoes have no clear long axis, so a small change in the photo can swing the angle a lot.\n"
                        "- The rule that the sole is the darker half can fail, for example for a shoe with a thin, light sole, "
                        "and then the shoe is lined up upside down.\n"
                        "- Rotation never mirrors a photo, so a shoe whose toe points the other way than the catalogue's is not handled.")

    # 첫 단계엔 Previous, 마지막 단계엔 Next step 을 안 그림
    p, _, n = st.columns([1, 4, 1])
    if step != EX_STEPS[0]:
        p.button("Previous", icon=":material/arrow_back:", on_click=lambda: _ex_move(-1), width="stretch", key="ex_prev")
    if step != EX_STEPS[-1]:
        n.button("Next step", icon=":material/arrow_forward:", on_click=lambda: _ex_move(1), width="stretch", key="ex_next")


def _ex_move(k):
    i = EX_STEPS.index(st.session_state.get("ex_step") or EX_STEPS[0])
    st.session_state.ex_step = EX_STEPS[min(max(i + k, 0), len(EX_STEPS) - 1)]


def pca_ours():
    d = shoes.load()
    st.markdown("##### Can our app recognize real shoes it has never seen?")
    st.caption("Pick a shoe from our shoe cabinet. Its photo is converted to 64 x 64 grayscale and searched in the catalogue.")
    rows = shoes.our_shoes()
    if "our_pick" not in st.session_state:
        st.session_state.our_pick = 0

    def pick(i):
        st.session_state.our_pick = i

    left, right = st.columns([6, 6], gap="large")
    with left.container(border=True):
        st.markdown("**Our shoe cabinet**")
        people = list(dict.fromkeys(r["name"] for r in rows))
        for person in people:          # 사람마다 선반 한 칸
            st.caption(person.upper())
            mine = [(i, r) for i, r in enumerate(rows) if r["name"] == person]
            for col, (i, r) in zip(st.columns(3), mine):
                col.image(r["file"], width="stretch")
                col.button(f"{r['category']}" + (" ✓" if i == st.session_state.our_pick else ""), key=f"our_{i}",
                           on_click=pick, args=(i,), width="stretch",
                           type="secondary" if i != st.session_state.our_pick else "tertiary")
    with right:
        K = st.slider("Number of PCs (K)", 1, 100, shoes.BEST_K, key="our_K",
                      help="Separate from Shoe Search. Default 34 = the same value.")
        r = rows[st.session_state.our_pick]
        m = shoes.find_matches(r["vec"], K)
        pred = shoes.predict(m)
        ok = pred == r["category"]
        strip("Prediction", pred, f"Truth: {r['category']} ({r['name']})", "Correct" if ok else "Wrong", good=ok)
        a, b = st.columns(2)
        with a.container(border=True):
            shoe_fig(r["vec"], f"{r['name']}'s shoe (64 x 64)", key="our_me")
        with b.container(border=True):
            shoe_fig(d["photos"][m["Id"].iloc[0] - 1], f"Best match · {m['Category'].iloc[0]}", key="our_best")
        with st.container(border=True):
            st.markdown("**Top 5**")
            ph, tb = st.tabs(["Photos", "Table"])
            with ph:
                st.plotly_chart(shoes.grid([d["photos"][i - 1] for i in m["Id"]],
                                           [f"{x.Rank}. {x.Category}" for x in m.itertuples()], 5, 200),
                                config=FIXED, key="our_top5")
            with tb:
                st.dataframe(m.round({"Distance": 2}), hide_index=True, width="stretch")


# ============================================================
# 공통 조각 (Data 1, Data 2, Insight 에서 같이 씀)
# ============================================================
def answer_block(question, answer, note=None, sub=None):
    """큰 답 블록: 질문(작은 주황) -> 답(아주 큰 글씨) -> (sub: 작은 글씨 한 줄) -> 한 줄 메모. Shiny answer_block 과 같음."""
    st.markdown(f":orange[**{question}**]")
    st.markdown(f"## {answer}")
    if sub:
        st.markdown(f"##### {sub}")
    if note:
        st.caption(note)
    st.divider()


def big_list(items):
    """번호 목록: [(큰 한 줄, 작은 근거), ...] -> 1 / 2 / 3 이 크게."""
    for i, (main, note) in enumerate(items, 1):
        no, text = st.columns([1, 14], vertical_alignment="center")
        no.markdown(f"## :orange[{i}]")
        text.markdown(f"#### {main}  \n:gray[{note}]")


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
# 탭: Your guess / Overview / Our analysis (5단계) / Try it yourself
# 숫자와 문장은 Shiny R/tab_data1.R 과 같다
# ============================================================
# (2026-12-04) "Question & data" 단계는 Your guess, Overview 와 겹쳐서 뺐음 (Shiny d1_steps 와 같음)
D1_STEPS = ["1. Measuring", "2. When?", "3. How much?", "4. About what?", "5. What we learned"]
D1_EXAMPLES = {
    "Complaint": "Two pieces were missing and the box was damaged. I was angry and disappointed, what a waste. I returned it.",
    "Praise": "Love this puzzle! Great quality, the pieces fit perfectly and my kids had so much fun.",
    "Mixed": "I was happy with how evenly the pan bakes, but the coating started peeling after a month. Disappointed."}
D1_REG = "Great puzzle, but one piece was missing."   # Measuring 단계 예시 리뷰 1개 (탭에 바로 보임)
CHOICES = list(eot.NAMES)          # 상품 코드 6개 (화면에는 eot.label 로 이름 + 그룹)
pct = lambda x: f"{100 * x:.0f}%"


def page_data1():
    cart_nav("Data 1")
    tag = page_header("02", "REVIEWS · DATA 1", "Reviews",
                      "When Google searches for a product spike, do its reviews turn negative?")
    price_tag(tag, "**A bigger search spike does not mean more complaints.** Hobby goods: right away, about the product. "
                   "Stockpile goods: 5-16 weeks later, about buying it (stock and delivery).")
    d = eot.load()
    guess, overview, analysis, try_it = st.tabs(["Your guess", "Overview", "Our analysis", "Try it yourself"])

    # ---- 0. Your guess: 답을 보기 전에 맞혀 보기 ----
    with guess:
        st.markdown("##### Quiz: in spring 2020 (COVID-19 lockdown), Google searches for these six products suddenly jumped.")
        left, right = st.columns([7, 5], gap="large")
        with left.container(border=True):
            st.markdown("**Clue: how much did Google searches jump?**", help=WHY['Clue: how much did Google searches jump?'])
            axes_note('Clue: how much did Google searches jump?')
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
                st.markdown("**Change in negative reviews during each product's search spike**", help=WHY["Change in negative reviews during each product's search spike"])
                axes_note("Change in negative reviews during each product's search spike")
                show(eot.guess_chart(d, pick))
                st.caption("2020 spike weeks minus the same weeks one year earlier. * = significant after Holm correction.")

    # ---- 1. Overview: 한눈에 보는 결론 ----
    with overview:
        answer_block("When Google searches for a product spike, do its reviews turn negative?",
                     "A bigger search spike does not mean more complaints.",
                     "553,604 Amazon reviews of 6 household products, July 2018 - December 2021, lined up with Google Trends.",
                     sub="How people use the product decides when complaints come, and what they are about.")
        # 카드: When / About 를 크게, 부정 비율은 작은 한 줄 (2026-12-04 지우 요청)
        for col, (grp, pt, before, after, when, what, detail) in zip(st.columns(2), [
                ("Stay-home hobby goods", "PUZZLES", "25%", "36%", "Right away", "The product itself",
                 "missing pieces, poor quality"),
                ("Stockpile goods", "TOILET_PAPER", "33%", "46%", "5-16 weeks later", "Buying it",
                 "out of stock, late delivery, unknown substitute brands")]):
            with col.container(border=True):
                st.badge(grp, color="orange" if "hobby" in grp else "gray")
                m1, m2 = st.columns([1, 1.3])
                with m1:
                    st.caption("WHEN")
                    st.markdown(f"### :orange[{when}]")
                with m2:
                    st.caption("ABOUT")
                    st.markdown(f"### {what}")
                    st.caption(detail)
                st.caption(f"{eot.NAMES[pt]} negative reviews: {before} in 2019 -> {after} in 2020 (same weeks)")
                # 그래프 제목 + 같은 y축 (TA 조언: 제목, 축, 범례를 정확하게 / 첫 방문자 피드백: 두 그래프 축 통일)
                st.markdown("**Share of reviews that are negative, each week (4-week average)**", help=WHY['Share of reviews that are negative, each week (4-week average)'])
                axes_note('Share of reviews that are negative, each week (4-week average)')
                show(eot.mini_chart(d, pt), key=f"mini_{pt}")
                st.caption("Same y-axis in both charts, February to July only. Orange fill = how much higher 2020 was than "
                           "the same week of 2019. Dark band = the 4-week search spike, light band = 5-16 weeks after it.")
        st.markdown(":gray[**How:** find each product's spring 2020 search spike, compare with the same weeks a year "
                    "earlier, classify every review with our classifier, test it, and recheck in winter 2020.]")
        st.page_link(PAGES["Insight"], label="Make a plan for your product (Insight toy)", icon=":material/checklist:")

    # ---- 2. Our analysis: 5단계, 한 번에 한 단계 ----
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
        # 첫 단계엔 Previous, 마지막 단계엔 Next step 을 안 그림
        p, _, n = st.columns([1, 4, 1])
        if step != D1_STEPS[0]:
            p.button("Previous", icon=":material/arrow_back:", on_click=move, args=(-1,), width="stretch")
        if step != D1_STEPS[-1]:
            n.button("Next step", icon=":material/arrow_forward:", on_click=move, args=(1,), width="stretch")
        d1_terms()

    # ---- 3. Try it yourself: 리뷰를 직접 써서 넣어 보기 ----
    with try_it:
        d1_try()
    footer("Data 1")


def analysis_step(d, step):
    """Our analysis 의 한 단계 그리기. 단계마다: 어떻게 했나 -> 그래프 -> 배운 것."""
    if step == D1_STEPS[0]:
        how("Goal: tell which reviews are negative without reading half a million of them.",
            "Main tool: our own classifier. Two ready-made tools are only baselines.")
        with st.container(border=True):
            st.markdown(":orange[**Our classifier: learned from 2018 star ratings**]")
            st.markdown(":orange[:material/school:] **1. Learn** · 51,680 reviews from 2018 with stars: "
                        "1-2 stars = negative, 4-5 = positive  \n"
                        ":orange[:material/balance:] **2. Weigh the words** · each of 73,550 words and word pairs gets a weight "
                        "(more columns than reviews, p > n)  \n"
                        ":orange[:material/check:] **3. Decide** · add up the weights -> chance of 1-2 stars; above 50% = negative")
            # 예시 리뷰 하나를 바로 보여 줌 (예전엔 펼쳐 보기 안 + 고르기 3개)
            st.markdown(f'**Example:** :orange["{D1_REG}"]')
            steps, curve, z, p, w = eot.reg_charts(D1_REG)
            a, b = st.columns([7, 5])
            with a:
                why_head("How one review gets its score")
                show(steps, key="reg_steps")
            with b:
                why_head("From score to chance of 1-2 stars")
                show(curve, key="reg_curve")
            c = w["contrib"]
            st.markdown(f"'{c.idxmax()}' pushes the score up ({c.max():+.1f}), '{c.idxmin()}' pulls it down ({c.min():+.1f}). "
                        f"The total becomes a {100 * p:.0f}% chance of 1-2 stars: above 50%, so this review counts as negative.")
            st.markdown("#### :orange[Finds 8 in 10 negative reviews (F1 0.84)]")
        left, right = st.columns(2)
        with left.container(border=True):
            st.markdown("**Out of 10 truly negative reviews, how many did each tool find?**", help=WHY['Out of 10 truly negative reviews, how many did each tool find?'])
            axes_note('Out of 10 truly negative reviews, how many did each tool find?')
            show(eot.recall_chart(d))
            st.caption("48 toilet paper reviews that two of us labelled by hand.")
        with right.container(border=True, height="stretch"):
            st.markdown("**Baselines (ready-made tools)**")
            st.markdown(":material/menu_book: **VADER: a word dictionary**  \n"
                        ":gray[Misses reviews with no feeling words, e.g. \"Two pieces were not in the box.\" scores 0]")
            st.markdown(":material/smart_toy: **LLM: Mistral-7B, asked (not trained)**  \n"
                        ":gray[Names the emotion in each review; careful but misses most negatives]")
            st.caption("Both were right when they flagged a review, but missed 6 in 10.")
        with st.expander("Words the classifier relies on most", icon=":material/text_fields:"):
            why_head("Words the classifier relies on most")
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
            why_head("LLM emotions by product")
            show(eot.llm_chart(pt), key="llm")
            st.caption("100 reviews per product and period, so only large changes are significant "
                       "(baking pan joy 87% -> 72%, p = .014).")
        with st.expander("Full accuracy table", icon=":material/table:"):
            st.dataframe(eot.perf_table(d), hide_index=True, width="stretch")
            st.caption("Held-out test: 20% of 2018 reviews, star rating as the answer.")
        learned("Our classifier finds twice as many negative reviews as the baselines.",
                "From here on, negative review = classifier chance above 50%.")

    elif step == D1_STEPS[1]:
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
            why_tip('Share of negative reviews, 2019 vs 2020 (4-week moving average)')
            show(eot.week_chart(d, CHOICES if all6 else [pt], measure, h=520 if all6 else 360, peak=not all6), key="week")
            st.caption("Orange band = this product's spring 2020 search spike. Light band = 5-16 weeks after.")
        learned("Hobby goods rose right away. Stockpile goods rose about a month later.",
                "Blankets and cups rose a little: everyone was slightly more negative in 2020.")

    elif step == D1_STEPS[2]:
        how("We split time into periods (before, during and after the spike) and compared 2020 with 2019 in each.",
            "Is it more than luck? Each change must pass a test. We ran 24 tests, so the bar is stricter (Holm correction).")
        opts = list(eot.PHASES) + ["winter"]
        phase = st.pills("Period (weeks from the start of each product's spike)", opts, default="spike4",
                                     format_func=lambda p: eot.PHASES.get(p, "Winter 2020 recheck"),
                                     help="8 weeks before checks that the lines were parallel before the spike.") or "spike4"
        with st.container(border=True):
            st.markdown("**Negative reviews: 2019 (grey) -> 2020 (orange)**")
            why_tip('Negative reviews: 2019 (grey) -> 2020 (orange)')
            show(eot.dumbbell(d, phase), key="dumb")
            st.caption("* = more than luck (significant after Holm correction).")
        # 통계 자세히 (펼쳐 보기): 평소 상품 대비 회귀 + Holm 보정
        with st.expander("Compared with blankets and cups", icon=":material/bar_chart:"):
            st.caption("Everyone was a bit more negative in 2020, so we take out the rise of blankets and cups (logistic regression).")
            why_head("Odds ratio vs blankets and cups")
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
        learned("It is more than luck: hobby goods during the spike, stockpile goods 5-16 weeks later.",
                "It still holds after removing the general 2020 mood (blankets and cups), and again in winter 2020.")

    elif step == D1_STEPS[3]:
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
            st.markdown("**How often reviews mention each topic**", help=WHY['How often reviews mention each topic'])
            axes_note('How often reviews mention each topic')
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
        # 글은 위의 D1_TERMS 한 곳 (Terms 페이지와 같은 글)
        terms = {name: " ".join(lines) for name, lines, *_ in D1_TERMS}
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
            st.markdown("**Emotions in your words (NRC dictionary)**", help=WHY['Emotions in your words (NRC dictionary)'])
            axes_note('Emotions in your words (NRC dictionary)')
            show(eot.emotion_chart(rows), key="try_emo")
            st.caption("Orange = negative emotions. Words right after 'not', 'never', 'don't' are skipped.")
        with b.container(border=True, height="stretch"):
            st.markdown("**How many stars would this person give?**", help=WHY['How many stars would this person give?'])
            axes_note('How many stars would this person give?')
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


def data2_indicators():
    """Data 2 두 번째 탭: 6개 품목을 4개 시계열 지표로 비교 (Shiny tab_data2.R 의 '4 indicators & comparison' 과 같은 내용)."""
    m = eot.stl_metrics()
    v = lambda pt, c: m.loc[pt, c]
    stock, hobby = m.loc[["TOILET_PAPER", "SURFACE_CLEANING_WIPE"], "ratio"], m.loc[["PUZZLES", "BAKING_PAN"], "ratio"]
    comparison = (
        "Relative to each product's largest non-2020 remainder, spring 2020 shock intensity was "
        f"{v('TOILET_PAPER', 'ratio'):.1f}x for toilet paper and {v('SURFACE_CLEANING_WIPE', 'ratio'):.1f}x for wipes, "
        f"compared with {v('PUZZLES', 'ratio'):.1f}x for puzzles and {v('BAKING_PAN', 'ratio'):.1f}x for baking pans. "
        + ("Both stockpile products therefore had higher relative shock intensity than the two hobby products in this comparison."
           if stock.min() > hobby.max() else
           "Intensity does not completely separate the stockpile and hobby products in this comparison."))

    def card(col, title, headline, metric, unit, digits, text):
        d = m.sort_values(metric, ascending=False)
        with col.container(border=True, height="stretch"):
            st.markdown(f":orange[**{title}**]")
            st.markdown(f"#### {headline}")
            st.markdown(text)
            with st.expander("View all six product values"):
                st.markdown("\n".join(f"- {n}: {x:.{digits}f}{unit}" for n, x in zip(d["name"], d[metric])))

    st.caption("Compare all six products, then connect the search shocks to Data 1.")
    c1, c2 = st.columns(2)
    card(c1, "01 / Intensity",
         f"Toilet paper {v('TOILET_PAPER', 'ratio'):.1f}x · Wipes {v('SURFACE_CLEANING_WIPE', 'ratio'):.1f}x",
         "ratio", "x", 1, comparison)
    card(c2, "02 / Months above usual range",
         f"Wipes {v('SURFACE_CLEANING_WIPE', 'duration')} months · Toilet paper {v('TOILET_PAPER', 'duration')} months",
         "duration", " months", 0,
         "The count varies by product: baking pans also have many above-threshold months. This does not consistently "
         "separate stockpile and hobby goods. Months need not be consecutive; 12 means every month of 2020 exceeded the threshold.")
    c3, c4 = st.columns(2)
    card(c3, "03 / Seasonality", f"Largest seasonal component: {m.loc[m['seasonality'].idxmax(), 'name']}",
         "seasonality", " points", 2,
         "Blankets show the largest recurring seasonal component on their own index scale. Toilet paper and wipes have "
         "small components, but puzzles do too. A displayed 0.00 may reflect rounding.")
    card(c4, "04 / Unusualness",
         f"Largest spring remainder: {m.loc[m['anomaly'].idxmax(), 'name']} ({m['anomaly'].max():.2f} points)",
         "anomaly", " points", 2,
         "Toilet paper has the largest spring remainder on its index scale. Baking pans exceed wipes, so this indicator "
         "does not fully separate the two groups. These are relative index points, not absolute search counts.")

    with st.expander("Six products, four time-series indicators", icon=":material/table:"):
        st.dataframe(pd.DataFrame({
            "Product": m["name"],
            "Intensity (x)": [f"{x:.1f}x" for x in m["ratio"]],
            "Months above usual range (2020)": m["duration"],
            "Seasonality (index points)": m["seasonality"].round(2),
            "Unusualness (index points)": m["anomaly"].round(2)}), hide_index=True)
        st.caption("Intensity: times | Months above usual range: count | Seasonality and unusualness: index points")
    with st.expander("Indicator definitions", icon=":material/menu_book:"):
        st.markdown(
            "**1. Intensity (x)**: peak remainder in March-June 2020 / largest non-2020 remainder.  \n"
            ":gray[Above 1 means the spring peak exceeded every non-2020 month.]\n\n"
            "**2. Months above usual range (2020)**: number of months in 2020 whose remainder exceeded the 95th "
            "percentile of non-2020 remainders.  \n:gray[Ranges from 0 to 12; counts above-threshold months rather than a continuous duration.]\n\n"
            "**3. Seasonality (index points)**: root mean square (RMS) of the seasonal component in non-2020 months.  \n"
            ":gray[RMS = square root of the mean squared seasonal values. Larger values indicate larger recurring seasonal "
            "fluctuations on the product's index scale.]\n\n"
            "**4. Unusualness (index points)**: largest remainder in March-June 2020.  \n"
            ":gray[Measures the spring peak left after removing trend and seasonality.]")
        st.markdown("**Notes on interpretation**")
        st.markdown(
            "- **Month counts:** counted months need not be consecutive; 12 means every month of 2020 exceeded the "
            "threshold, not that the spring spike lasted 12 months.\n"
            "- **Relative indices:** component sizes use each product's own Google Trends scale, not absolute search "
            "counts or search-count differences between products.\n"
            "- **Shared information:** intensity and unusualness use the same spring remainder peak and are not independent evidence.")

    with st.container(border=True):
        st.markdown(":orange[:material/lightbulb: **WHAT DID YOU LEARN**]  \n**Connection to Data 1**")
        st.markdown(f"**1. Relative shock intensity**  \n{comparison}")
        st.markdown("**2. Other indicators**\n"
                    "- Above-threshold months and remainder magnitudes vary by product; the groups are not separated on every indicator.\n"
                    "- Toilet paper and wipes have small seasonal components, but puzzles also show little seasonality.")
        st.markdown("**3. Connection to Data 1**\n"
                    "- **Toilet paper:** large relative search shock, followed by later stockout/delivery complaints.\n"
                    "- **Puzzles:** smaller relative search shock, with earlier missing-piece/quality complaints.")
        st.markdown(":gray[**4. Interpretation limits**]\n"
                    "- :gray[These observations do not establish that larger search shocks cause later complaints.]\n"
                    "- :gray[Search indices measure interest, not purchases.]\n"
                    "- :gray[This analysis does not adjust for the timing of actual purchase responses.]")



# ============================================================
# 03 Data 2  (김다빈, 정세은) — 11년(2015-2025) 구글 검색량 + STL: 2020년 봄 급증은 정말 특이했나
# STL 결과는 Shiny(R stl, s.window = 7, robust) 에서 계산해 저장한 파일을 읽음 -> 두 앱 숫자 동일
# ============================================================
def page_data2():
    cart_nav("Data 2")
    r = eot.stl_ratio()
    x = lambda pt: round(r.loc[pt, "ratio"])
    when = lambda pt: f"{pd.Timestamp(r.loc[pt, 'other_month']):%b %Y}"
    terms_link("Data 2")
    tag = page_header("03", "SEARCHES · DATA 2", "Searches", "Was the spring 2020 search spike really unusual?")
    price_tag(tag, f"for toilet paper (**{x('TOILET_PAPER')}x**) and wipes (**{x('SURFACE_CLEANING_WIPE')}x**), "
                   "nothing like it in 11 years. For cups and blankets, other trends were bigger.")
    stl_tab, ind_tab = st.tabs(["STL exploration", "4 indicators & comparison"])

    with stl_tab:
        answer_block("Was the spring 2020 search spike really unusual?",
                     f"Far bigger for stockpile goods: toilet paper {x('TOILET_PAPER')}x and wipes {x('SURFACE_CLEANING_WIPE')}x "
                     "any other surprise in 11 years (hobby goods only "
                     f"{min(r.loc['PUZZLES', 'ratio'], r.loc['BAKING_PAN', 'ratio']):.0f}-"
                     f"{max(r.loc['PUZZLES', 'ratio'], r.loc['BAKING_PAN', 'ratio']):.0f}x).",
                     "Google Trends, Jan 2015 - Dec 2025, 6 products, 132 months each. Monthly averages of weekly indices "
                     "(not used in Project 2). "
                     "STL splits each series into trend + season + remainder; the remainder is the surprise.")
        with st.container(border=True):
            a, b = st.columns([5, 7])
            pt = a.selectbox("Product", CHOICES, index=CHOICES.index("PUZZLES"), format_func=eot.label, key="d2_pt")
            b.caption("Shaded = spring 2020 (March - June).")
        left, right = st.columns([8, 4])
        with left.container(border=True):
            st.markdown("**STL: searches = trend + season + remainder**", help=WHY['STL: searches = trend + season + remainder'])
            axes_note('STL: searches = trend + season + remainder')
            show(eot.stl_chart(pt), key="stl")
            st.caption("Monthly averages of weekly search-interest indices (0-100 scale). Each panel has its own scale.")
        with right.container(border=True, height="stretch"):
            st.markdown("**How to read it**")
            for icon, t, n in [("show_chart", "Data", "monthly average of weekly search-interest indices"),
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
                why_head("Another way: differencing")
                show(eot.diff_chart(pt, col or "diff12"), key="diff")
            b.markdown("**1-month difference:** this month minus last month. Removes the trend, but the season stays.  \n\n"
                       "**12-month difference:** this month minus the same month last year. Removes the season. "
                       "This is what Data 1 did (2020 minus the same weeks of 2019).  \n\n"
                       "**Why STL here:** it keeps all three parts, so we can see how big the surprise was compared with "
                       "the normal season.")

        left, right = st.columns([7, 5])
        with left.container(border=True):
            st.markdown("**How many times bigger was the spring 2020 surprise?**", help=WHY['How many times bigger was the spring 2020 surprise?'])
            axes_note('How many times bigger was the spring 2020 surprise?')
            show(eot.ratio_chart(), key="ratio")
            st.caption("Biggest STL remainder in March-June 2020 divided by the biggest remainder in any other year. "
                       "Above 1 = 2020 was the biggest.")
        with right.container(border=True, height="stretch"):
            st.markdown(":orange[:material/lightbulb: **WHAT DID YOU LEARN**]  \n**Stockpile goods had a once-in-11-years shock.**")
            st.markdown(f"- Toilet paper {x('TOILET_PAPER')}x and wipes {x('SURFACE_CLEANING_WIPE')}x any other year: "
                        "normal seasons could not have warned anyone.\n"
                        f"- Puzzles ({r.loc['PUZZLES', 'ratio']:.1f}x) and baking pans ({r.loc['BAKING_PAN', 'ratio']:.1f}x): "
                        f"2020 was the biggest, but far smaller than stockpile goods ({when('PUZZLES')}, {when('BAKING_PAN')}).\n"
                        f"- Cups and blankets: another month surprised more ({when('DRINKING_CUP')}, {when('BLANKET')}), "
                        "so 2020 was not special for them.\n"
                        "- So a jump means most in a product that is usually quiet.")

    with ind_tab:
        data2_indicators()

    footer("Data 2")


# ============================================================
# 04 Insight  (김지우) — 최종 인사이트(Data 1 + Data 2) + 토이
# 탭 1 Final insight: 카트 캐릭터 배너, 큰 결론 한 줄, 3칸(신호 -> 시점 -> 할 일), How it works, 비교 표(접기)
# 탭 2 Toy: 상품 정보를 넣으면 언제 무엇을 대비할지. 2020년 실제 결과의 그룹 평균 (예측 모델 아님)
# ============================================================
def insight_cards(go=False):
    """3칸 카드: Data 1 -> Data 2 -> Insight 순서 (메뉴 순서와 같게). go=True (Home) 이면 칸마다 그 페이지로 가는 링크."""
    tp = round(eot.stl_ratio().loc["TOILET_PAPER", "ratio"])
    cards = [
        ("calendar_month", "1. When complaints rise", "Data 1", "When do complaints come?",
         ":gray-badge[Hobby goods] Right away (25% -> 36%)  \n\n:gray-badge[Stockpile goods] 5-16 weeks later (33% -> 46%)",
         "schedule", "Data 1", "Data 1 · 553,604 reviews"),
        ("query_stats", "2. Search spike", "Data 2", "Is interest suddenly rising?",
         f"Toilet paper, spring 2020: **:orange[{tp}x]** bigger than any other surprise in 11 years.",
         "trending_up", "Data 2", "Data 2 · 11 years of searches"),
        ("inventory_2", "3. What to do", "Insight", "Be ready in advance!",
         ":orange[:material/check_circle:] Check product quality  \n:orange[:material/check_circle:] Secure stock  \n"
         ":orange[:material/check_circle:] Plan delivery schedule",
         "package_2", "Insight", "Insight · plan for a spike")]
    for col, (icon, head, src, q, body, big, page, link) in zip(st.columns(3), cards):
        with col.container(border=True, height="stretch"):
            st.markdown(f":orange[:material/{icon}: **{head}**] ({src})")
            st.markdown(f"#### {q}")
            text, pic = st.columns([4, 1], vertical_alignment="center")
            text.markdown(body)
            pic.markdown(f"## :orange[:material/{big}:]")
            if go:
                st.page_link(PAGES[page], label=link, icon=":material/arrow_forward:")


def page_insight():
    cart_nav("Insight")
    st.badge("AISLE 04  ·  INSIGHT", icon=":material/shopping_cart:", color="orange")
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
        # 2) 3칸: 불만 시점(Data 1) -> 검색 급증(Data 2) -> 할 일 (Home 에도 같은 3칸)
        insight_cards()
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
                "Data 2 (searches)": ["Monthly averages of weekly Google searches, 2015-2025", "The thing we analyse",
                                      "STL: estimate the season and take it out", "The remainder: how big was the surprise?",
                                      "Was the spike itself unusual?"]}).set_index(""))

    with toy:
        # 2026-12-03 지우 피드백: 큰 제목, 번호 단계 입력, Signal/Act now 대신 "먼저 할 일" 판단(상태)과 근거 분리,
        #   주의 카드(숫자 크게), 체크리스트 정렬, 그래프 강조, 주황 버튼, 기준일 2026-12-08
        st.markdown("## Searches just jumped? :orange[Know what to do first.]")
        st.caption("A toy that replays what happened to our six products in 2020.")
        left, right = st.columns([4, 8], gap="large")
        with left.container(border=True):
            st.markdown("**Your product**")
            # form: Make my plan 을 누를 때만 다시 계산 (Shiny 의 eventReactive 와 같은 역할)
            with st.form("plan_form", border=False):
                st.markdown(":orange[**1**]  ·  **How do people use it?**")
                kind = st.radio("How do people use it?", ["Stockpile", "Stay-home hobby", "Steady"], format_func={
                    "Stockpile": "They stock up and store it (like toilet paper)",
                    "Stay-home hobby": "They use it for hours at home (like puzzles)",
                    "Steady": "Neither, an everyday item (like cups)"}.get, label_visibility="collapsed")
                st.space("small")
                # 숫자(z) 대신 쉬운 말 3단계. 안에서는 2020년 실제 z 로 바꿔 씀 (컵 2 / 퍼즐 7 / 휴지 53), 규칙은 그대로 z >= 3
                st.markdown(":orange[**2**]  ·  **How high are this week's searches?**",
                            help="Compare this week's Google searches with the same weeks of past years (Google Trends is free).")
                z = st.radio("How high are this week's searches?", [2, 7, 53], index=2, label_visibility="collapsed",
                             format_func={2: "About the same as usual (like cups in 2020)",
                                          7: "Clearly higher than usual (like puzzles in 2020)",
                                          53: "Never seen before (like toilet paper in 2020)"}.get)
                st.space("small")
                st.markdown(":orange[**3**]  ·  **Does it often jump anyway?**",
                            help="In 11 years of Google Trends, toilet paper and wipes never jumped like 2020, "
                                 "while cups jumped more in a later fashion trend.")
                usual = st.radio("Does it often jump anyway?", ["no", "yes"], label_visibility="collapsed",
                                 format_func={"no": "No, it is usually steady", "yes": "Yes, seasons or trends move it"}.get)
                st.space("small")
                st.markdown(":orange[**4**]  ·  **Searches started jumping on**")
                start = st.date_input("Searches started jumping on", value=datetime(2026, 12, 8).date(),
                                      label_visibility="collapsed")
                st.space("small")
                st.form_submit_button("Make my plan", icon=":material/checklist:", type="primary", width="stretch")
        start = pd.Timestamp(start)
        with right:
            # 위: [먼저 할 일 (상태 + 근거) | 주의 카드 (숫자 크게)]
            job, head, why = eot.plan_first(kind, z, usual)
            weeks, dates, rise = eot.plan_peak(kind, start)
            first, warn = st.columns([7, 5])
            with first.container(border=True, height="stretch"):
                st.caption("YOUR FIRST JOB")
                st.markdown(f"# :orange[{job}]")
                st.markdown(f"#### {head}")
                st.divider()
                st.markdown("**Why:**\n" + "\n".join(f"- {w}" for w in why))
            with warn.container(border=True, height="stretch"):
                if kind == "Steady":
                    st.caption(":material/info: NEGATIVE REVIEWS")
                    st.markdown(f"# +{rise:.0f} pts")
                    st.markdown("Only a few points, like every product in 2020.")
                else:
                    st.caption(":orange[:material/warning:] WATCH OUT: NEGATIVE REVIEWS")
                    st.markdown(f"# :orange[+{rise:.0f} pts]")
                    st.markdown(f"**{weeks[0].upper() + weeks[1:]}**  \n{dates}")
                    st.caption("vs the same weeks one year earlier")
            # 먼저 할 일이 어떻게 정해지는지 (규칙 + 한 상품 빼고 확인), 접어 둠
            with st.expander("How is the first job decided? (rules + a check)", icon=":material/checklist_rtl:"):
                # 먼저 할 일이 정해지는 순서 (흐름도): 지금 입력이 지나가는 길만 주황 (eot.plan_flow)
                st.markdown("Your product goes down the questions until it reaches a job. "
                            ":orange[Orange = the path for your inputs.] Numbers = extra rise in negative reviews "
                            "compared with everyday goods (blankets, cups) in 2020.")
                why_head("How is the first job decided?")
                st.plotly_chart(eot.plan_flow(kind, z, usual), config={"staticPlot": True})
                chk = eot.plan_check()
                st.markdown("**Check: leave one product out.** Each product is judged only by the other product in its "
                            "group. Does that give the same first job as its own numbers?  \n"
                            f":orange[**Same first job for {(chk['Same'] == 'yes').sum()} of {len(chk)} products.**] "
                            "Baking pan (+5.1 pts) is close to the 5-pt line.")
                st.table(chk.set_index("Product"))   # 좁은 칸에서도 줄바꿈되게
                st.caption("Extra rise = 2020 minus the same weeks of 2019, minus the same change for everyday goods (pts). "
                           "Only 2 products per group and one event, so this shows the rule is consistent, "
                           "not that it predicts other products.")
            # 체크리스트: 한 줄 = 테두리 상자 [체크박스 | 날짜(주황) + 업무(굵게) / 할 일]
            with st.container(border=True):
                st.markdown(":orange[**Your checklist**] · tick what is done")
                if z < 3:
                    st.caption("Weak signal: treat this as a watch list for now.")
                items = eot.plan_items(kind, start)
                done = 0
                for k, (when_, who, what) in enumerate(items):
                    key = f"plan_{kind}_{k}"
                    with st.container(border=True):
                        box, text = st.columns([1, 14], vertical_alignment="center")
                        checked = box.checkbox(who, key=key, label_visibility="collapsed")
                        done += checked
                        what = what[0].upper() + what[1:]
                        if checked:   # 끝낸 일 = 회색 + 줄 긋기
                            text.markdown(f"#### :gray[~~{when_}  {who}~~]\n:gray[~~{what}~~]")
                        else:
                            text.markdown(f"#### :orange[{when_}]  {who}\n{what}")
                st.caption(f"{done} of {len(items)} done" if done else "Tick each task when it is done.")
            with st.expander("Why these dates? Negative reviews after the jump in 2020", icon=":material/show_chart:"):
                why_head("Why these dates? Negative reviews after the jump in 2020")
                show(eot.plan_chart(kind, start), key="plan")
                st.caption("Orange = your kind of product; grey = everyday goods (everyone got a bit more negative in 2020). "
                           "Shaded = the complaint peak. Values = average change vs one year earlier.")
        with st.container(border=True):
            st.caption("**How far can you trust it?** The numbers are averages of 2 products per group in one event "
                       "(spring 2020). Good for showing the pattern; not tested on other products or other shocks.")
    footer("Insight")


# ============================================================
# 05 AI  (김지우) — 계산대
# ============================================================
def page_ai():
    """Shiny 의 AI 탭과 같은 글 (ai_text.py). Ethics -> What AI did and what you did -> Reflection -> Contribution."""
    cart_nav("AI")
    tag = page_header("05", "CHECKOUT · AI", "Checkout",
                      "How did we use AI, and what did we do ourselves?")
    price_tag(tag, "AI wrote first drafts and explained functions; we chose the data, checked every number and ran the apps.")

    st.subheader("Ethics", divider="orange")
    with st.container(border=True):
        st.write(ai_text.ETHICS)
        st.caption(ai_text.SIGNED)

    st.subheader("What AI did and what you did", divider="orange")
    st.caption("A short summary for each tab, for both apps.")
    st.table(pd.DataFrame(ai_text.AI_TABLE).set_index(["App", "Tab"]))   # 긴 글이 줄바꿈되도록 st.table

    st.subheader("Reflection", divider="orange")
    r = ai_text.REFLECTION
    for name, text in zip(r["Member"], r["Reflection"]):
        with st.expander(f"**{name}**", expanded=(text != ai_text.TBA)):
            st.write(text)

    st.subheader("Contribution", divider="orange")
    st.table(pd.DataFrame(ai_text.CONTRIBUTION).set_index("Member"))
    footer("AI")


# ---------------- 페이지 등록 ----------------
# position="hidden": 기본 메뉴는 숨기고, 왼쪽 장바구니 목차(st.page_link)로 이동한다.
PAGES = {
    "Entrance": st.Page(page_entrance, title="Entrance", default=True),
    "PCA": st.Page(page_pca, title="01 PCA", url_path="pca"),
    "Data 1": st.Page(page_data1, title="02 Data 1", url_path="data1"),
    "Data 2": st.Page(page_data2, title="03 Data 2", url_path="data2"),
    "Insight": st.Page(page_insight, title="04 Insight", url_path="insight"),
    "AI": st.Page(page_ai, title="05 AI", url_path="ai"),
    "Terms": st.Page(page_terms, title="Terms", url_path="terms"),
}
st.navigation(list(PAGES.values()), position="hidden").run()
