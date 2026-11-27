# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()        : 인트로 - 마트 유리 자동문이 양쪽으로 열리는 장면 (진열대에 상품 이모지)
#   2) index_tabs()  : 왼쪽 인덱스 탭 = 페이지 이동 메뉴 (탭을 누르면 이동)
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


def _frame(fig, height, xr, yr):
    fig.update_layout(
        height=height, margin=dict(l=0, r=0, t=0, b=0),
        paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)",
        showlegend=False, dragmode=False, hovermode="closest",
        xaxis=dict(visible=False, fixedrange=True, range=xr),
        yaxis=dict(visible=False, fixedrange=True, range=yr),
    )
    return fig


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


@lru_cache(maxsize=None)
def door():
    """마트 자동문 (화면 가득). 간판의 PUSH TO OPEN 버튼을 누르면
    plotly 애니메이션으로 문 두 짝이 1.8초 동안 부드럽게 양옆으로 열린다.
    입장은 그림 아래 Walk in 버튼으로 한다."""
    fig = go.Figure()

    # [0] 매장 안 전체를 덮는 투명 막대 : 여기를 누르면 입장
    fig.add_trace(go.Bar(x=[50], y=[52], base=[4], width=[50],
                         marker=dict(color="rgba(255,255,255,0.001)"),
                         hovertemplate="Walk in<extra></extra>"))
    # [1] 진열대 상품 (이모지)
    # 상품과 선반 이름표를 한 글자 그래프에 담는다 (문짝이 그 위를 덮도록 문보다 먼저 그림)
    xs, ys, texts, sizes = [], [], [], []
    for row, (name, items) in enumerate(SHELVES):
        y = 44 - row * 15
        _rect(fig, 26.5, 73.5, y - 1.2, y, EDGE, layer="below")             # 선반 판
        xs.append(50); ys.append(y - 3.3); texts.append(name); sizes.append(13)   # 이름표
        for k, item in enumerate(_split(items)):
            xs.append(29.6 + k * 8.15); ys.append(y + 4.6); texts.append(item); sizes.append(44)
    fig.add_trace(go.Scatter(x=xs, y=ys, mode="text", text=texts, hoverinfo="skip",
                             textfont=dict(family=FONT, size=sizes, color=NAVY_3)))

    # [2][3] 유리문 두 짝, [4][5] 손잡이 : 다각형(fill="toself")이라 위치가 부드럽게 움직인다
    def panel(x0, x1):
        return go.Scatter(x=[x0, x1, x1, x0, x0], y=[4, 4, 56, 56, 4], mode="lines",
                          fill="toself", fillcolor="rgba(191,211,224,0.93)",
                          line=dict(color=NAVY_3, width=2), hoverinfo="skip")

    def handle(x):
        return go.Scatter(x=[x, x], y=[24, 36], mode="lines",
                          line=dict(color=NAVY, width=6), hoverinfo="skip")

    def label(text, color):
        return go.Scatter(x=[50], y=[1.6], mode="text", text=[text], hoverinfo="skip",
                          textfont=dict(family=FONT, size=16, color=color))

    closed = [panel(25, 50), panel(50, 75), handle(47.5), handle(52.5),
              label("PRESS  PUSH TO OPEN  ON THE SIGN", NAVY_3)]
    opened = [panel(-1, 24), panel(76, 101), handle(21.5), handle(78.5),
              label("WELCOME  ·  PRESS  WALK IN  BELOW", ORANGE)]
    fig.add_traces(closed)
    fig.frames = [go.Frame(name="open", data=opened, traces=[2, 3, 4, 5, 6])]

    # 문틀, 간판, 바닥
    fig.add_shape(type="rect", x0=25, x1=75, y0=4, y1=56, line=dict(color=NAVY, width=4), layer="above")
    _rect(fig, 25, 75, 58, 72, NAVY)
    _rect(fig, 25, 75, 56.5, 58, ORANGE)
    fig.add_annotation(x=50, y=67.5, showarrow=False, text="<b>CART TO CHART MART</b>",
                       font=dict(family=FONT, size=40, color="white"))
    _rect(fig, 25, 75, -1, 0.3, NAVY_3)

    # 간판 아래쪽의 문 여는 버튼 (plotly 기본 애니메이션 버튼)
    fig.update_layout(updatemenus=[dict(
        type="buttons", showactive=False, x=0.5, y=0.835, xanchor="center", yanchor="middle",
        bgcolor=ORANGE, bordercolor=NAVY, borderwidth=2,
        font=dict(family=FONT, size=15, color=NAVY), pad=dict(l=14, r=14, t=6, b=6),
        buttons=[dict(label="<b>PUSH TO OPEN</b>", method="animate",
                      args=[["open"], dict(frame=dict(duration=1800, redraw=False),
                                           transition=dict(duration=1800, easing="cubic-in-out"),
                                           mode="immediate")])],
    )])
    return _frame(fig, 640, [25, 75], [-1, 72])


def _split(items):
    """이모지 중 두 글자짜리(예: 🛏️ = 침대+변형기호)를 한 개로 묶어 나눈다."""
    out = []
    for ch in items:
        if ch == "\ufe0f" and out:
            out[-1] += ch
        else:
            out.append(ch)
    return out


# ------------------------------------------------------------
# 2) 왼쪽 인덱스 탭
# ------------------------------------------------------------
def _tab_path(x0, x1, yb, yt, slant, r, c=0.12):
    """둥근 사다리꼴 탭 모양 (SVG path). 등(x0) 쪽이 넓고 바깥(x1) 쪽이 좁으며 모서리가 둥글다."""
    a, b = yb + slant, yt - slant              # 바깥쪽 아래/위 끝
    return (f"M {x0},{yb} L {x1 - r},{a} Q {x1},{a} {x1},{a + c} "
            f"L {x1},{b - c} Q {x1},{b} {x1 - r},{b} L {x0},{yt} Z")


@lru_cache(maxsize=None)
def index_tabs(labels, current):
    """labels: 탭 이름(튜플), current: 지금 페이지 번호.
    파일철 등(왼쪽 남색 띠)에 둥근 사다리꼴 인덱스 탭이 오른쪽으로 튀어나온 모양.
    지금 페이지 탭만 주황색이고 더 길게 나온다."""
    n = len(labels)
    fig = go.Figure()
    ys = [n - 1 - i for i in range(n)]                       # 위에서 아래로
    lengths = [80 + 2 * i for i in range(n)]
    lengths[current] += 10
    for i, y in enumerate(ys):
        color = ORANGE if i == current else (NAVY if i % 2 == 0 else NAVY_2)
        fig.add_shape(type="path", path=_tab_path(10, lengths[i], y - 0.4, y + 0.4, 0.1, 6),
                      fillcolor=color, line=dict(color=PAPER, width=1.5), layer="below")
        fig.add_annotation(x=17, y=y, text=labels[i], showarrow=False, xanchor="left",
                           font=dict(family=FONT, size=15, color=NAVY if i == current else "white"))
    # 클릭용 투명 막대 (탭 자리와 같은 위치)
    fig.add_trace(go.Bar(y=ys, x=lengths, base=[10] * n, orientation="h", width=0.8,
                         marker=dict(color="rgba(0,0,0,0.001)"), customdata=labels,
                         hovertemplate="Open %{customdata}<extra></extra>"))
    _rect(fig, 0, 11, -0.6, n - 0.4, NAVY)                   # 파일철 등
    for k in range(1, 4):                                    # 등에 겹친 종이 줄
        fig.add_shape(type="line", x0=2.5 * k, x1=2.5 * k, y0=-0.5, y1=n - 0.5,
                      line=dict(color=NAVY_3, width=1))
    return _frame(fig, 66 * n, [0, 100], [-0.6, n - 0.4])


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
    fig = go.Figure()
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
