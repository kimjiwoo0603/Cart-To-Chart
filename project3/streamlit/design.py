# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()    : 인트로 - 마트 정면. PUSH TO OPEN 을 누르면 문이 열리고 안으로 확대 (plotly 애니메이션)
#      sign()    : 왼쪽 위 카트 로고 간판
#      barcode() : 입구 바코드. 마우스를 올리면 빨간 스캔선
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
FULL = ([0, 100], [0, 60])          # 처음 보이는 범위 (가로 100 : 세로 60)
INNER = ([30, 70], [15, 39])        # 문이 열린 뒤 확대되는 범위 (매장 안, 같은 비율)


def _split(items):
    """이모지 중 두 글자짜리(예: 🛏️ = 침대+변형기호)를 한 개로 묶어 나눈다."""
    out = []
    for ch in items:
        if ch == "️" and out:
            out[-1] += ch
        else:
            out.append(ch)
    return out


def _poly(xs, ys, color, line=None):
    """채운 다각형 하나 (scatter fill='toself'). trace 라서 애니메이션으로 부드럽게 움직인다."""
    return go.Scatter(x=xs, y=ys, mode="lines", fill="toself", fillcolor=color, hoverinfo="skip",
                      line=dict(color=line or "rgba(0,0,0,0)", width=3 if line else 0))


def _glass(x0, x1):
    """유리문 한 짝 = trace 5개: 유리, 반사광 2줄, 주황 안전띠, 손잡이."""
    w = x1 - x0
    out = [_poly([x0, x1, x1, x0, x0], [4, 4, 44, 44, 4], "rgba(191,211,224,0.80)", NAVY_3)]
    for a, b, op in ((0.15, 0.30, 0.45), (0.38, 0.45, 0.30)):      # 비스듬한 반사광
        out.append(_poly([x0 + w * a, x0 + w * b, x0 + w * (b + 0.35), x0 + w * (a + 0.35), x0 + w * a],
                         [4.5, 4.5, 43.5, 43.5, 4.5], f"rgba(255,255,255,{op})"))
    out.append(_poly([x0 + 0.4, x1 - 0.4, x1 - 0.4, x0 + 0.4, x0 + 0.4],
                     [20.6, 20.6, 21.6, 21.6, 20.6], "rgba(255,153,0,0.9)"))       # 안전띠
    hx = x1 - 2 if x0 < 50 else x0 + 2                              # 손잡이는 가운데 쪽
    out.append(go.Scatter(x=[hx, hx], y=[17, 27], mode="lines", hoverinfo="skip",
                          line=dict(color=NAVY, width=6)))
    return out


def _moving(open_):
    """움직이는 부분: 문 두 짝(10개) + 센서 불 + 안내 글씨. open_=True 면 열린 모습."""
    shift = 22 if open_ else 0
    sensor = go.Scatter(x=[50], y=[45.1], mode="markers", hoverinfo="skip",
                        marker=dict(size=11, color=ORANGE if open_ else "#8A96A3"))
    label = go.Scatter(x=[50], y=[2.05], mode="text", hoverinfo="skip",
                       text=["<b>W E L C O M E</b>" if open_ else ""],
                       textfont=dict(family=FONT, size=13, color=ORANGE))
    return _glass(28 - shift, 50 - shift) + _glass(50 + shift, 72 + shift) + [sensor, label]


def _light(on):
    """문이 열린 뒤 매장 안에서 퍼지는 빛 (앱 바탕색). 가운데 점에서 화면 전체로 커진다.
    trace 2개: 빛 다각형 + 환영 글씨."""
    x0, x1, y0, y1 = (20, 80, 5, 50) if on else (50, 50, 27, 27)
    glow = _poly([x0, x1, x1, x0, x0], [y0, y0, y1, y1, y0], PAPER)
    text = go.Scatter(x=[50, 50], y=[29, 24.5], mode="text", hoverinfo="skip",
                      text=["<b>WELCOME TO CART TO CHART MART</b>", "Press  Walk in  below"] if on else ["", ""],
                      textfont=dict(family=FONT, size=[30, 18], color=[NAVY, ORANGE]))
    return [glow, text]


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
    """마트 정면 (화면 가득). 간판의 PUSH TO OPEN 버튼을 누르면 plotly 애니메이션으로
    1) 센서 불이 켜지고 문 두 짝이 부드럽게 벽 속으로 열리고  2) 매장 안으로 확대되고
    3) 안에서 빛이 퍼지며 화면이 하얗게 밝아진다 (그 아래 Walk in 버튼으로 바로 입장).
    움직임은 브라우저 안에서 plotly 가 처리한다 (서버 왕복 없음, 깜박임 없음).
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

    # 움직이는 부분 (trace 1~12): 유리문 두 짝, 센서 불, 안내 글씨
    # 벽은 layout 도형(layer="above")이라 문이 열리면 벽 뒤로 숨는다
    for t in _moving(False):
        fig.add_trace(t)
    for t in _light(False):          # trace 13, 14: 마지막에 퍼지는 빛 (처음엔 크기 0)
        fig.add_trace(t)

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

    # 동작 센서 상자 (불은 trace 라서 상자보다 위에 보이도록 상자는 아래층)
    _rect(fig, 46.5, 53.5, 44.4, 45.8, NAVY, layer="below")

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

    # 애니메이션: 장면 3개 (open = 문 열림, inside = 매장 안으로 확대, light = 화면이 하얗게 밝아짐)
    moving = list(range(1, 13))
    fig = _frame(fig, 600, *FULL)
    fig.frames = [go.Frame(name="open", data=_moving(True), traces=moving),
                  go.Frame(name="inside", layout=dict(xaxis=dict(range=INNER[0]),
                                                      yaxis=dict(range=INNER[1]))),
                  go.Frame(name="light", data=_light(True), traces=[13, 14])]
    fig.update_layout(updatemenus=[dict(
        type="buttons", showactive=False, x=0.5, y=0.035, xanchor="center", yanchor="middle",
        bgcolor=ORANGE, bordercolor=NAVY, borderwidth=2,
        font=dict(family=FONT, size=15, color=NAVY), pad=dict(l=14, r=14, t=6, b=6),
        buttons=[dict(label="<b>PUSH TO OPEN</b>", method="animate",
                      args=[["open", "inside", "light"], dict(frame=dict(duration=1300, redraw=False),
                                                     transition=dict(duration=1200, easing="cubic-in-out"),
                                                     mode="immediate")])])])
    return fig


@lru_cache(maxsize=None)
def sign():
    """왼쪽 위 작은 간판: 주황 카트 로고 + 마트 이름 (남색 바탕 위). 한 번만 만든다."""
    fig = _Fig()
    _cart(fig, 9, 5.2, 4.2, ORANGE)
    fig.add_annotation(x=34, y=13.5, text="<b>CART TO</b>", showarrow=False, xanchor="left",
                       font=dict(family=FONT, size=17, color="white"))
    fig.add_annotation(x=34, y=6, text="<b>CHART MART</b>", showarrow=False, xanchor="left",
                       font=dict(family=FONT, size=17, color=ORANGE))
    return _frame(fig, 70, [0, 100], [-2, 20])


def _bars(code):
    """숫자 코드로 바코드 막대 위치/굵기를 만든다 (같은 코드 -> 항상 같은 모양)."""
    xs, ws, x = [], [], 4
    for k, ch in enumerate(code):
        dd = int(ch)
        for w in (1 + dd % 3, 1 + (dd + k) % 2):        # 숫자마다 막대 2개
            xs.append(x + w / 2)
            ws.append(w * 0.8)
            x += w + 0.6 + 0.6 * (dd % 2)
    return xs, ws, x + 4


@lru_cache(maxsize=None)
def barcode(code, done=False):
    """영수증 바코드. 마우스를 올리면 빨간 스캔선이 가로로 생긴다 (plotly spike 선, 브라우저에서 바로).
    누르면 done=True 그림(빨간 선 + SCANNED)으로 바뀐 뒤 그 페이지로 이동."""
    xs, ws, end = _bars(code + code[::-1])
    fig = _Fig()
    # 투명한 점 줄 : 바코드 어디에 마우스를 대도 가운데 높이에서 빨간 선이 생기고, 클릭이 잡힌다
    px = [end * k / 40 for k in range(41)]
    fig.add_trace(go.Scatter(x=px, y=[0.5] * 41, mode="markers", marker=dict(size=26, opacity=0),
                             hoverinfo="none"))
    fig.add_trace(go.Bar(x=xs, y=[1] * len(xs), width=ws, base=[0] * len(xs),
                         marker=dict(color=NAVY), hoverinfo="skip"))
    if done:
        for width, alpha in ((10, 0.18), (2.5, 1)):
            fig.add_shape(type="line", x0=0, x1=end, y0=0.5, y1=0.5,
                          line=dict(color=LASER, width=width), opacity=alpha)
        fig.add_annotation(x=end / 2, y=0.5, showarrow=False, bgcolor="white",
                           text="<b> SCANNED </b>", font=dict(family=FONT, size=12, color=LASER))
    fig.update_layout(barmode="overlay", bargap=0, hoverlabel=dict(bgcolor=LASER, font_color="white"),
                      yaxis_showspikes=True, yaxis_spikemode="across", yaxis_spikecolor=LASER,
                      yaxis_spikethickness=3, yaxis_spikedash="solid", spikedistance=-1)
    return _frame(fig, 70, [0, end], [-0.05, 1.05])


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
