# ============================================================
# eot.py  (Project 3 - Streamlit, 담당: 김지우)
# ------------------------------------------------------------
# Data 1 (리뷰), Data 2 (10년 검색량), Data 1+2 (최종 인사이트 + 토이) 에 쓰는
# 데이터 읽기, 계산 함수, 그래프를 모은 파일. 페이지 화면은 app.py 에 있다.
# 내용과 숫자는 Shiny 앱(project3/shiny/R/tab_data1.R, tab_data2.R, tab_insight.R)과 같다.
#   - 리뷰 분류기: 노트북 13 의 TF-IDF + 로지스틱 회귀를 그대로 계산 (eot_clf_model.csv)
#   - STL: Shiny(R stl) 에서 계산해 저장한 trends10y_stl.csv 를 읽기만 함 (두 앱 숫자 동일)
# 규칙: Python 만 (HTML/JS 없음). 그래프는 plotly.
# 속도: 파일은 @st.cache_data 로 처음 한 번만 읽는다.
# ============================================================

import math
import re
from pathlib import Path

import numpy as np
import pandas as pd
import plotly.graph_objects as go
import streamlit as st
from plotly.subplots import make_subplots

HERE = Path(__file__).parent
ORANGE, GREY, DARK, TEXT = "#FF9900", "#9AA3AD", "#5A5A5A", "#EDEDED"
COL = {"2019": GREY, "2020": ORANGE}

NAMES = {"TOILET_PAPER": "Toilet paper", "SURFACE_CLEANING_WIPE": "Wipes", "PUZZLES": "Puzzles",
         "BAKING_PAN": "Baking pan", "BLANKET": "Blanket", "DRINKING_CUP": "Cup"}
GROUP = {"TOILET_PAPER": "Stockpile", "SURFACE_CLEANING_WIPE": "Stockpile", "PUZZLES": "Stay-home hobby",
         "BAKING_PAN": "Stay-home hobby", "BLANKET": "Steady", "DRINKING_CUP": "Steady"}
GROUP_COL = {"Stockpile": GREY, "Stay-home hobby": ORANGE, "Steady": "#4A4A4A"}
PHASES = {"pre8": "8 weeks before", "spike4": "Spike (4 weeks)", "post5_16": "5-16 weeks after",
          "post17_30": "17-30 weeks after"}


def label(pt):
    return f"{NAMES[pt]}  ({GROUP[pt]})"


# ---------------- 데이터 (한 번만 읽기) ----------------
@st.cache_data
def load():
    r = lambda f, **kw: pd.read_csv(HERE / "data" / f, **kw)
    d = {
        "weekly": r("eot_weekly.csv", parse_dates=["week"]),
        "windows": r("eot_windows.csv", parse_dates=["spike_start", "spike_end"]),
        "phases": r("eot_phases.csv"),
        "reg": r("eot_phase_regression.csv"),
        "winter": r("eot_winter.csv"),
        "content": r("eot_post_content.csv"),
        "complain": r("eot_complaints.csv"),
        "quotes": r("eot_vader_quotes.csv"),
        "perf": r("eot_clf_perf.csv"),
        "words": r("eot_clf_words.csv"),
        "stl": r("trends10y_stl.csv", parse_dates=["month"]),
    }
    w = d["weekly"]
    w["year"] = w["week"].dt.year.astype(str)
    w["day"] = w["week"].dt.dayofyear
    return d


@st.cache_resource
def model():
    """분류기: 단어 73,550개의 idf 와 계수. 'null', 'nan' 같은 단어가 빈칸으로 읽히지 않게 keep_default_na=False."""
    m = pd.read_csv(HERE / "data" / "eot_clf_model.csv", keep_default_na=False)
    b0, b0_star = float(m.loc[0, "coef"]), float(m.loc[0, "coef_star"])
    m = m.iloc[1:].astype({"idf": float, "coef": float, "coef_star": float}).set_index("term")
    return m, b0, b0_star


@st.cache_resource
def nrc():
    n = pd.read_csv(HERE / "data" / "eot_nrc_emotion.csv", keep_default_na=False)
    return n.groupby("word")["emotion"].apply(set).to_dict()


# ---------------- 리뷰 한 개 점수 (Try it yourself, 2단계 예시) ----------------
def score(text):
    """노트북 13 의 TF-IDF + 로지스틱 회귀 (Shiny d1_score 와 같은 계산).
    1) 소문자, 두 글자 이상 단어  2) 한 단어 + 두 단어 묶음  3) TF-IDF = (1 + log 횟수) x idf, 길이 1
    4) 부정 확률 = 1 / (1 + e^-(절편 + 합))   5) 예상 별점 = 절편 + 합 (1~5로 자름)"""
    m, b0, b0_star = model()
    tok = re.findall(r"\b\w\w+\b", text.lower())
    grams = tok + [f"{a} {b}" for a, b in zip(tok, tok[1:])]
    tf = pd.Series(grams).value_counts() if grams else pd.Series(dtype=float)
    hit = m.loc[m.index.intersection(tf.index)].copy()
    if hit.empty:
        return 1 / (1 + math.exp(-b0)), b0_star, hit.assign(contrib=[])
    w = (1 + np.log(tf[hit.index].astype(float))) * hit["idf"]
    w = w / math.sqrt((w ** 2).sum())
    hit["contrib"] = w * hit["coef"]
    p = 1 / (1 + math.exp(-(b0 + hit["contrib"].sum())))
    star = min(5, max(1, b0_star + (w * hit["coef_star"]).sum()))
    return p, star, hit.reindex(hit["contrib"].abs().sort_values(ascending=False).index)


EMOTIONS = ["anger", "disgust", "fear", "sadness", "surprise", "anticipation", "trust", "joy"]
NEGATORS = {"not", "no", "never", "don't", "dont", "didn't", "doesn't", "isn't", "wasn't", "won't",
            "can't", "cannot", "aren't", "weren't", "hardly"}


def emotions(text):
    """NRC 감정 사전으로 감정 단어 세기. not, never 등 바로 뒤 1~2단어는 세지 않음."""
    lex = nrc()
    tok = re.findall(r"[a-z']+", text.lower())
    rows, pos, neg = {e: [] for e in EMOTIONS}, [], []
    for i, t in enumerate(tok):
        if i > 0 and NEGATORS & set(tok[max(0, i - 2):i]):
            continue
        for e in lex.get(t, ()):
            if e in rows:
                rows[e].append(t)
            elif e == "positive":
                pos.append(t)
            elif e == "negative":
                neg.append(t)
    return rows, pos, neg


# ---------------- 그래프 공통 모양 ----------------
def style(fig, h=320, legend=True):
    fig.update_layout(height=h, margin=dict(l=10, r=10, t=30, b=10), paper_bgcolor="rgba(0,0,0,0)",
                      plot_bgcolor="rgba(0,0,0,0)", font=dict(size=14, color=TEXT), showlegend=legend,
                      legend=dict(orientation="h", y=1.12, x=0), dragmode=False)
    fig.update_xaxes(gridcolor="#2A2A2A", fixedrange=True)
    fig.update_yaxes(gridcolor="#2A2A2A", fixedrange=True)
    return fig


FIXED = dict(displayModeBar=False)


def hbar(names, values, labels, colors, xtitle, h=300, xmax=None):
    fig = go.Figure(go.Bar(x=values, y=names, orientation="h", marker_color=colors, text=labels,
                           textposition="outside", cliponaxis=False, hoverinfo="skip"))
    fig.update_xaxes(title=xtitle, range=[0, xmax] if xmax else None)
    return style(fig, h, legend=False)


# ---------------- Data 1 그래프 ----------------
def clue_chart(d, colored=False):
    w = d["windows"].sort_values("max_z")
    cols = [GROUP_COL[GROUP[p]] for p in w["product_type"]] if colored else GREY
    return hbar([NAMES[p] for p in w["product_type"]], w["max_z"], [f"z = {z:.0f}" for z in w["max_z"]],
                cols, "Search jump (z)", xmax=w["max_z"].max() * 1.25)


def guess_chart(d, pick):
    s = d["phases"].query("phase == 'spike4'").sort_values("diff")
    return hbar([NAMES[p] for p in s["product_type"]], 100 * s["diff"],
                [f"+{100 * v:.1f} pts{'*' if h < .05 else ''}" for v, h in zip(s["diff"], s["holm_p"])],
                [ORANGE if p == pick else DARK for p in s["product_type"]],
                "Change in negative reviews (percentage points)", xmax=100 * s["diff"].max() * 1.35)


MINI_X = [32, 213]          # Overview 작은 그래프: 2월 1일 ~ 7월 31일 (Shiny d1_mini_x 와 같음)


def mini_yrange(d, pts=("PUZZLES", "TOILET_PAPER"), measure="neg_rate4"):
    """Overview 두 그래프 공통 y축 (%) = 두 품목, 2019-2020, 2~7월 값의 최소~최대 + 위쪽 이름표 자리.
    Shiny d1_mini_ylim 과 같은 계산."""
    w = d["weekly"]
    v = 100 * w[w["product_type"].isin(pts) & w["year"].isin(["2019", "2020"]) & w["day"].between(*MINI_X)][measure]
    return [math.floor(v.min() / 5) * 5, math.ceil((v.max() + 3) / 5) * 5]      # 예) 19~51% -> 15~55%


def mini_chart(d, pt, h=260):
    """Overview 작은 그래프 (2026-12-06 첫 방문자 피드백 + 지우 요청: 차이가 잘 보이게).
    두 그래프 같은 y축, 급증 앞뒤 2~7월만, 2020 이 2019 보다 높은 만큼 오렌지로 칠함,
    Biggest gap 은 빼고 띠 이름표(Spike / 5-16 wks after)만 맨 위 여백에. Shiny d1_mini_plot 과 같음."""
    w = d["weekly"]
    lo, hi = mini_yrange(d)
    x1 = d["windows"].set_index("product_type").loc[pt, "spike_start"].dayofyear
    a = w[(w["product_type"] == pt) & (w["year"] == "2020")]
    b = w[(w["product_type"] == pt) & (w["year"] == "2019")]
    y20 = 100 * a["neg_rate4"].to_numpy()
    y19 = np.array([100 * b.iloc[(b["day"] - x).abs().argmin()]["neg_rate4"] for x in a["day"]])   # 가장 가까운 2019 주
    fig = go.Figure()
    fig.add_vrect(x0=x1, x1=x1 + 27, fillcolor=ORANGE, opacity=.18, line_width=0)
    fig.add_vrect(x0=x1 + 28, x1=x1 + 111, fillcolor=ORANGE, opacity=.06, line_width=0)
    # 두 선 사이 칠하기: 아래 경계(2019) -> 위 경계(2020 과 2019 중 큰 값)까지 fill="tonexty"
    fig.add_trace(go.Scatter(x=a["day"], y=y19, line=dict(width=0), showlegend=False, hoverinfo="skip"))
    fig.add_trace(go.Scatter(x=a["day"], y=np.maximum(y20, y19), line=dict(width=0), fill="tonexty",
                             fillcolor="rgba(255,153,0,.35)", showlegend=False, hoverinfo="skip"))
    for yr, s in (("2019", b), ("2020", a)):
        fig.add_trace(go.Scatter(x=s["day"], y=100 * s["neg_rate4"], line=dict(color=COL[yr], width=2.5),
                                 name="2019 (year before)" if yr == "2019" else yr,
                                 hovertemplate=f"{yr}: %{{y:.0f}}%<extra></extra>"))
    for x, txt, col, side in [(x1 + 26, "<b>Spike</b>", ORANGE, "right"), (x1 + 30, "5-16 wks after", "#BFBFBF", "left")]:
        fig.add_annotation(x=x, y=1, yref="y domain", yanchor="top", xanchor=side, showarrow=False,
                           text=txt, font=dict(color=col, size=12))
    fig.update_xaxes(range=MINI_X, tickvals=[32, 60, 91, 121, 152, 182], ticktext=["Feb", "Mar", "Apr", "May", "Jun", "Jul"])
    fig.update_yaxes(range=[lo, hi], tickvals=list(range(math.ceil(lo / 10) * 10, hi - 4, 10)),
                     title_text="Negative reviews (%)")
    fig = style(fig, h)
    fig.update_layout(legend_traceorder="normal")      # 칠하기(fill) 때문에 범례 순서가 뒤집히는 것 막기
    return fig


def week_chart(d, pts, measure="neg_rate4", h=320, peak=False, bands=True):
    """2019(회색) vs 2020(오렌지) 주별 부정 비율. 진한 띠 = 급증 4주, 옅은 띠 = 5~16주 뒤."""
    w = d["weekly"]
    fig = make_subplots(rows=math.ceil(len(pts) / 3) if len(pts) > 1 else 1, cols=min(3, len(pts)),
                        subplot_titles=[NAMES[p] for p in pts] if len(pts) > 1 else None,
                        shared_yaxes=False, vertical_spacing=.12)
    for k, pt in enumerate(pts):
        r, c = k // 3 + 1, k % 3 + 1
        win = d["windows"].set_index("product_type").loc[pt]
        x1 = win["spike_start"].dayofyear
        if bands:
            fig.add_vrect(x0=x1, x1=x1 + 27, fillcolor=ORANGE, opacity=.22, line_width=0, row=r, col=c)
            fig.add_vrect(x0=x1 + 28, x1=x1 + 111, fillcolor=ORANGE, opacity=.07, line_width=0, row=r, col=c)
        for yr in ("2019", "2020"):
            s = w[(w["product_type"] == pt) & (w["year"] == yr)]
            fig.add_trace(go.Scatter(x=s["day"], y=100 * s[measure], line=dict(color=COL[yr], width=2.5),
                                     name="2019 (year before)" if yr == "2019" else yr,
                                     showlegend=k == 0, hovertemplate=f"{yr}: %{{y:.0f}}%<extra></extra>"), row=r, col=c)
        if peak:
            a = w[(w["product_type"] == pt) & (w["year"] == "2020")]
            b = w[(w["product_type"] == pt) & (w["year"] == "2019")]
            gap = [100 * (y - b.iloc[(b["day"] - x).abs().argmin()][measure]) for x, y in zip(a["day"], a[measure])]
            i = int(np.nanargmax(gap))
            fig.add_vline(x=a["day"].iloc[i], line_dash="dash", line_color=ORANGE, row=r, col=c)
            # 이름표: 맨 위(선보다 위 여백)에, 점선의 넓은 쪽으로
            right = a["day"].iloc[i] > 220
            fig.add_annotation(x=a["day"].iloc[i], y=1, yref="y domain", yanchor="top", showarrow=False,
                               xanchor="right" if right else "left", xshift=-4 if right else 4,
                               font=dict(color=ORANGE, size=12), bgcolor="#161616",
                               text=f"Biggest gap: {a['week'].iloc[i]:%b %d} (+{gap[i]:.0f} pts)")
    fig.update_xaxes(tickvals=[1, 91, 182, 274], ticktext=["Jan", "Apr", "Jul", "Oct"])
    fig.update_yaxes(title_text="Negative reviews (%)" if len(pts) == 1 else None)
    return style(fig, h)


def recall_chart(d):
    p = d["perf"][d["perf"]["test"].str.contains("50")]
    name = {"VADER": "VADER (baseline)", "LLM (Mistral)": "LLM (baseline)"}
    p = p.assign(tool=[name.get(m, "Our classifier") for m in p["model"]]).sort_values("recall")
    return hbar(p["tool"], 10 * p["recall"], [f"{10 * r:.1f} of 10" for r in p["recall"]],
                [ORANGE if t == "Our classifier" else DARK for t in p["tool"]],
                "Negative reviews found (out of 10)", h=230, xmax=12.5)


def words_chart(d):
    w = d["words"].copy()
    w = pd.concat([w[w["coef"] > 0].nlargest(10, "coef"), w[w["coef"] < 0].nsmallest(10, "coef")]).sort_values("coef")
    return hbar(w["term"], w["coef"], None, [ORANGE if c > 0 else GREY for c in w["coef"]],
                "Weight in the classifier (orange = towards 1-2 stars)", h=480)


def reg_charts(text):
    """로지스틱 회귀 한 문장: 왼쪽 = 절편부터 단어 기여를 쌓은 폭포, 오른쪽 = S자 곡선 위의 위치."""
    _, b0, _ = model()
    p, _, w = score(text)
    top = w.head(6)
    rest = w["contrib"].sum() - top["contrib"].sum()
    labels = ["Intercept"] + list(top.index) + ["Other words", "Total"]
    vals = [b0] + list(top["contrib"]) + [rest]
    fig = go.Figure(go.Waterfall(x=labels, y=vals + [None], measure=["relative"] * len(vals) + ["total"],
                                 text=[f"{v:+.1f}" for v in vals] + [f"{b0 + w['contrib'].sum():.1f}"],
                                 increasing=dict(marker_color=ORANGE), decreasing=dict(marker_color=DARK),
                                 totals=dict(marker_color="#BFBFBF"), connector=dict(line_color="#555")))
    fig.update_yaxes(title="Score (log odds)")
    z = b0 + w["contrib"].sum()
    lim = max(8, abs(z) + 1)
    xs = np.linspace(-lim, lim, 200)
    curve = go.Figure([go.Scatter(x=xs, y=1 / (1 + np.exp(-xs)), line=dict(color=GREY, width=3), hoverinfo="skip"),
                       go.Scatter(x=[z], y=[p], mode="markers+text", marker=dict(size=14, color=ORANGE),
                                  text=[f"{100 * p:.0f}%"], textposition="middle right", textfont=dict(color=ORANGE, size=16))])
    curve.add_hline(y=.5, line_dash="dash", line_color="#888")
    curve.update_xaxes(title="Total score")
    curve.update_yaxes(title="Chance of 1-2 stars", tickformat=".0%", range=[0, 1])
    return style(fig, 340, False), style(curve, 340, False), z, p, w


def dumbbell(d, phase):
    if phase == "winter":
        s = d["winter"].copy()
        from_holm = holm(s["p"].to_numpy())
        s["sig"] = from_holm < .05
    else:
        s = d["phases"].query("phase == @phase").copy()
        s["sig"] = s["holm_p"] < .05
    s["name"] = [f"{NAMES[p]} · {GROUP[p]}" for p in s["product_type"]]
    fig = go.Figure()
    for _, r in s.iterrows():
        fig.add_trace(go.Scatter(x=[100 * r["neg_base"], 100 * r["neg_spike"]], y=[r["name"]] * 2, mode="lines",
                                 line=dict(color=GREY, width=3), showlegend=False, hoverinfo="skip"))
    fig.add_trace(go.Scatter(x=100 * s["neg_base"], y=s["name"], mode="markers", name="2019", marker=dict(size=13, color=GREY)))
    fig.add_trace(go.Scatter(x=100 * s["neg_spike"], y=s["name"], mode="markers+text", name="2020",
                             marker=dict(size=14, color=ORANGE), text=["  *" if x else "" for x in s["sig"]],
                             textposition="middle right", textfont=dict(color=ORANGE, size=20)))
    fig.update_xaxes(title="Negative reviews (%)")
    return style(fig, 380)


def holm(p):
    """Holm 보정 p값 (작은 순서로 (m - 순위 + 1) x p, 누적 최댓값)."""
    order = np.argsort(p)
    m = len(p)
    adj = np.empty(m)
    adj[order] = np.minimum(1, np.maximum.accumulate((m - np.arange(m)) * p[order]))
    return adj


def holm_table(d, phase):
    """노트북 13 과 같게: 급증 전후 4구간은 24개 검정을 한꺼번에, 겨울은 6개를 따로 보정."""
    a = d["winter"][["product_type", "p"]].assign(phase="winter") if phase == "winter" else d["phases"][["phase", "product_type", "p"]]
    a = a.sort_values("p").reset_index(drop=True)
    m = len(a)
    a["rank"] = np.arange(1, m + 1)
    a["bar"] = 0.05 / (m - a["rank"] + 1)
    a["pass"] = (a["p"] >= a["bar"]).cumsum() == 0
    a["holm"] = np.minimum(1, np.maximum.accumulate((m - a["rank"] + 1) * a["p"]))
    a = a[a["phase"] == phase]
    f = lambda x: "< .001" if x < .001 else f"{x:.3f}"
    return pd.DataFrame({"Rank": [f"{k} of {m}" for k in a["rank"]], "Product": [NAMES[p] for p in a["product_type"]],
                         "p-value": a["p"].map(f), "Must be below": a["bar"].map("{:.4f}".format),
                         "Holm p": a["holm"].map(f), "Result": np.where(a["pass"], "Significant", "Not significant")})


def or_chart(d, phase):
    r = d["reg"][d["reg"]["term"] != "spike"].copy()
    r["group"] = np.where(r["term"].str.contains("home_hobby"), "Stay-home hobby", "Stockpile")
    fig = go.Figure()
    for g, off in (("Stay-home hobby", -.12), ("Stockpile", .12)):
        s = r[r["group"] == g]
        x = [list(PHASES).index(p) + off for p in s["phase"]]
        fig.add_trace(go.Scatter(x=x, y=s["odds_ratio"], mode="markers", name=g,
                                 marker=dict(size=[16 if p == phase else 9 for p in s["phase"]], color=GROUP_COL[g]),
                                 error_y=dict(type="data", symmetric=False, array=s["or_hi"] - s["odds_ratio"],
                                              arrayminus=s["odds_ratio"] - s["or_lo"], color=GROUP_COL[g])))
    fig.add_hline(y=1, line_dash="dash", line_color="#888")
    fig.update_xaxes(tickvals=list(range(4)), ticktext=list(PHASES.values()))
    fig.update_yaxes(title="Odds ratio vs blankets and cups")
    return style(fig, 380)


TOPICS = {"missing_parts": "Missing pieces", "defect": "Broken / damaged", "sticking": "Sticking",
          "thin_quality": "Thin / poor quality", "price": "Price", "stock": "Out of stock",
          "quality": "Poor quality", "delivery": "Delivery", "covid": "COVID"}


def topic_chart(d, pt):
    if GROUP[pt] == "Stay-home hobby":
        s = d["complain"].query("product_type == @pt").rename(columns={"complaint": "topic"})
    else:
        s = d["content"].query("product_type == @pt and content != 'new_product_share'").rename(columns={"content": "topic"})
    s = s.assign(name=s["topic"].map(TOPICS)).sort_values("share_spike")
    fig = go.Figure([go.Bar(y=s["name"], x=100 * s["share_base"], name="2019", orientation="h", marker_color=GREY),
                     go.Bar(y=s["name"], x=100 * s["share_spike"], name="2020", orientation="h", marker_color=ORANGE,
                            text=["*" if h < .05 else "" for h in s["holm_p"]], textposition="outside",
                            textfont=dict(color=ORANGE, size=18))])
    fig.update_layout(barmode="group")
    fig.update_xaxes(title="Share of reviews (%)")
    return style(fig, 360)


# ---------------- Data 2 (10년 검색량, STL) ----------------
SPRING = (pd.Timestamp("2020-03-01"), pd.Timestamp("2020-06-01"))


@st.cache_data
def stl_ratio():
    """2020년 봄(3~6월) 나머지 최대 / 2020년이 아닌 해의 나머지 최대 -> 몇 배."""
    s = load()["stl"]
    out = []
    for pt, g in s.groupby("product_type"):
        spring = g[(g["month"] >= SPRING[0]) & (g["month"] <= SPRING[1])]["remainder"].max()
        other = g[g["month"].dt.year != 2020]
        i = other["remainder"].idxmax()
        out.append((pt, spring / other.loc[i, "remainder"], other.loc[i, "month"]))
    return pd.DataFrame(out, columns=["product_type", "ratio", "other_month"]).set_index("product_type")


@st.cache_data
def stl_metrics():
    """Data 2 의 4개 지표 (Shiny tab_data2.R 의 d2_metrics 와 같은 계산).
    intensity = 봄 2020 나머지 최대 / 다른 해 나머지 최대, duration = 2020년 중 나머지가 다른 해 95% 분위수를 넘은 달 수,
    seasonality = 다른 해 계절 성분의 RMS, anomaly = 봄 2020 나머지 최대."""
    s = load()["stl"]
    ratio = stl_ratio()
    out = []
    for pt in NAMES:
        g = s[s["product_type"] == pt]
        other, y2020 = g[g["month"].dt.year != 2020], g[g["month"].dt.year == 2020]
        spring = g[(g["month"] >= SPRING[0]) & (g["month"] <= SPRING[1])]
        upper = other["remainder"].quantile(.95)          # R quantile() 기본(type 7)과 같은 방법
        out.append((pt, NAMES[pt], ratio.loc[pt, "ratio"], int((y2020["remainder"] > upper).sum()),
                    float(np.sqrt((other["seasonal"] ** 2).mean())), spring["remainder"].max()))
    return pd.DataFrame(out, columns=["product_type", "name", "ratio", "duration", "seasonality", "anomaly"]).set_index("product_type")


def stl_chart(pt):
    g = load()["stl"].query("product_type == @pt")
    parts = [("data", "Data"), ("trend", "Trend"), ("seasonal", "Season"), ("remainder", "Remainder (surprise)")]
    fig = make_subplots(rows=4, cols=1, shared_xaxes=True, subplot_titles=[t for _, t in parts], vertical_spacing=.07)
    for k, (col, _) in enumerate(parts, start=1):
        fig.add_vrect(x0="2020-03-01", x1="2020-06-30", fillcolor=ORANGE, opacity=.18, line_width=0, row=k, col=1)
        fig.add_trace(go.Scatter(x=g["month"], y=g[col], line=dict(color=ORANGE if k == 4 else GREY, width=2),
                                 hovertemplate="%{x|%b %Y}: %{y:.1f}<extra></extra>"), row=k, col=1)
    for a in fig.layout.annotations:
        a.update(x=0, xanchor="left", font=dict(size=14, color=TEXT))
    return style(fig, 600, legend=False)


def diff_chart(pt, col):
    g = load()["stl"].query("product_type == @pt")
    fig = go.Figure(go.Scatter(x=g["month"], y=g[col], line=dict(color=ORANGE, width=2)))
    fig.add_vrect(x0="2020-03-01", x1="2020-06-30", fillcolor=ORANGE, opacity=.18, line_width=0)
    fig.add_hline(y=0, line_color="#888")
    fig.update_yaxes(title="This month - last month" if col == "diff1" else "This month - same month last year")
    return style(fig, 300, legend=False)


def ratio_chart():
    r = stl_ratio().assign(name=lambda x: [NAMES[p] if p != "DRINKING_CUP" else "Cup (tumbler)" for p in x.index]).sort_values("ratio")
    fig = go.Figure()
    for _, row in r.iterrows():
        big = row["ratio"] > 1
        col = ORANGE if big else DARK
        fig.add_trace(go.Scatter(x=[1, row["ratio"]], y=[row["name"]] * 2, mode="lines", line=dict(color=col, width=8), hoverinfo="skip"))
        fig.add_trace(go.Scatter(x=[row["ratio"]], y=[row["name"]], mode="markers+text", marker=dict(size=16, color=col),
                                 text=[f"  {row['ratio']:.1f}x" + ("" if big else f" (bigger: {row['other_month']:%b %Y})")],
                                 textposition="middle right" if big else "top right", hoverinfo="skip"))   # 1배 미만은 점선과 안 겹치게 위쪽
    fig.add_vline(x=1, line_dash="dash", line_color="#888")
    fig.update_xaxes(type="log", tickvals=[.25, .5, 1, 2, 5, 10, 20, 50, 100], range=[-0.8, 2.6],
                     title="Spring 2020 surprise / biggest surprise in other years (log scale)")
    return style(fig, 340, legend=False)


# ---------------- Data 1+2 토이: Plan for a spike ----------------
def plan_means():
    """그룹별 구간 평균 변화(2020 - 2019, %p). 노트북 13 결과 eot_phases.csv."""
    p = load()["phases"].copy()
    p["group"] = p["group"].map({"scarcity": "Stockpile", "home_hobby": "Stay-home hobby", "steady": "Steady"})
    return p.groupby(["group", "phase"])["diff"].mean().mul(100).reset_index()


WEEKS = {"pre8": (-8, 0), "spike4": (0, 4), "post5_16": (4, 16), "post17_30": (16, 30)}


def plan_chart(kind, start):
    m = plan_means()
    fig = go.Figure()
    for g in ("Steady", kind) if kind != "Steady" else ("Steady",):
        s = m[m["group"] == g]
        mine = g == kind
        for _, r in s.iterrows():
            a, b = WEEKS[r["phase"]]
            x0, x1 = start + pd.Timedelta(weeks=a), start + pd.Timedelta(weeks=b)
            fig.add_trace(go.Scatter(x=[x0, x1], y=[r["diff"]] * 2, mode="lines", hoverinfo="skip",
                                     line=dict(color=ORANGE if mine else "#6B6B6B", width=8), showlegend=False))
            if mine:
                fig.add_annotation(x=x0 + (x1 - x0) / 2, y=r["diff"], text=f"{r['diff']:+.0f} pts", yshift=16,
                                   showarrow=False, font=dict(size=15))
    fig.add_vline(x=start, line_dash="dash", line_color=ORANGE)
    fig.add_annotation(x=start, y=1, yref="paper", text="searches jump", showarrow=False, xanchor="left",
                       font=dict(color=ORANGE))
    fig.add_hline(y=0, line_color="#888")
    # 불만 최고점 구간을 옅은 주황으로 칠하고 이름 붙임 (주요 변화 시점 강조)
    if kind != "Steady":
        pk = m.query("group == @kind and phase != 'pre8'").sort_values("diff").iloc[-1]
        a, b = WEEKS[pk["phase"]]
        fig.add_vrect(x0=start + pd.Timedelta(weeks=a), x1=start + pd.Timedelta(weeks=b), fillcolor=ORANGE, opacity=.12,
                      line_width=0, annotation_text="<b>complaint peak</b>", annotation_position="bottom",
                      annotation_font=dict(color=ORANGE, size=15))
    big = dict(size=16, color=TEXT)
    fig.update_yaxes(title=dict(text="<b>Negative reviews</b><br>(pts vs last year)", font=big), tickfont=dict(size=14))
    fig.update_xaxes(title=dict(text="<b>Date</b> (weeks after searches jump)", font=big), tickformat="%b %d, %Y",
                     tickfont=dict(size=14))
    return style(fig, 360, legend=False)


def plan_items(kind, start):
    rng = lambda a, b: f"{start + pd.Timedelta(weeks=a):%b %d} - {start + pd.Timedelta(weeks=b):%b %d}"
    if kind == "Stockpile":
        return [(f"Now, {rng(0, 4)}", "Supply", "secure 1-4 months of stock with suppliers and delivery partners."),
                (f"Now, {rng(0, 4)}", "Quality", "check substitute brands before listing them (they got 78% negative reviews in 2020)."),
                (rng(4, 16), "Delivery", "the complaint peak: out of stock, late parcels. Show honest delivery dates."),
                (rng(4, 16), "Reviews", "watch for 'out of stock', 'shipping', 'not the brand I ordered'.")]
    if kind == "Stay-home hobby":
        return [(f"Now, {rng(0, 4)}", "Quality", "the complaint peak starts now: check every batch for missing or broken parts."),
                (f"Now, {rng(0, 4)}", "Reviews", "watch for 'missing', 'broken', 'cheap'."),
                (rng(4, 30), "Quality", "keep the checks: negativity stayed above last year for months.")]
    return [(rng(0, 16), "Reviews", "no special action; everyone got slightly more negative in 2020 (a few points).")]


# ---------------- Data 1 에 더 필요한 작은 그래프/표 ----------------
@st.cache_data
def llm_rates():
    return pd.read_csv(HERE / "data" / "eot_rates.csv")


def llm_chart(pt):
    """LLM(Mistral)이 고른 감정 비율: 2019 같은 주 vs 2020 급증 4주 (각 100개 리뷰)."""
    s = llm_rates().query("product_type == @pt and emotion != 'Negative'").sort_values("rate_spike")
    fig = go.Figure([go.Bar(y=s["emotion"], x=100 * s["rate_base"], name="2019", orientation="h", marker_color=GREY),
                     go.Bar(y=s["emotion"], x=100 * s["rate_spike"], name="2020", orientation="h", marker_color=ORANGE)])
    fig.update_layout(barmode="group")
    fig.update_xaxes(title="Reviews with this emotion (%)")
    return style(fig, 300)


def perf_table(d):
    p = d["perf"]
    return pd.DataFrame({
        "Test": np.where(p["test"].str.contains("50"), "Hand labels (48)", "Held-out test (10,496)"),
        "Measure": ["VADER" if m == "VADER" else "LLM (Mistral-7B)" if "LLM" in m else "Classifier" for m in p["model"]],
        "Accuracy": p["accuracy"].round(2), "Precision": p["precision"].round(2), "Recall": p["recall"].round(2),
        "F1": p["f1"].round(2), "AUC": [("-" if pd.isna(a) else f"{a:.3f}") for a in p["auc"]]})


def emotion_chart(rows):
    """Try it yourself: 8가지 감정 단어 수. 주황 = 부정 감정."""
    neg = {"anger", "disgust", "fear", "sadness"}
    names = EMOTIONS[::-1]
    n = [len(rows[e]) for e in names]
    return hbar([e.title() for e in names], n, [", ".join(dict.fromkeys(rows[e])) for e in names],
                [ORANGE if e in neg else GREY for e in names], "Number of words", h=340, xmax=max(n + [1]) * 2.6)


def star_perf():
    s = pd.read_csv(HERE / "data" / "eot_star_perf.csv").set_index("metric")["value"]
    return round(s["star_mae"], 2), round(100 * s["star_within1"])


def plan_peak(kind, start):
    """토이 주의 한 줄: 내 상품 종류에서 부정 리뷰가 가장 많이 늘었던 기간(급증 전 8주 제외).
    돌려주는 값: (몇 주 뒤 글, 날짜 범위 글, 늘어난 %p)."""
    m = plan_means().query("group == @kind and phase != 'pre8'")
    top = m.loc[m["diff"].idxmax()]
    a, b = WEEKS[top["phase"]]
    weeks = "right away" if a == 0 else f"{a + 1}-{b} weeks after the jump"
    dates = f"{start + pd.Timedelta(weeks=a):%b %d} - {start + pd.Timedelta(weeks=b):%b %d, %Y}"
    return weeks, dates, top["diff"]


def _job(spike, post):
    """먼저 할 일 규칙 (평소 상품보다 더 오른 %p): 급증 중 5 이상 -> Quality, 아니면 5~16주 뒤 5 이상 -> Supply."""
    return "Quality" if spike >= 5 else "Supply" if post >= 5 else "Neither"


@st.cache_data
def plan_check():
    """한 상품 빼고 확인 (Shiny insight_plan_check 와 같음): 상품마다 자기 숫자로 정한 할 일과
    같은 그룹의 다른 상품 하나만 보고 정한 할 일이 같은지."""
    p = load()["phases"].query("phase in ['spike4', 'post5_16']").copy()
    p["diff"] *= 100
    base = p[p["group"] == "steady"].groupby("phase")["diff"].mean()     # 평소 상품(담요, 컵) 평균
    p["extra"] = p["diff"] - p["phase"].map(base)
    w = p[p["group"] != "steady"].pivot_table(index=["product_type", "group"], columns="phase", values="extra").reset_index()
    w["own"] = [_job(a, b) for a, b in zip(w["spike4"], w["post5_16"])]
    w["partner"] = [_job(*w[(w["group"] == g) & (w["product_type"] != t)][["spike4", "post5_16"]].iloc[0])
                    for t, g in zip(w["product_type"], w["group"])]
    names = {"TOILET_PAPER": "Toilet paper", "SURFACE_CLEANING_WIPE": "Wipes", "PUZZLES": "Puzzles", "BAKING_PAN": "Baking pan"}
    return pd.DataFrame({
        "Product": w["product_type"].map(names),
        "Group": w["group"].map({"scarcity": "Stockpile", "home_hobby": "Stay-home hobby"}),
        "Extra rise during jump": [f"{v:+.1f} pts" for v in w["spike4"]],
        "Extra rise 5-16 weeks after": [f"{v:+.1f} pts" for v in w["post5_16"]],
        "First job (own numbers)": w["own"], "First job (other product only)": w["partner"],
        "Same": np.where(w["own"] == w["partner"], "yes", "no")})


def plan_first(kind, z, usual):
    """토이 '먼저 할 일' 판단 (Shiny insight_plan_first 와 같은 규칙).
    검색이 작게 튐(z < 3) -> 지켜보기 / 비축 상품 -> Supply / 집콕 취미 상품 -> Quality / 생활용품 -> 특별히 없음.
    돌려주는 값: (할 일 한 단어, 한 줄, 근거 목록)."""
    if z < 3:
        return ("Keep watching", "No rush yet",
                ["Searches are about the same as usual, like cups in 2020.",
                 "Check again next week before buying extra stock or adding checks."])
    job, head, why = {
        "Stockpile": ("Supply", "Secure stock first",
                      ["Stockpile goods: negative reviews rose 1-4 months after the jump in 2020 (33% -> 46%).",
                       "The complaints were about out of stock, late parcels and substitute brands, and stock takes time to arrange."]),
        "Stay-home hobby": ("Quality", "Check quality first",
                            ["Hobby goods: negative reviews rose right away in 2020 (25% -> 36%).",
                             "The complaints were about missing or broken parts, so check each batch before it ships."]),
        "Steady": ("Neither", "No special action", ["Everyday goods got only a few points more negative in 2020."])}[kind]
    if usual == "yes" and kind != "Steady":
        why = why + ["This product often jumps with seasons or trends: first confirm this jump is bigger than usual (Data 2)."]
    return job, head, why


def plan_flow(kind, z, usual):
    """토이 '먼저 할 일' 흐름도 (Shiny output$insight_plan_flow 와 같은 내용). plotly 도형으로 그림.
    질문 4개를 위에서 아래로, 지금 입력이 지나가는 길만 주황. 아래 줄 = Data 2 확인 -> 한 상품 빼고 확인 -> 최종 할 일."""
    m = plan_means().set_index(["group", "phase"])["diff"]
    extra = lambda ph: m[(kind, ph)] - m[("Steady", ph)]          # 내 상품 종류가 평소 상품보다 더 오른 정도
    s4, p5 = extra("spike4"), extra("post5_16")
    q1, q2, q3, q4 = z >= 3, kind == "Steady", s4 >= 5, p5 >= 5
    v = [True, q1, q1 and not q2, q1 and not q2 and not q3]       # 지나간 질문
    job = ("Keep watching" if not q1 else "Neither" if q2 else "Quality" if q3 else "Supply" if q4 else "Unclassified")
    chk = plan_check()
    same = f"same job for {(chk['Same'] == 'yes').sum()} of {len(chk)} products"

    fig = go.Figure()
    OFF = "#4A4A4A"

    def box(x0, x1, y0, y1, text, on, round_=False, size=14, bold=False):
        # 상자 하나: 지나간 길이면 주황 테두리 + 밝은 글자, 아니면 회색 점선 + 흐린 글자
        fig.add_shape(type="rect", x0=x0, x1=x1, y0=y0, y1=y1, line=dict(color=ORANGE if on else OFF, width=2 if on else 1,
                      dash="solid" if on else "dot"), fillcolor="rgba(0,0,0,0)", layer="below")
        fig.add_annotation(x=(x0 + x1) / 2, y=(y0 + y1) / 2, text=f"<b>{text}</b>" if bold else text, showarrow=False,
                           font=dict(size=size, color=(ORANGE if round_ else TEXT) if on else "#777777"))

    def label(x, y, text, on):
        fig.add_annotation(x=x, y=y, text=f"<b>{text}</b>" if on else text, showarrow=False,
                           font=dict(size=13, color=ORANGE if on else "#777777"))

    pts = lambda val: f"<br>your kind: {val:+.1f} pts"
    rows = [(9, "1  Searches clearly higher than usual?<br>clearly higher = z ≥ 3 in the Data 1 clue chart", "No →", "Keep watching", not q1),
            (7.4, "2  Everyday good?", "Yes →", "Neither", v[1] and q2),
            (5.8, "3  Negative reviews +5 pts during the 4-week jump?" + (pts(s4) if v[2] else ""), "Yes →", "Quality", v[2] and q3)]
    for i, (y, q, side, res, reached) in enumerate(rows):
        box(0, 6, y - .5, y + .5, q, v[i])
        label(6.7, y, side, reached)
        box(7.4, 10, y - .38, y + .38, res, reached, round_=True)
        down = ["Yes ↓", "No ↓", "No ↓"][i]
        label(.6, y - .8, down, v[i + 1])
    # 4번 질문: 결과가 두 개 (Supply / Unclassified)
    box(0, 6, 3.7, 4.7, "4  +5 pts 5-16 weeks after?" + (pts(p5) if v[3] else ""), v[3])
    label(6.7, 4.6, "Yes →", v[3] and q4)
    box(7.4, 10, 4.25, 4.95, "Supply", v[3] and q4, round_=True)
    label(6.7, 3.8, "No →", v[3] and not q4)
    box(7.4, 10, 3.45, 4.15, "Unclassified", v[3] and not q4, round_=True)
    # 아래 줄: 모든 결과가 거쳐 가는 확인 단계
    d2_on = usual == "yes" and job in ("Quality", "Supply")
    d2_sub = "often jumps: confirm it is bigger than usual" if usual == "yes" else "usually steady: nothing to check"
    box(0, 3.2, 1.2, 2.6, f"<b>Data 2: check usual variation</b><br>{d2_sub}", d2_on, size=13)
    label(3.45, 1.9, "→", True)
    box(3.7, 6.9, 1.2, 2.6, f"<b>Leave-one-product-out check</b><br>{same}", True, size=13)
    label(7.15, 1.9, "→", True)
    box(7.4, 10, 1.2, 2.6, f"Final first job<br><b>{job}</b>", True, round_=True, size=17)
    fig.update_xaxes(visible=False, range=[-.1, 10.1], fixedrange=True)
    fig.update_yaxes(visible=False, range=[1, 9.7], fixedrange=True)
    fig.update_layout(height=470, margin=dict(l=0, r=0, t=0, b=0), paper_bgcolor="rgba(0,0,0,0)",
                      plot_bgcolor="rgba(0,0,0,0)", showlegend=False)
    return fig
