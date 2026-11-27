# ============================================================
# design.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# 앱의 "그림" 부분만 모은 파일. 전부 plotly 로 그린다 (HTML/CSS/JS 없음).
#   1) index_folder()  : 위쪽 인덱스 파일(아코디언 파일철) 탭 = 페이지 이동 메뉴
#   2) barcode()       : 영수증 바코드. 누르면 빨간 스캔선이 가운데로 그어진다
#   3) 영수증 글자 도우미 (line, center)
# plotly 그림에서 막대를 클릭하면 st.plotly_chart(on_select="rerun") 가
# "어떤 막대를 눌렀는지"를 돌려주므로, 그걸로 페이지를 바꾼다.
# ============================================================

import plotly.graph_objects as go

# 아마존 색상: 남색이 기본, 주황은 포인트(현재 위치, 스캔 성공)에만
NAVY = "#232F3E"
NAVY_2 = "#37475A"
NAVY_3 = "#4A5B70"
NAVY_4 = "#64768C"
ORANGE = "#FF9900"
PAPER = "#F5F5F3"
POCKET = "#E4E4E0"
EDGE = "#C9C9C3"
LASER = "#E3262E"   # 바코드 스캐너 빨간 선 (여기에만 빨강을 쓴다)
MONO = "Courier New, monospace"

# 그림을 움직이지 않게 고정하는 공통 설정 (확대/드래그/툴바 끔)
FIXED = dict(displayModeBar=False, scrollZoom=False, doubleClick=False)


def _frame(fig, height):
    fig.update_layout(
        height=height, margin=dict(l=0, r=0, t=0, b=0),
        paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)",
        showlegend=False, dragmode=False, hovermode="closest",
        xaxis=dict(visible=False, fixedrange=True),
        yaxis=dict(visible=False, fixedrange=True),
    )
    return fig


# ------------------------------------------------------------
# 1) 인덱스 파일
# ------------------------------------------------------------
def index_folder(labels, current):
    """labels: 탭 이름 목록, current: 지금 보고 있는 탭 번호.
    뒤쪽 칸막이가 왼쪽에서 오른쪽으로 갈수록 조금씩 높아지는 파일철 모양."""
    n = len(labels)
    gap = 100 / n
    xs = [gap * i + gap / 2 for i in range(n)]
    bases = [33 + 2.5 * i for i in range(n)]          # 칸막이 높이 (오른쪽으로 갈수록 높은 계단)
    bases[current] += 3                              # 지금 페이지 칸막이는 살짝 올라옴
    colors = [NAVY, NAVY_2, NAVY_3, NAVY_4, NAVY_2][:n]
    colors = [ORANGE if i == current else c for i, c in enumerate(colors)]
    text_colors = [NAVY if i == current else "white" for i in range(n)]

    fig = go.Figure()

    # 칸막이(얇은 투명 판) : 탭 아래로 이어지는 선
    for i in range(n):
        fig.add_shape(type="rect", x0=1, x1=99, y0=bases[i] - 9, y1=bases[i],
                      fillcolor="white", opacity=0.55,
                      line=dict(color=EDGE, width=1), layer="below")

    # 색깔 탭 (클릭하면 그 페이지로 이동)
    fig.add_trace(go.Bar(
        x=xs, y=[10] * n, base=bases, width=gap * 0.74,
        marker=dict(color=colors, line=dict(width=0)),
        text=labels, textposition="inside", insidetextanchor="middle",
        textfont=dict(family=MONO, size=14, color=text_colors),
        customdata=labels, hovertemplate="Open %{customdata}<extra></extra>",
    ))

    # 앞 주머니(파일철 앞면) + 가운데 잠금 고리
    fig.add_shape(type="rect", x0=0, x1=100, y0=0, y1=30,
                  fillcolor=POCKET, line=dict(color=EDGE, width=1.5), layer="above")
    fig.add_shape(type="rect", x0=47, x1=53, y0=24, y1=31,
                  fillcolor="white", line=dict(color=EDGE, width=1.5), layer="above")
    fig.add_annotation(x=50, y=13, showarrow=False,
                       text="CART TO CHART MART  ·  TEAM FILE  ·  PROJECT 3",
                       font=dict(family=MONO, size=13, color=NAVY_3))

    fig.update_layout(barcornerradius=5)
    fig.update_xaxes(range=[0, 100])
    fig.update_yaxes(range=[0, 58])
    return _frame(fig, 180)


# ------------------------------------------------------------
# 2) 바코드
# ------------------------------------------------------------
def _bars(code):
    """숫자 코드로 바코드 막대 위치/굵기를 만든다 (같은 코드 -> 항상 같은 모양)."""
    xs, ws, x = [], [], 4
    for k, ch in enumerate(code):
        d = int(ch)
        for w in (1 + d % 3, 1 + (d + k) % 2):       # 숫자마다 막대 2개
            xs.append(x + w / 2)
            ws.append(w * 0.8)
            x += w + 0.6 + 0.6 * (d % 2)
    return xs, ws, x + 4


def barcode(code, scan=0.0, done=False):
    """scan: 빨간 스캔선이 그어진 정도(0~1). done=True 면 '스캔 완료' 표시."""
    xs, ws, end = _bars(code + code[::-1])   # 숫자를 앞뒤로 이어 막대를 촘촘하게
    fig = go.Figure()

    # 투명한 큰 막대 : 바코드 어디를 눌러도 클릭이 잡히게 하는 판
    fig.add_trace(go.Bar(x=[end / 2], y=[1], width=[end], base=[0],
                         marker=dict(color="rgba(0,0,0,0.001)"),
                         hovertemplate="Scan to enter<extra></extra>"))
    # 바코드 막대
    fig.add_trace(go.Bar(x=xs, y=[1] * len(xs), width=ws, base=[0] * len(xs),
                         marker=dict(color=NAVY), hoverinfo="skip"))

    # 빨간 스캔선 : 가운데에서 양쪽으로 퍼지며 바코드를 가로지른다
    if scan > 0:
        mid, half = end / 2, end / 2 * scan
        fig.add_shape(type="line", x0=mid - half, x1=mid + half, y0=0.5, y1=0.5,
                      line=dict(color=LASER, width=10), opacity=0.18)
        fig.add_shape(type="line", x0=mid - half, x1=mid + half, y0=0.5, y1=0.5,
                      line=dict(color=LASER, width=2.5))
    if done:
        fig.add_annotation(x=end / 2, y=0.5, showarrow=False, bgcolor=PAPER,
                           text=" SCANNED ", font=dict(family=MONO, size=12, color=LASER))

    fig.update_layout(barmode="overlay", bargap=0)
    fig.update_xaxes(range=[0, end])
    fig.update_yaxes(range=[-0.05, 1.05])
    return _frame(fig, 70)


# ------------------------------------------------------------
# 3) 영수증 글자 도우미
# ------------------------------------------------------------
W = 38  # 영수증 한 줄의 글자 수


def line(left, right="", width=W):
    """왼쪽 글자와 오른쪽 글자 사이를 점으로 채워 width 글자 한 줄을 만든다."""
    dots = "." * max(1, width - len(left) - len(right))
    return f"{left}{dots}{right}" if right else left


def center(text, width=W):
    return text.center(width)
