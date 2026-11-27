# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()        : 인트로 - 마트 정면. 문이 열린 정도/확대 정도별 한 장면 (app.py 가 이어 그림)
#   2) index_tabs()  : 왼쪽 인덱스 간지 = 페이지 이동 메뉴 (탭이나 이름칸을 누르면 이동)
#   3) barcode()     : 영수증 바코드. 누르면 빨간 스캔선이 가운데로 그어진다
#   4) 영수증 글자 도우미 (line, center)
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
LASER = "#E3262E"   # 바코드 스캐너 빨간 선 (여기에만 빨강)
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
DOOR_STEPS = 16       # 문이 열리는 장면 수
ZOOM_STEPS = 8        # 안으로 걸어 들어가는(확대) 장면 수
FULL = ([0, 100], [0, 60])          # 처음 보이는 범위 (가로 100 : 세로 60)
INNER = ([33, 67], [13.6, 34])      # 마지막에 확대되는 범위 (매장 안 가운데, 같은 비율)


def ease(t):
    """cubic ease-in-out : 천천히 출발 -> 빨라짐 -> 천천히 멈춤 (자연스러운 움직임)"""
    return 4 * t ** 3 if t < 0.5 else 1 - (-2 * t + 2) ** 3 / 2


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
def door(step=0, zoom=0):
    """마트 정면 한 장면. step: 문이 열린 정도(0~DOOR_STEPS), zoom: 안으로 들어간 정도(0~ZOOM_STEPS).
    app.py 가 step/zoom 을 하나씩 올리며 같은 자리에 다시 그려서 움직임을 만든다.
    같은 장면은 lru_cache 로 한 번만 만든다 (두 번째부터는 바로 나옴)."""
    o = ease(step / DOOR_STEPS)                     # 0 = 닫힘, 1 = 활짝
    z = ease(zoom / ZOOM_STEPS)                     # 0 = 바깥, 1 = 매장 안
    xr = [FULL[0][k] + (INNER[0][k] - FULL[0][k]) * z for k in (0, 1)]
    yr = [FULL[1][k] + (INNER[1][k] - FULL[1][k]) * z for k in (0, 1)]
    scale = 100 / (xr[1] - xr[0])                   # 확대한 만큼 글자/이모지도 키운다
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
        xs.append(50); ys.append(y - 2.2); texts.append(name); sizes.append(11 * scale)
        for k, item in enumerate(_split(items)):
            xs.append(33.4 + k * 6.65); ys.append(y + 3.4); texts.append(item); sizes.append(34 * scale)
    fig.add_trace(go.Scatter(x=xs, y=ys, mode="text", text=texts, hoverinfo="skip",
                             textfont=dict(family=FONT, size=sizes, color=NAVY_3)))

    # 유리문 두 짝 : 벽 속으로 밀려 들어간다 (벽을 문보다 나중에 그려서 가려지게)
    shift = 22 * o
    _glass(fig, 28 - shift, 50 - shift)
    _glass(fig, 50 + shift, 72 + shift)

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
                       font=dict(family=FONT, size=15 * scale, color=NAVY))
    fig.add_annotation(x=14, y=21.5, text="<b>DAILY</b>", showarrow=False, bgcolor=ORANGE,
                       font=dict(family=FONT, size=12 * scale, color=NAVY))
    _rect(fig, 80, 92, 17, 33, "white", line=EDGE)
    for k, h in enumerate((4, 7, 5, 10, 13)):                                # 작은 막대그래프
        _rect(fig, 81.6 + k * 2.1, 83.0 + k * 2.1, 19, 19 + h,
              ORANGE if k == 4 else NAVY_2)
    fig.add_annotation(x=86, y=34.5, text="TODAY'S CHART", showarrow=False,
                       font=dict(family=FONT, size=10 * scale, color=NAVY))

    # 동작 센서: 문이 열리기 시작하면 불이 주황으로 켜진다
    _rect(fig, 46.5, 53.5, 44.4, 45.8, NAVY)
    fig.add_shape(type="circle", x0=49.4, x1=50.6, y0=44.7, y1=45.5, layer="above",
                  fillcolor=ORANGE if step else "#8A96A3", line_width=0)

    # 간판 + 카트 로고
    _rect(fig, 0, 100, 46, 60, NAVY)
    _rect(fig, 0, 100, 46, 47, ORANGE)
    _cart(fig, 20.5, 51.3, 1.25, ORANGE)
    fig.add_annotation(x=52, y=54.4, showarrow=False, text="<b>CART TO CHART MART</b>",
                       font=dict(family=FONT, size=46 * scale, color="white"))
    fig.add_annotation(x=52, y=49.4, showarrow=False,
                       text="OPEN DAILY  ·  STATISTICAL GOODS  ·  EWHA",
                       font=dict(family=FONT, size=13 * scale, color="#C9D1DA"))

    # 인도 + 환영 매트
    _rect(fig, 0, 100, 0, 4, "#CFCBC2")
    _rect(fig, 38, 62, 0.7, 3.4, NAVY)
    fig.add_annotation(x=50, y=2.05, showarrow=False, text="<b>W E L C O M E</b>",
                       font=dict(family=FONT, size=13 * scale, color=ORANGE))
    return _frame(fig, 600, xr, yr)


# ------------------------------------------------------------
# 2) 왼쪽 인덱스 (색지 인덱스 간지를 좌우로 뒤집은 모양)
# ------------------------------------------------------------
TAB_COLORS = [NAVY, NAVY_2, NAVY_3, "#647386", "#8A96A3"]   # 남색에서 회색으로 차례대로
SHEET = 18            # 간지 종이의 왼쪽 끝 (탭은 여기서 왼쪽으로 튀어나온다)


def _tab_path(x0, x1, yb, yt, slant, r, c=0.1):
    """둥근 사다리꼴 탭 (SVG path). x0 = 종이에 붙은 쪽(넓음), x1 = 바깥쪽(좁음, 모서리 둥금).
    x1 < x0 이면 왼쪽으로 튀어나온다."""
    r = r if x1 < x0 else -r
    a, b = yb + slant, yt - slant
    return (f"M {x0},{yb} L {x1 + r},{a} Q {x1},{a} {x1},{a + c} "
            f"L {x1},{b - c} Q {x1},{b} {x1 + r},{b} L {x0},{yt} Z")


@lru_cache(maxsize=None)
def index_tabs(labels, current):
    """labels: (번호, 이름) 튜플들, current: 지금 페이지 번호.
    오른쪽에 펀치 구멍과 세로 INDEX 글씨가 있는 간지, 칸마다 왼쪽을 가리키는 화살표 이름칸,
    왼쪽 가장자리에 색 탭이 조금씩 튀어나온다. 지금 페이지 탭만 주황이고 더 길게 나온다."""
    n = len(labels)
    fig = _Fig()
    top, bottom = n - 0.35, -0.65
    _rect(fig, SHEET + 1.2, 101, bottom - 0.08, top - 0.08, "#D9D9D4", layer="below")   # 그림자
    _rect(fig, SHEET, 100, bottom, top, "#FDFDFB", line=EDGE, layer="below")             # 종이
    for k in range(2 * n):                                                              # 펀치 구멍
        yy = bottom + (k + 0.75) * (top - bottom) / (2 * n)
        fig.add_shape(type="circle", x0=93.5, x1=97.5, y0=yy - 0.045, y1=yy + 0.045,
                      fillcolor="#E9E9E6", line=dict(color=EDGE, width=1), layer="below")
    fig.add_annotation(x=87, y=(top + bottom) / 2 + 0.7, text="<b>INDEX</b>", textangle=90,
                       showarrow=False, font=dict(family=FONT, size=18, color=NAVY_3))
    fig.add_annotation(x=87, y=(top + bottom) / 2 - 1.3, text="CART TO CHART", textangle=90,
                       showarrow=False, font=dict(family=FONT, size=9, color="#8A96A3"))

    for i, (no, name) in enumerate(labels):
        y = n - 1 - i
        on = i == current
        color = ORANGE if on else TAB_COLORS[i % len(TAB_COLORS)]
        # 왼쪽으로 튀어나온 색 탭 (기본은 짧게, 지금 페이지는 길게)
        fig.add_shape(type="path", path=_tab_path(SHEET, SHEET - (16 if on else 8),
                                                   y - 0.36, y + 0.36, 0.07, 3),
                      fillcolor=color, line=dict(color="#FDFDFB", width=1), layer="below")
        # 왼쪽을 가리키는 화살표 이름칸 + 번호 동그라미
        fig.add_shape(type="path", layer="below", fillcolor="#FFF4E0" if on else "white",
                      line=dict(color=ORANGE if on else "#9AA4B0", width=1.6 if on else 1),
                      path=f"M 79,{y + 0.3} L 31,{y + 0.3} L 23,{y} L 31,{y - 0.3} L 79,{y - 0.3} Z")
        fig.add_shape(type="circle", x0=25, x1=37, y0=y - 0.17, y1=y + 0.17, layer="below",
                      fillcolor=color, line_width=0)
        fig.add_annotation(x=31, y=y, text=f"<b>{int(no)}</b>", showarrow=False,
                           font=dict(family=FONT, size=12, color=NAVY if on else "white"))
        fig.add_annotation(x=40, y=y + 0.05, text=f"<b>{name}</b>" if on else name,
                           showarrow=False, xanchor="left",
                           font=dict(family=FONT, size=14, color=NAVY))
        fig.add_shape(type="line", x0=40, x1=76, y0=y - 0.17, y1=y - 0.17, layer="below",
                      line=dict(color="#C9C9C3", width=1, dash="dot"))
    # 클릭용 투명 막대 (탭 + 이름칸 전체)
    ys = [n - 1 - i for i in range(n)]
    fig.add_trace(go.Bar(y=ys, x=[86] * n, base=[0] * n, orientation="h", width=0.8,
                         marker=dict(color="rgba(0,0,0,0.001)"),
                         customdata=[name for _, name in labels],
                         hovertemplate="Open %{customdata}<extra></extra>"))
    return _frame(fig, 62 * n + 30, [0, 101.5], [bottom - 0.15, top + 0.05])


# ------------------------------------------------------------
# 3) 바코드
# ------------------------------------------------------------
def _bars(code):
    """숫자 코드로 바코드 막대 위치/굵기를 만든다 (같은 코드 -> 항상 같은 모양)."""
    xs, ws, x = [], [], 4
    for k, ch in enumerate(code):
        d = int(ch)
        for w in (1 + d % 3, 1 + (d + k) % 2):         # 숫자마다 막대 2개
            xs.append(x + w / 2)
            ws.append(w * 0.8)
            x += w + 0.6 + 0.6 * (d % 2)
    return xs, ws, x + 4


@lru_cache(maxsize=None)
def barcode(code, scan=0.0, done=False):
    """scan: 빨간 스캔선이 그어진 정도(0~1). done=True 면 'SCANNED' 표시."""
    xs, ws, end = _bars(code + code[::-1])
    fig = _Fig()
    # 투명한 큰 막대 : 바코드 어디를 눌러도 클릭이 잡히게 하는 판
    fig.add_trace(go.Bar(x=[end / 2], y=[1], width=[end], base=[0],
                         marker=dict(color="rgba(0,0,0,0.001)"),
                         hovertemplate="Scan to enter<extra></extra>"))
    fig.add_trace(go.Bar(x=xs, y=[1] * len(xs), width=ws, base=[0] * len(xs),
                         marker=dict(color=NAVY), hoverinfo="skip"))
    if scan > 0:   # 빨간 스캔선 : 가운데에서 양쪽으로 퍼진다
        mid, half = end / 2, end / 2 * scan
        for width, alpha in ((10, 0.18), (2.5, 1)):
            fig.add_shape(type="line", x0=mid - half, x1=mid + half, y0=0.5, y1=0.5,
                          line=dict(color=LASER, width=width), opacity=alpha)
    if done:
        fig.add_annotation(x=end / 2, y=0.5, showarrow=False, bgcolor=PAPER,
                           text="<b> SCANNED </b>", font=dict(family=FONT, size=12, color=LASER))
    fig.update_layout(barmode="overlay", bargap=0)
    return _frame(fig, 70, [0, end], [-0.05, 1.05])


# ------------------------------------------------------------
# 4) 영수증 글자 도우미
# ------------------------------------------------------------
W = 38  # 영수증 한 줄의 글자 수


def line(left, right="", width=W):
    """왼쪽 글자와 오른쪽 글자 사이를 점으로 채워 width 글자 한 줄을 만든다."""
    dots = "." * max(1, width - len(left) - len(right))
    return f"{left}{dots}{right}" if right else left


def center(text, width=W):
    return text.center(width)
