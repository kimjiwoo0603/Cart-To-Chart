# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) door()        : 인트로 - 마트 유리 자동문이 양쪽으로 열리는 장면 (한 장면 = 한 그림)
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
@lru_cache(maxsize=None)
def door(opened):
    """opened: 문이 열린 정도 0~1. 0이면 닫힘, 1이면 활짝 열림.
    가운데(x=50)에서 왼쪽 문은 왼쪽으로, 오른쪽 문은 오른쪽으로 벽 뒤로 밀려 들어간다."""
    fig = go.Figure()
    # 매장 안 (문 뒤에 보이는 진열대)
    _rect(fig, 25, 75, 4, 56, "#FFFFFF", layer="below")
    shelf_colors = [ORANGE, NAVY_3, "#8A96A3", NAVY_2, ORANGE, "#8A96A3"]
    for row, y in enumerate((14, 28, 42)):
        _rect(fig, 29, 71, y - 1, y, EDGE, layer="below")                 # 선반 판
        for k in range(6):                                                # 선반 위 상품 상자
            x = 30.5 + k * 6.8
            _rect(fig, x, x + 5, y, y + 6 + (k + row) % 3, shelf_colors[(k + row) % 6], layer="below")
    # 문짝 2개 (유리) : 열린 만큼 바깥으로 이동
    shift = 25 * opened
    for x0, x1, handle in ((25 - shift, 50 - shift, 47.5 - shift), (50 + shift, 75 + shift, 52.5 + shift)):
        _rect(fig, x0, x1, 4, 56, GLASS, line=NAVY_3, opacity=0.9)
        fig.add_shape(type="line", x0=handle, x1=handle, y0=24, y1=36,
                      line=dict(color=NAVY, width=4))
    # 벽 (밀려 들어간 문을 가린다)
    _rect(fig, 0, 25, 0, 60, "#DCDCD6")
    _rect(fig, 75, 100, 0, 60, "#DCDCD6")
    # 문틀 + 간판 + 센서 불빛
    fig.add_shape(type="rect", x0=25, x1=75, y0=4, y1=56, line=dict(color=NAVY, width=3), layer="above")
    _rect(fig, 10, 90, 58, 74, NAVY)
    _rect(fig, 10, 90, 57, 58.5, ORANGE)
    fig.add_annotation(x=50, y=66, showarrow=False, text="<b>CART TO CHART MART</b>",
                       font=dict(family=FONT, size=24, color="white"))
    sensor = ORANGE if opened > 0 else "#8A96A3"
    fig.add_shape(type="circle", x0=48.8, x1=51.2, y0=59.5, y1=61.5 + 0.5,
                  fillcolor=sensor, line=dict(width=0))
    fig.add_annotation(x=50, y=1.5, showarrow=False,
                       text="AUTOMATIC DOOR" if opened < 1 else "<b>WELCOME · COME ON IN</b>",
                       font=dict(family=FONT, size=13, color=NAVY_3 if opened < 1 else ORANGE))
    # 바닥
    _rect(fig, 0, 100, -2, 0, NAVY_3)
    return _frame(fig, 380, [0, 100], [-2, 75])


# ------------------------------------------------------------
# 2) 왼쪽 인덱스 탭
# ------------------------------------------------------------
@lru_cache(maxsize=None)
def index_tabs(labels, current):
    """labels: 탭 이름(튜플), current: 지금 페이지 번호.
    왼쪽 파일철 등(남색 띠)에서 탭이 오른쪽으로 튀어나온 모양. 아래로 갈수록 조금씩 더 길다."""
    n = len(labels)
    ys = list(range(n))[::-1]                          # 위에서 아래로
    lengths = [78 + 3 * i for i in range(n)]
    lengths[current] += 8                              # 지금 페이지 탭은 더 튀어나옴
    colors = [ORANGE if i == current else (NAVY if i % 2 == 0 else NAVY_2) for i in range(n)]
    text_colors = [NAVY if i == current else "white" for i in range(n)]

    fig = go.Figure(go.Bar(
        y=ys, x=lengths, base=[6] * n, orientation="h", width=0.72,
        marker=dict(color=colors, line=dict(width=0)),
        text=[f"  {t}" for t in labels], textposition="inside", insidetextanchor="start",
        textfont=dict(family=FONT, size=15, color=text_colors),
        customdata=labels, hovertemplate="Open %{customdata}<extra></extra>",
    ))
    _rect(fig, 0, 7, -0.6, n - 0.4, NAVY)              # 파일철 등
    fig.update_layout(barcornerradius=6)
    return _frame(fig, 62 * n, [0, 100], [-0.6, n - 0.4])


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
