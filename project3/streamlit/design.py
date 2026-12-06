# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()    : 인트로 - 마트 정면. PUSH TO OPEN 을 누르면 문이 열리고 안으로 확대 (plotly 애니메이션)
#      sign()    : 왼쪽 위 카트 로고 간판 (선으로 그린 카트)
#      barcode() : 입구 바코드 그림. 마우스를 올리면 빨간 스캔선 (이동은 Scan 버튼)
#   2) 영수증 글자 도우미 (line, center)
# 속도: 같은 그림은 다시 만들지 않도록 @lru_cache 로 한 번 만든 그림을 재사용한다.
# ============================================================

from functools import lru_cache

import plotly.graph_objects as go

# 색상 (Shiny 앱과 같은 톤): 검정 바탕, 주황은 글자/테두리/밑줄에만 (주황으로 꽉 채우지 않기)
BLACK = "#000000"   # 왼쪽 바, 간판
BG = "#0B0B0B"      # 앱 바탕
CARD = "#161616"    # 카드, 벽
LINE = "#262626"    # 테두리, 줄눈
MUTED = "#8A8A8A"   # 흐린 글자
TEXT = "#EDEDED"    # 기본 글자
ORANGE = "#FF9900"
PAPER = "#EDEDE8"   # 영수증 종이, 바코드 라벨 (검정 위의 밝은 종이)
GLASS = "rgba(120,140,155,0.35)"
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
        shapes=fig.shapes, annotations=fig.annotations,
    )
    layout.update(fig.layout)     # 그림마다 바꾼 설정(예: 바코드 라벨 종이색)이 기본값을 덮어쓴다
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
WALL = CARD            # 건물 외벽 (밤의 검정 매장)
INSIDE = "#2E2822"     # 매장 안 (따뜻한 조명색, 바깥보다 밝게)
FULL = ([0, 100], [-10, 60])        # 처음 보이는 범위 (가로 100 : 세로 70, 아래쪽 -10~4 는 레드카펫 깔린 인도)
INNER = ([27.5, 72.5], [9, 40.5])   # 문이 열린 뒤 확대되는 범위 (진열대 3칸이 다 보이게, 같은 비율)
CARPET = "#A3171C"     # 레드카펫 (지우님 요청으로 여기에만 빨강)
GOLD = "#C9A66B"       # 카펫 테두리, 차단봉


def _split(items):
    """이모지 중 두 글자짜리(예: 🛏️ = 침대+변형기호)를 한 개로 묶어 나눈다."""
    out = []
    for ch in items:
        if ch == "\ufe0f" and out:
            out[-1] += ch
        else:
            out.append(ch)
    return out


def _poly(xs, ys, color, line=None, width=3):
    """채운 다각형 하나 (scatter fill='toself'). trace 라서 애니메이션으로 부드럽게 움직인다."""
    return go.Scatter(x=xs, y=ys, mode="lines", fill="toself", fillcolor=color, hoverinfo="skip",
                      line=dict(color=line or "rgba(0,0,0,0)", width=width if line else 0))


def _glass(x0, x1):
    """유리문 한 짝 = trace 3개: 유리, 주황 안전선(테두리만), 손잡이. (비스듬한 반사광은 없앰)"""
    out = [_poly([x0, x1, x1, x0, x0], [4, 4, 44, 44, 4], GLASS, "#4A4A4A")]
    out.append(_poly([x0 + 0.4, x1 - 0.4, x1 - 0.4, x0 + 0.4, x0 + 0.4],
                     [6.2, 6.2, 7.2, 7.2, 6.2], "rgba(0,0,0,0)", ORANGE, 1.5))       # 안전선 = 주황 테두리
    hx = x1 - 2 if x0 < 50 else x0 + 2                              # 손잡이는 가운데 쪽
    out.append(go.Scatter(x=[hx, hx], y=[17, 27], mode="lines", hoverinfo="skip",
                          line=dict(color=TEXT, width=5)))
    return out


def _moving(open_):
    """움직이는 부분: 문 두 짝(6개) + 센서 불. open_=True 면 열린 모습."""
    shift = 22 if open_ else 0
    sensor = go.Scatter(x=[50], y=[45.1], mode="markers", hoverinfo="skip",
                        marker=dict(size=10, color=ORANGE if open_ else "#4A4A4A"))
    return _glass(28 - shift, 50 - shift) + _glass(50 + shift, 72 + shift) + [sensor]


def _cart(fig, cx, cy, s, color, width=3.5):
    """도형으로 그린 쇼핑카트 로고 (이모지 아님, 속은 비우고 선만). cx, cy = 바구니 왼쪽 아래, s = 크기."""
    fig.add_shape(type="path", layer="above", line=dict(color=color, width=width),
                  path=f"M {cx},{cy + 2 * s} L {cx + 4.2 * s},{cy + 2 * s} "
                       f"L {cx + 3.6 * s},{cy} L {cx + 0.5 * s},{cy} Z")
    fig.add_shape(type="path", layer="above", line=dict(color=color, width=width),
                  path=f"M {cx - 1.2 * s},{cy + 2.9 * s} L {cx - 0.4 * s},{cy + 2.9 * s} "
                       f"L {cx},{cy + 2 * s}")
    for wx in (cx + 0.9 * s, cx + 3.2 * s):                                  # 바퀴 (작은 점)
        fig.add_shape(type="circle", layer="above", fillcolor=color, line_width=0,
                      x0=wx - 0.4 * s, x1=wx + 0.4 * s, y0=cy - 1.4 * s, y1=cy - 0.6 * s)


@lru_cache(maxsize=None)
def door(mobile=False):
    """밤의 마트 정면 (화면 가득, 문 앞에 레드카펫). 유리문의 PUSH TO OPEN 을 누르면 plotly 애니메이션으로
    1) 센서 불이 켜지고 문 두 짝이 부드럽게 벽 속으로 열리고  2) 불 켜진 매장 안(진열대)으로 확대된다.
    그 아래 Walk in 버튼으로 입장.
    움직임은 브라우저 안에서 plotly 가 처리한다 (서버 왕복 없음, 깜박임 없음).
    처음 한 번만 만들고 lru_cache 로 재사용한다.
    mobile=True (휴대폰): 그림 폭이 컴퓨터의 1/4 정도라 글자/이모지가 서로 겹친다
    -> 글자 크기를 0.3배로 줄이고, 작은 안내 글씨(선반 이름, 부제)는 빼고, 높이도 낮춘다."""
    S = 0.3 if mobile else 1.0

    def fs(n):                     # 글자 크기: 휴대폰이면 줄이되 7px 보다 작게는 안 함
        return max(7, round(n * S))

    fig = _Fig()

    # 매장 안: 따뜻한 벽/바닥, 천장 조명, 진열대 + 상품 이모지
    _rect(fig, 28, 72, 4, 44, INSIDE, layer="below")
    _rect(fig, 28, 72, 4, 9, "#3A332B", layer="below")                       # 바닥
    for lx in (36, 50, 64):
        _rect(fig, lx - 3, lx + 3, 42, 42.6, "#FFE7BF", layer="below")        # 조명
    xs, ys, texts, sizes = [], [], [], []
    for row, (name, items) in enumerate(SHELVES):
        y = 34 - row * 10.5
        _rect(fig, 30, 70, y - 0.8, y, "#55504A", layer="below")              # 선반 판
        xs.append(30.6); ys.append(y - 1.9); texts.append("" if mobile else name); sizes.append(fs(11))   # 선반 이름 (휴대폰은 생략)
        for k, item in enumerate(_split(items)):                              # 상품 이모지 6개
            xs.append(31.8 + k * 6.65); ys.append(y + 2.3); texts.append(item); sizes.append(fs(36))
    fig.add_trace(go.Scatter(x=xs, y=ys, mode="text", text=texts, hoverinfo="skip", textposition="middle right",
                             textfont=dict(family=FONT, size=sizes, color="#BDB5A8")))

    # 움직이는 부분 (trace 1~7): 유리문 두 짝, 센서 불
    # 벽은 layout 도형(layer="above")이라 문이 열리면 벽 뒤로 숨는다
    for t in _moving(False):
        fig.add_trace(t)

    # 바깥 벽 (문 양옆, 위)
    _rect(fig, 0, 28, 0, 46, WALL)
    _rect(fig, 72, 100, 0, 46, WALL)
    _rect(fig, 28, 72, 44, 46, WALL)
    for x0, x1 in ((0, 28), (72, 100)):                                      # 벽 줄눈
        for yy in range(6, 46, 5):
            fig.add_shape(type="line", x0=x0, x1=x1, y0=yy, y1=yy, layer="above",
                          line=dict(color=LINE, width=1))
    fig.add_shape(type="rect", x0=28, x1=72, y0=4, y1=44, layer="above",
                  line=dict(color="#3A3A3A", width=5))                       # 문틀

    # 양쪽 쇼윈도: 왼쪽 = 오늘의 포스터, 오른쪽 = 오늘의 차트
    for x0 in (5, 77):
        fig.add_shape(type="rect", x0=x0, x1=x0 + 18, y0=12, y1=38, fillcolor="#1C1C1C",
                      line=dict(color="#3A3A3A", width=3), layer="above")
    _rect(fig, 8, 20, 17, 33, PAPER, line=LINE)                              # 밝은 종이 포스터
    fig.add_annotation(x=14, y=30.6, text="<b>FRESH</b>" if mobile else "<b>FRESH DATA</b>", showarrow=False,
                       font=dict(family=FONT, size=fs(14), color="#111111"))
    fig.add_shape(type="line", x0=9.5, x1=18.5, y0=22.3, y1=22.3, layer="above",
                  line=dict(color="#9A9A9A", width=1))                       # 그래프 가로축
    fig.add_shape(type="line", x0=9.5, x1=9.5, y0=22.3, y1=28.6, layer="above",
                  line=dict(color="#9A9A9A", width=1))                       # 그래프 세로축
    trend = [(9.5, 23.4), (11.3, 24.6), (13.1, 24.0), (14.9, 26.0), (16.7, 25.3), (18.5, 27.9)]
    fig.add_shape(type="path", layer="above", line=dict(color="#111111", width=2.5),
                  path="M " + " L ".join(f"{x},{y}" for x, y in trend))     # 꺾은선 그래프
    fig.add_shape(type="circle", layer="above", fillcolor="#B36B00", line_width=0,
                  x0=18.1, x1=18.9, y0=27.3, y1=28.5)                        # 마지막 점만 주황
    fig.add_annotation(x=14, y=19.6, text="<b>DAILY</b>", showarrow=False, bordercolor=ORANGE,
                       borderwidth=1.5, borderpad=3, font=dict(family=FONT, size=fs(12), color="#B36B00"))
    _rect(fig, 80, 92, 17, 33, PAPER, line=LINE)                             # 밝은 종이 차트
    for k, h in enumerate((4, 7, 5, 10, 13)):                                # 작은 막대그래프
        if k == 4:                                                           # 마지막 막대만 주황 테두리
            _rect(fig, 81.6 + k * 2.1, 83.0 + k * 2.1, 19, 19 + h, "rgba(0,0,0,0)", line="#B36B00")
        else:
            _rect(fig, 81.6 + k * 2.1, 83.0 + k * 2.1, 19, 19 + h, "#555555")
    if not mobile:
        fig.add_annotation(x=86, y=34.5, text="TODAY'S CHART", showarrow=False,
                           font=dict(family=FONT, size=10, color=MUTED))

    # 동작 센서 상자 (불은 trace 라서 상자보다 위에 보이도록 상자는 아래층)
    _rect(fig, 46.5, 53.5, 44.4, 45.8, BLACK, layer="below")

    # 간판: 검정 바탕 + 주황 밑줄 한 줄 + 카트 로고 (선)
    _rect(fig, 0, 100, 46, 60, BLACK)
    fig.add_shape(type="line", x0=0, x1=100, y0=46.3, y1=46.3, layer="above",
                  line=dict(color=ORANGE, width=2))
    if mobile:
        _cart(fig, 8, 51.3, 1.25, ORANGE, width=1.5)                         # 휴대폰: 로고를 왼쪽 끝으로
    else:
        _cart(fig, 20.5, 51.3, 1.25, ORANGE)
    fig.add_annotation(x=52, y=54.4, showarrow=False,
                       text="<b>CART TO CHART MART</b>",
                       font=dict(family=FONT, size=fs(46), color=TEXT))
    if not mobile:
        fig.add_annotation(x=52, y=49.4, showarrow=False,
                           text="OPEN DAILY  ·  STATISTICAL GOODS  ·  EWHA",
                           font=dict(family=FONT, size=13, color=MUTED))

    # 인도 + 레드카펫 (문 앞에서 화면 아래로 넓어지는 사다리꼴 = 앞으로 뻗은 느낌)
    _rect(fig, 0, 100, -10, 4, "#121212")
    fig.add_shape(type="path", layer="above", fillcolor=CARPET, line=dict(color=GOLD, width=2),
                  path="M 42,4 L 58,4 L 69,-10 L 31,-10 Z")
    for side in (-1, 1):                                                     # 양쪽 금색 차단봉 + 줄
        posts = [(50 + side * (8 + (4 - y) * 11 / 14 + 2.5), y) for y in (1, -6)]
        for px_, py_ in posts:
            fig.add_shape(type="line", x0=px_, x1=px_, y0=py_, y1=py_ + 4.5, layer="above",
                          line=dict(color=GOLD, width=4))
            fig.add_shape(type="circle", layer="above", fillcolor=GOLD, line_width=0,
                          x0=px_ - 0.5, x1=px_ + 0.5, y0=py_ + 4.2, y1=py_ + 5.4)
        (x0, y0), (x1, y1) = posts
        fig.add_shape(type="path", layer="above", line=dict(color="#7A1013", width=4),
                      path=f"M {x0},{y0 + 4} Q {(x0 + x1) / 2},{(y0 + y1) / 2 + 1.5} {x1},{y1 + 4}")

    # 애니메이션: 장면 2개 (open = 문 열림, inside = 불 켜진 매장 안으로 확대)
    moving = list(range(1, 8))
    # 높이: 컴퓨터 680px (노트북 화면을 꽉 채우고 아래 WALK IN 버튼까지 한 화면에), 휴대폰 300px (가로 비율 맞춤)
    fig = _frame(fig, 300 if mobile else 680, *FULL)
    fig.frames = [go.Frame(name="open", data=_moving(True), traces=moving),
                  go.Frame(name="inside", layout=dict(xaxis=dict(range=INNER[0]),
                                                      yaxis=dict(range=INNER[1])))]
    fig.update_layout(updatemenus=[dict(            # PUSH TO OPEN: 검정 버튼 + 주황 테두리/글자
        type="buttons", showactive=False, x=0.5, y=0.16, xanchor="center", yanchor="middle",
        bgcolor=BLACK, bordercolor=ORANGE, borderwidth=1.5,
        font=dict(family=FONT, size=fs(15), color=ORANGE),
        pad=dict(l=4, r=4, t=2, b=2) if mobile else dict(l=14, r=14, t=6, b=6),
        buttons=[dict(label="<b>PUSH TO OPEN</b>", method="animate",
                      args=[["open", "inside"], dict(frame=dict(duration=1300, redraw=False),
                                                     transition=dict(duration=1200, easing="cubic-in-out"),
                                                     mode="immediate")])])])
    return fig


@lru_cache(maxsize=None)
def sign():
    """왼쪽 위 작은 간판: 주황 선 카트 로고 + 팀 이름 Cart To Chart (과제: 앱 제목 = 팀 이름). 한 번만 만든다."""
    fig = _Fig()
    _cart(fig, 9, 5.2, 4.2, ORANGE, width=2.5)
    fig.add_annotation(x=34, y=13.5, text="<b>CART TO</b>", showarrow=False, xanchor="left",
                       font=dict(family=FONT, size=17, color=TEXT))
    fig.add_annotation(x=34, y=6, text="<b>CHART</b>", showarrow=False, xanchor="left",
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
    """밝은 종이 라벨 위의 바코드 (그림 전용, 클릭은 아래 Scan 버튼이 받는다).
    마우스를 올리면 빨간 스캔선이 가로로 생긴다 (plotly spike 선, 브라우저에서 바로).
    Scan 을 누르면 done=True 그림(빨간 선 + SCANNED)으로 바뀐 뒤 그 페이지로 이동."""
    xs, ws, end = _bars(code + code[::-1])
    fig = _Fig()
    # 투명한 점 줄 : 바코드 어디에 마우스를 대도 가운데 높이에서 빨간 선이 생긴다
    px = [end * k / 40 for k in range(41)]
    fig.add_trace(go.Scatter(x=px, y=[0.5] * 41, mode="markers", marker=dict(size=26, opacity=0),
                             hoverinfo="none"))
    fig.add_trace(go.Bar(x=xs, y=[1] * len(xs), width=ws, base=[0] * len(xs),
                         marker=dict(color="#111111"), hoverinfo="skip"))
    if done:
        for width, alpha in ((10, 0.18), (2.5, 1)):
            fig.add_shape(type="line", x0=0, x1=end, y0=0.5, y1=0.5,
                          line=dict(color=LASER, width=width), opacity=alpha)
        fig.add_annotation(x=end / 2, y=0.5, showarrow=False, bgcolor=PAPER,
                           text="<b> SCANNED </b>", font=dict(family=FONT, size=12, color=LASER))
    fig.update_layout(barmode="overlay", bargap=0, hoverlabel=dict(bgcolor=LASER, font_color="white"),
                      paper_bgcolor=PAPER, plot_bgcolor=PAPER,             # 밝은 라벨 종이
                      margin=dict(l=6, r=6, t=8, b=8),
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


# ------------------------------------------------------------
# 3) 카트 캐릭터 (Data 1+2 페이지) - plotly 도형으로 직접 그림 (그림 파일, HTML 없음)
# ------------------------------------------------------------
BODY = "#F5B942"      # 캐릭터 몸 (따뜻한 노랑)
BODY_LINE = "#B9771A"
INK = "#2A1E12"       # 눈, 입
CHEEK = "#F28B82"     # 볼
BUBBLE = "#F3E6D3"    # 말풍선 (밝은 종이색)


def _mascot(fig, x, y, s, wink=False, magnifier=True):
    """카트 캐릭터 한 마리. (x, y) = 바구니 왼쪽 아래, s = 크기 배율.
    바구니(사다리꼴) + 손잡이 + 바퀴 + 눈(반짝임) + 볼 + 웃는 입 + (돋보기 또는 주먹)."""
    def P(px_, py_):                      # 캐릭터 안의 좌표 -> 그림 좌표
        return x + px_ * s, y + py_ * s
    def path(points, close=True):
        d = "M " + " L ".join(f"{a},{b}" for a, b in (P(*p) for p in points))
        return d + (" Z" if close else "")
    # 손잡이
    fig.add_shape(type="path", path=path([(-14, 50), (-4, 50), (2, 40)], close=False),
                  line=dict(color=BODY_LINE, width=6))
    # 바구니 몸 + 칸살
    fig.add_shape(type="path", path=path([(0, 40), (64, 40), (56, 0), (8, 0)]),
                  fillcolor=BODY, line=dict(color=BODY_LINE, width=3))
    for gx in (20, 32, 44):
        x0, y0 = P(gx, 38); x1, y1 = P(gx - 2 if gx < 32 else gx + 2 if gx > 32 else gx, 2)
        fig.add_shape(type="line", x0=x0, y0=y0, x1=x1, y1=y1, line=dict(color="rgba(185,119,26,.35)", width=2))
    # 바퀴
    for wx in (14, 50):
        cx, cy = P(wx, -7)
        r = 5 * s
        fig.add_shape(type="circle", x0=cx - r, x1=cx + r, y0=cy - r, y1=cy + r,
                      fillcolor=INK, line=dict(color=ORANGE, width=2))
    # 눈 (오른쪽 눈은 윙크면 곡선)
    for i, ex in enumerate((22, 42)):
        cx, cy = P(ex, 24)
        if wink and i == 1:
            fig.add_shape(type="path", path=f"M {cx - 4 * s},{cy} Q {cx},{cy + 5 * s} {cx + 4 * s},{cy}",
                          line=dict(color=INK, width=3.5))
            continue
        r = 5 * s
        fig.add_shape(type="circle", x0=cx - r, x1=cx + r, y0=cy - r * 1.15, y1=cy + r * 1.15, fillcolor=INK, line_width=0)
        h = 1.7 * s
        fig.add_shape(type="circle", x0=cx + 0.5 * s, x1=cx + 0.5 * s + 2 * h, y0=cy + 1 * s, y1=cy + 1 * s + 2 * h,
                      fillcolor="white", line_width=0)
    # 볼
    for bx in (13, 51):
        cx, cy = P(bx, 15)
        fig.add_shape(type="circle", x0=cx - 4 * s, x1=cx + 4 * s, y0=cy - 2.4 * s, y1=cy + 2.4 * s,
                      fillcolor=CHEEK, opacity=.75, line_width=0)
    # 웃는 입 (반달)
    mx, my = P(32, 15)
    fig.add_shape(type="path", path=f"M {mx - 5 * s},{my} Q {mx},{my - 9 * s} {mx + 5 * s},{my} Z",
                  fillcolor="#8C2F1F", line=dict(color=INK, width=2))
    if magnifier:                         # 오른손에 돋보기
        hx, hy = P(66, 26)
        gx, gy = P(80, 38)
        fig.add_shape(type="line", x0=P(58, 20)[0], y0=P(58, 20)[1], x1=hx, y1=hy, line=dict(color=BODY_LINE, width=6))
        fig.add_shape(type="line", x0=hx, y0=hy, x1=gx - 5 * s, y1=gy - 5 * s, line=dict(color="#555", width=6))
        r = 9 * s
        fig.add_shape(type="circle", x0=gx - r, x1=gx + r, y0=gy - r, y1=gy + r,
                      fillcolor="rgba(160,200,230,.35)", line=dict(color="#DDDDDD", width=4))
    else:                                 # 주먹 쥐고 응원
        fx, fy = P(70, 34)
        fig.add_shape(type="line", x0=P(58, 20)[0], y0=P(58, 20)[1], x1=fx, y1=fy, line=dict(color=BODY_LINE, width=6))
        fig.add_shape(type="circle", x0=fx - 4 * s, x1=fx + 4 * s, y0=fy - 4 * s, y1=fy + 4 * s,
                      fillcolor="white", line=dict(color=INK, width=2))


def _sparks(fig, x, y, s):
    """캐릭터 머리 위 반짝 선 3개."""
    for dx, dy in ((-6, 4), (0, 7), (6, 4)):
        fig.add_shape(type="line", x0=x + dx * s * .4, y0=y + dy * s * .4, x1=x + dx * s, y1=y + dy * s,
                      line=dict(color=ORANGE, width=4))


@lru_cache(maxsize=None)
def hero_art():
    """Data 1+2 배너 그림: 돋보기를 든 카트 캐릭터 + 점점 오르다 튀는 막대와 선 + 말풍선."""
    fig = _Fig()
    hs = [12, 18, 24, 30, 38, 52]                          # 막대 높이 (끝에서 튐)
    for i, h in enumerate(hs):
        x0 = 62 + i * 9
        _rect(fig, x0, x0 + 6, 4, 4 + h, ORANGE if i == len(hs) - 1 else "#5A5148")
    xs = [65 + i * 9 for i in range(len(hs))]
    ys = [4 + h + 6 for h in hs]
    fig.add_trace(go.Scatter(x=xs, y=ys, mode="lines+markers", hoverinfo="skip",
                             line=dict(color=ORANGE, width=4), marker=dict(size=9, color=ORANGE)))
    fig.add_trace(go.Scatter(x=[xs[-1]], y=[ys[-1]], mode="markers", hoverinfo="skip",
                             marker=dict(size=26, color="rgba(255,153,0,.3)")))
    fig.add_shape(type="line", x0=56, x1=118, y0=4, y1=4, line=dict(color="#777", width=2))
    _mascot(fig, 6, 10, 0.72)
    _sparks(fig, 30, 50, 1.4)
    # 가로세로 같은 비율 (원이 찌그러지지 않게)
    fig.update_layout(yaxis=dict(visible=False, fixedrange=True, range=[-6, 70], scaleanchor="x"))
    return _frame(fig, 300, [0, 120], [-6, 70])


@lru_cache(maxsize=None)
def cheer_art():
    """How it works 옆: 윙크하며 응원하는 카트 캐릭터 + 말풍선."""
    fig = _Fig()
    fig.add_shape(type="rect", x0=2, x1=62, y0=14, y1=44, fillcolor=BUBBLE, line_width=0, layer="below")
    fig.add_shape(type="path", path="M 54,18 L 66,10 L 58,24 Z", fillcolor=BUBBLE, line_width=0)
    fig.add_annotation(x=32, y=29, showarrow=False, text="<b>Turn search data<br>into smarter<br>decisions!</b>",
                       font=dict(family=FONT, size=15, color="#1A1A1A"))
    _mascot(fig, 70, 6, 0.42, wink=True, magnifier=False)
    _sparks(fig, 84, 34, 1.1)
    fig.update_layout(yaxis=dict(visible=False, fixedrange=True, range=[-2, 50], scaleanchor="x"))
    return _frame(fig, 220, [0, 105], [-2, 50])
