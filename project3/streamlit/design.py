# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()   : 인트로 - 마트 정면 그림 (유리 자동문, 진열대 상품 이모지, 쇼윈도)
#   2) 영수증 글자 도우미 (line, center)
# 속도: 같은 그림은 다시 만들지 않도록 @lru_cache 로 한 번 만든 그림을 재사용한다.
# ============================================================

from functools import lru_cache

import plotly.graph_objects as go

# 아마존 색상: 남색이 기본, 주황은 포인트(현재 위치, 센서 불빛)에만
NAVY = "#232F3E"
NAVY_2 = "#37475A"
NAVY_3 = "#4A5B70"
ORANGE = "#FF9900"
PAPER = "#F5F5F3"
EDGE = "#C9C9C3"
GLASS = "#BFD3E0"
FONT = "Arial, Helvetica, sans-serif"

# 그림을 움직이지 않게 고정 (확대/드래그/툴바 끔)
FIXED = dict(displayModeBar=False, scrollZoom=False, doubleClick=False, staticPlot=False)


class _Fig:
    """그림 재료(도형, 글자, 그래프)를 목록에 모아 두었다가 마지막에 한 번에 plotly 그림으로 만든다.
    plotly 의 add_shape 는 부를 때마다 그림 전체를 검사해서 느리다 (자동문 한 장면 0.2초 이상).
    목록에 모았다가 한 번에 만들면 훨씬 빠르다."""

    def __init__(self):
        self.data, self.shapes, self.annotations, self.layout = [], [], [], {}

    def add_trace(self, trace):
        self.data.append(trace)

    def add_shape(self, **kw):
        self.shapes.append(kw)

    def add_annotation(self, **kw):
        self.annotations.append(kw)

    def update_layout(self, **kw):
        self.layout.update(kw)


def _frame(fig, height, xr, yr):
    layout = dict(
        height=height, margin=dict(l=0, r=0, t=0, b=0),
        paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)",
        showlegend=False, dragmode=False, hovermode="closest",
        xaxis=dict(visible=False, fixedrange=True, range=xr),
        yaxis=dict(visible=False, fixedrange=True, range=yr),
        shapes=fig.shapes, annotations=fig.annotations, **fig.layout,
    )
    return go.Figure(data=fig.data, layout=layout)


def _rect(fig, x0, x1, y0, y1, color, line=None, layer="above", opacity=1):
    fig.add_shape(type="rect", x0=x0, x1=x1, y0=y0, y1=y1, fillcolor=color, opacity=opacity,
                  line=dict(color=line or color, width=1.5 if line else 0), layer=layer)


# ------------------------------------------------------------
# 1) 자동문
# ------------------------------------------------------------
# 진열대 3칸: (선반 이름, 상품 이모지 6개) — 우리 프로젝트 데이터와 연결
SHELVES = [
    ("SHOES · PCA", "👟👠🥾🩴👞🧦"),
    ("HOME · REVIEWS", "🍳☕️🛏️🧺🕯️🧴"),
    ("GROCERY · NEW FINDS", "🍎🥛🍞🧀🥫🧃"),
]
WALL = "#E2DFD8"      # 건물 외벽
INSIDE = "#FBF6EA"    # 매장 안 (따뜻한 조명색)

def _split(items):
    """이모지 중 두 글자짜리(예: 🛏️ = 침대+변형기호)를 한 개로 묶어 나눈다."""
    out = []
    for ch in items:
        if ch == "️" and out:
            out[-1] += ch
        else:
            out.append(ch)
    return out


def _glass(fig, x0, x1):
    """유리문 한 짝: 유리 + 문틀 + 비스듬한 반사광 2줄 + 주황 안전띠 + 손잡이."""
    fig.add_shape(type="rect", x0=x0, x1=x1, y0=4, y1=44, fillcolor="rgba(191,211,224,0.80)",
                  line=dict(color=NAVY_3, width=3), layer="above")
    w = x1 - x0
    for a, b, op in ((0.15, 0.30, 0.45), (0.38, 0.45, 0.30)):      # 반사광
        fig.add_shape(type="path", layer="above", fillcolor="white", opacity=op, line_width=0,
                      path=f"M {x0 + w * a},4.5 L {x0 + w * b},4.5 L {x0 + w * (b + 0.35)},43.5 "
                           f"L {x0 + w * (a + 0.35)},43.5 Z")
    fig.add_shape(type="rect", x0=x0 + 0.4, x1=x1 - 0.4, y0=20.6, y1=21.6, fillcolor=ORANGE,
                  line_width=0, layer="above", opacity=0.9)                  # 안전띠
    hx = x1 - 2 if x0 < 50 else x0 + 2                                      # 손잡이는 가운데 쪽
    fig.add_shape(type="line", x0=hx, x1=hx, y0=17, y1=27, line=dict(color=NAVY, width=6),
                  layer="above")


def _cart(fig, cx, cy, s, color):
    """도형으로 그린 쇼핑카트 로고 (이모지 아님). cx, cy = 바구니 왼쪽 아래, s = 크기."""
    fig.add_shape(type="path", layer="above", line=dict(color=color, width=3.5), fillcolor=color,
                  path=f"M {cx},{cy + 2 * s} L {cx + 4.2 * s},{cy + 2 * s} "
                       f"L {cx + 3.6 * s},{cy} L {cx + 0.5 * s},{cy} Z")
    fig.add_shape(type="path", layer="above", line=dict(color=color, width=3.5),
                  path=f"M {cx - 1.2 * s},{cy + 2.9 * s} L {cx - 0.4 * s},{cy + 2.9 * s} "
                       f"L {cx},{cy + 2 * s}")
    for wx in (cx + 0.9 * s, cx + 3.2 * s):                                  # 바퀴
        fig.add_shape(type="circle", layer="above", fillcolor=color, line_width=0,
                      x0=wx - 0.45 * s, x1=wx + 0.45 * s, y0=cy - 1.5 * s, y1=cy - 0.7 * s)


@lru_cache(maxsize=None)
def door():
    """마트 정면 그림 (닫힌 유리 자동문 너머로 진열대가 보인다).
    처음 한 번만 만들고 lru_cache 로 재사용한다."""
    fig = _Fig()

    # 매장 안: 따뜻한 바닥/벽, 천장 조명, 진열대 + 상품
    _rect(fig, 28, 72, 4, 44, INSIDE, layer="below")
    _rect(fig, 28, 72, 4, 9, "#ECE4D3", layer="below")
    for lx in (36, 50, 64):
        _rect(fig, lx - 3, lx + 3, 42, 42.8, "#FFE7BF", layer="below")
    xs, ys, texts, sizes = [], [], [], []
    for row, (name, items) in enumerate(SHELVES):
        y = 34 - row * 10.5
        _rect(fig, 30, 70, y - 1.0, y, EDGE, layer="below")                 # 선반 판
        xs.append(50); ys.append(y - 2.2); texts.append(name); sizes.append(11)
        for k, item in enumerate(_split(items)):
            xs.append(33.4 + k * 6.65); ys.append(y + 3.4); texts.append(item); sizes.append(34)
    fig.add_trace(go.Scatter(x=xs, y=ys, mode="text", text=texts, hoverinfo="skip",
                             textfont=dict(family=FONT, size=sizes, color=NAVY_3)))

    # 유리문 두 짝 : 벽 속으로 밀려 들어간다 (벽을 문보다 나중에 그려서 가려지게)
    _glass(fig, 28, 50)
    _glass(fig, 50, 72)

    # 바깥 벽 (문 양옆, 위)
    _rect(fig, 0, 28, 0, 46, WALL)
    _rect(fig, 72, 100, 0, 46, WALL)
    _rect(fig, 28, 72, 44, 46, WALL)
    for bx in (0, 100):                                                      # 벽 줄눈
        for yy in range(6, 46, 5):
            x0, x1 = (0, 28) if bx == 0 else (72, 100)
            fig.add_shape(type="line", x0=x0, x1=x1, y0=yy, y1=yy, layer="above",
                          line=dict(color="#D3CFC6", width=1))
    fig.add_shape(type="rect", x0=28, x1=72, y0=4, y1=44, layer="above",
                  line=dict(color=NAVY, width=5))                            # 문틀

    # 양쪽 쇼윈도: 왼쪽 = 오늘의 세일 포스터, 오른쪽 = 오늘의 차트
    for x0 in (5, 77):
        fig.add_shape(type="rect", x0=x0, x1=x0 + 18, y0=12, y1=38, fillcolor=GLASS,
                      line=dict(color=NAVY_3, width=3), layer="above")
    _rect(fig, 8, 20, 17, 33, "white", line=EDGE)
    fig.add_annotation(x=14, y=29.5, text="<b>FRESH<br>DATA</b>", showarrow=False,
                       font=dict(family=FONT, size=15, color=NAVY))
    fig.add_annotation(x=14, y=21.5, text="<b>DAILY</b>", showarrow=False, bgcolor=ORANGE,
                       font=dict(family=FONT, size=12, color=NAVY))
    _rect(fig, 80, 92, 17, 33, "white", line=EDGE)
    for k, h in enumerate((4, 7, 5, 10, 13)):                                # 작은 막대그래프
        _rect(fig, 81.6 + k * 2.1, 83.0 + k * 2.1, 19, 19 + h,
              ORANGE if k == 4 else NAVY_2)
    fig.add_annotation(x=86, y=34.5, text="TODAY'S CHART", showarrow=False,
                       font=dict(family=FONT, size=10, color=NAVY))

    # 동작 센서 (불은 주황)
    _rect(fig, 46.5, 53.5, 44.4, 45.8, NAVY)
    fig.add_shape(type="circle", x0=49.4, x1=50.6, y0=44.7, y1=45.5, layer="above",
                  fillcolor=ORANGE, line_width=0)

    # 간판 + 카트 로고
    _rect(fig, 0, 100, 46, 60, NAVY)
    _rect(fig, 0, 100, 46, 47, ORANGE)
    _cart(fig, 20.5, 51.3, 1.25, ORANGE)
    fig.add_annotation(x=52, y=54.4, showarrow=False, text="<b>CART TO CHART MART</b>",
                       font=dict(family=FONT, size=46, color="white"))
    fig.add_annotation(x=52, y=49.4, showarrow=False,
                       text="OPEN DAILY  ·  STATISTICAL GOODS  ·  EWHA",
                       font=dict(family=FONT, size=13, color="#C9D1DA"))

    # 인도 + 환영 매트
    _rect(fig, 0, 100, 0, 4, "#CFCBC2")
    _rect(fig, 38, 62, 0.7, 3.4, NAVY)
    fig.add_annotation(x=50, y=2.05, showarrow=False, text="<b>W E L C O M E</b>",
                       font=dict(family=FONT, size=13, color=ORANGE))
    return _frame(fig, 560, [0, 100], [0, 60])


# ------------------------------------------------------------
# 2) 영수증 글자 도우미
# ------------------------------------------------------------
W = 38  # 영수증 한 줄의 글자 수


def line(left, right="", width=W):
    """왼쪽 글자와 오른쪽 글자 사이를 점으로 채워 width 글자 한 줄을 만든다."""
    dots = "." * max(1, width - len(left) - len(right))
    return f"{left}{dots}{right}" if right else left


def center(text, width=W):
    return text.center(width)
