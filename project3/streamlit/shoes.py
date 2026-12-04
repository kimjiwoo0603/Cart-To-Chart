# ============================================================
# shoes.py  (Project 3 - Streamlit, 담당: 김지우 / 내용: 정세은, 안서연)
# ------------------------------------------------------------
# PCA 페이지(Shoe Search, Explain PCA, Our Shoes)가 쓰는 데이터, 계산, 그래프.
# Shiny 의 R/pca_helpers.R, tab_search.R, tab_explain.R, tab_ourshoes.R 과 같은 계산이다.
#   - PCA 를 다시 계산하지 않는다: Shiny 의 pca.rds 를 build/build_streamlit_pca.R 로 옮긴 파일을 읽음
#     -> 두 앱의 점수, 매칭, 정확도가 같다
#   - 사진 한 장 = 64 x 64 흑백 = 4,096개 숫자 (행 순서, 0 = 검정 ~ 255 = 흰색)
# 규칙: Python 만 (HTML/JS 없음). 그래프는 plotly.
# ============================================================

import gzip
from pathlib import Path

import numpy as np
import pandas as pd
import plotly.graph_objects as go
import streamlit as st
from PIL import Image, ImageOps
from plotly.subplots import make_subplots

HERE = Path(__file__).parent
DATA = HERE / "data"
OUR = HERE.parent / "shiny" / "data" / "our_shoes"      # 팀원 신발 사진 (Shiny 와 같은 파일)
ORANGE, GREY, TEXT = "#FF9900", "#9AA3AD", "#EDEDED"
CATS = ["Boots", "Sandals", "Shoes", "Slippers"]
# 카테고리 색 (청록색은 쓰지 않음)
CAT_COL = {"Boots": "#FF9900", "Sandals": "#9AA3AD", "Shoes": "#6FA8DC", "Slippers": "#E06666"}
FIXED = dict(displayModeBar=False)
BEST_K = 34


# ---------------- 데이터 (한 번만 읽기) ----------------
def _bin(name, dtype, shape):
    with gzip.open(DATA / name, "rb") as f:
        return np.frombuffer(f.read(), dtype=dtype).reshape(shape)


@st.cache_resource
def load():
    """pca.rds 에서 옮긴 숫자들. R 행렬은 열 순서로 저장돼 있어 reshape 뒤 전치."""
    meta = pd.read_csv(DATA / "pca_meta.csv")
    d = {
        "mean": _bin("pca_mean.f32.gz", "<f4", (4096,)).astype(float),
        "rot": _bin("pca_rotation.f32.gz", "<f4", (100, 4096)).T.astype(float),      # 4,096 x 100
        "scores": _bin("pca_scores.f32.gz", "<f4", (100, 2000)).T.astype(float),     # 2,000 x 100
        "photos": _bin("shoes_photos.u8.gz", "u1", (2000, 4096)),                    # 2,000 x 4,096
        "meta": meta,
        "var": meta["var_ratio"].to_numpy()[:100],
        "kacc": pd.read_csv(DATA / "pca_k_accuracy.csv"),
        "catacc": pd.read_csv(DATA / "category_accuracy.csv"),
        "bright": pd.read_csv(DATA / "photo_brightness.csv")["brightness"].to_numpy(),
    }
    d["cat"] = meta["category"].to_numpy()
    return d


# ---------------- 사진 -> 4,096 벡터 ----------------
def prepare_upload(file):
    """업로드/팀원 사진: Shiny prepare_upload() 와 같은 순서.
    (1) 회전 정보 반영 (2) 투명 배경 -> 흰색 (3) 흑백 (4) 흰 여백으로 정사각형 (5) 64 x 64"""
    img = ImageOps.exif_transpose(Image.open(file))
    if img.mode in ("RGBA", "LA", "P"):
        img = img.convert("RGBA")
        bg = Image.new("RGBA", img.size, "white")
        img = Image.alpha_composite(bg, img)
    img = img.convert("L")
    side = max(img.size)
    sq = Image.new("L", (side, side), 255)
    sq.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
    return np.asarray(sq.resize((64, 64), Image.LANCZOS), dtype=float).reshape(4096)


# ---------------- 점수, 복원, 매칭 ----------------
def get_scores(x, K):
    d = load()
    return (x - d["mean"]) @ d["rot"][:, :K]


def reconstruct(x, K):
    d = load()
    return np.clip(d["mean"] + d["rot"][:, :K] @ get_scores(x, K), 0, 255)


def find_matches(x, K, n=5, exclude=None, method="euclidean"):
    """가장 가까운 카탈로그 사진 n장 (exclude = 카탈로그 사진으로 검색할 때 자기 자신 번호)."""
    d = load()
    z, Z = get_scores(x, K), d["scores"][:, :K]
    if method == "euclidean":
        dist = np.sqrt(((Z - z) ** 2).sum(1))
    else:
        dist = 1 - Z @ z / (np.linalg.norm(Z, axis=1) * np.linalg.norm(z))
    if exclude is not None:
        dist[exclude] = np.inf
    idx = np.argsort(dist)[:n]
    return pd.DataFrame({"Rank": range(1, n + 1), "Id": idx + 1, "Category": d["cat"][idx], "Distance": dist[idx]})


def predict(m):
    """top 5 다수결, 동점이면 1등 사진의 카테고리 (Shiny predict_category 와 같음)."""
    c = m["Category"].value_counts()
    top = c[c == c.max()].index
    return top[0] if len(top) == 1 else m["Category"].iloc[0]


# ---------------- 그림 ----------------
def _frame(fig, h):
    fig.update_layout(height=h, margin=dict(l=4, r=4, t=34, b=4), paper_bgcolor="rgba(0,0,0,0)",
                      plot_bgcolor="rgba(0,0,0,0)", font=dict(color=TEXT, size=13), dragmode=False)
    fig.update_xaxes(visible=False, fixedrange=True)
    fig.update_yaxes(visible=False, fixedrange=True, autorange="reversed", scaleanchor="x")
    return fig


def _heat(v, signed=False, lim=None):
    """4,096 벡터 -> 64 x 64 히트맵. signed = 파랑(-) / 흰색(0) / 빨강(+)."""
    m = np.asarray(v, dtype=float).reshape(64, 64)
    if signed:
        lim = lim or (np.abs(m).max() or 1)
        return go.Heatmap(z=m, zmin=-lim, zmax=lim, showscale=False, hoverinfo="skip",
                          colorscale=[[0, "#2166ac"], [.5, "#ffffff"], [1, "#b2182b"]])
    return go.Heatmap(z=m, zmin=0, zmax=255, colorscale="gray", showscale=False, hoverinfo="skip")


def shoe(v, title="", h=230, signed=False, lim=None):
    fig = go.Figure(_heat(v, signed, lim))
    fig.update_layout(title=dict(text=title, x=0.5, font=dict(size=14)))
    _frame(fig, h)
    if not title:                      # 제목이 없으면 위 여백도 없앰
        fig.update_layout(margin=dict(t=4))
    return fig


def grid(vectors, titles, cols, h, signed=False, bottom=None):
    """사진 여러 장을 한 그림에 (top 5, eigenshoe 6장 등). bottom = 사진 아래 작은 글."""
    rows = int(np.ceil(len(vectors) / cols))
    fig = make_subplots(rows=rows, cols=cols, subplot_titles=titles, horizontal_spacing=.02, vertical_spacing=.12)
    for k, v in enumerate(vectors):
        r, c = k // cols + 1, k % cols + 1
        fig.add_trace(_heat(v, signed), row=r, col=c)
        if bottom:
            fig.add_annotation(text=bottom[k], x=31.5, y=70, showarrow=False, font=dict(size=12, color=GREY),
                               row=r, col=c)
    fig.update_annotations(font=dict(size=13))
    _frame(fig, h)
    for k in range(len(vectors)):           # 칸마다 가로세로 같은 비율
        fig.update_yaxes(scaleanchor=f"x{k + 1 if k else ''}", row=k // cols + 1, col=k % cols + 1)
    return fig


def style(fig, h=320, legend=True):
    # 범례는 제목 아래 한 줄 (제목과 겹치지 않게 위 여백을 더 줌)
    fig.update_layout(height=h, margin=dict(l=10, r=10, t=75 if legend else 40, b=10), paper_bgcolor="rgba(0,0,0,0)",
                      plot_bgcolor="rgba(0,0,0,0)", font=dict(size=13, color=TEXT), showlegend=legend,
                      legend=dict(orientation="h", y=1.0, yanchor="bottom", x=0), dragmode=False)
    fig.update_xaxes(gridcolor="#2A2A2A", fixedrange=True, zeroline=False)
    fig.update_yaxes(gridcolor="#2A2A2A", fixedrange=True, zeroline=False)
    return fig


# ---------- Shoe Search: 픽셀 기여도 ----------
def contributions(x, j):
    """PC j 점수 = 합((픽셀 - 평균) x 가중치). 픽셀마다 그 곱."""
    d = load()
    return (x - d["mean"]) * d["rot"][:, j]


# ---------- Explain PCA ----------
def score_toy():
    """2. Score map: 픽셀 2개짜리 예시 (Shiny 와 같은 설정: PC1 30도, 예시 점수 2.0 / 1.5)."""
    th = np.pi / 6
    v1, v2 = np.array([np.cos(th), np.sin(th)]), np.array([-np.sin(th), np.cos(th)])
    rng = np.random.default_rng(20261201)
    tz = np.column_stack([rng.normal(0, 1.4, 60), rng.normal(0, .55, 60)])
    tx = tz @ np.vstack([v1, v2])
    z = np.array([2.0, 1.5])
    x = z[0] * v1 + z[1] * v2
    f1, f2 = z[0] * v1, z[1] * v2
    fig = make_subplots(rows=1, cols=2, subplot_titles=["Pixel axes, with the PC axes drawn in",
                                                        "The same photo on the PC axes"])
    dots = dict(mode="markers", marker=dict(color="#555", size=6), hoverinfo="skip", showlegend=False)
    fig.add_trace(go.Scatter(x=tx[:, 0], y=tx[:, 1], **dots), 1, 1)
    fig.add_trace(go.Scatter(x=tz[:, 0], y=tz[:, 1], **dots), 1, 2)
    line = lambda a, b, col, dash=None, w=2: go.Scatter(x=[a[0], b[0]], y=[a[1], b[1]], mode="lines", hoverinfo="skip",
                                                         line=dict(color=col, dash=dash, width=w), showlegend=False)
    for v, name in ((v1, "PC1"), (v2, "PC2")):
        fig.add_trace(line(-3 * v, 3 * v, TEXT, w=3), 1, 1)
        fig.add_annotation(x=3.3 * v[0], y=3.3 * v[1], text=f"<b>{name}</b>", showarrow=False, row=1, col=1)
    for f, lab in ((f1, "2.0"), (f2, "1.5")):
        fig.add_trace(line(x, f, ORANGE, "dash"), 1, 1)
        fig.add_trace(go.Scatter(x=[f[0]], y=[f[1]], mode="markers+text", text=[f"<b>{lab}</b>"], textposition="bottom right",
                                 marker=dict(color=ORANGE, size=9), textfont=dict(color=ORANGE), showlegend=False,
                                 hoverinfo="skip"), 1, 1)
    fig.add_trace(go.Scatter(x=[x[0]], y=[x[1]], mode="markers", marker=dict(color=TEXT, size=15), showlegend=False,
                             hoverinfo="skip"), 1, 1)
    fig.add_trace(line((-3.2, 0), (3.2, 0), TEXT, w=3), 1, 2)
    fig.add_trace(line((0, -3.2), (0, 3.2), TEXT, w=3), 1, 2)
    fig.add_annotation(x=3.4, y=0, text="<b>PC1</b>", showarrow=False, row=1, col=2)
    fig.add_annotation(x=0, y=3.4, text="<b>PC2</b>", showarrow=False, row=1, col=2)
    fig.add_trace(line(z, (z[0], 0), ORANGE, "dash"), 1, 2)
    fig.add_trace(line(z, (0, z[1]), ORANGE, "dash"), 1, 2)
    fig.add_trace(go.Scatter(x=[z[0], 0], y=[0, z[1]], mode="markers+text", text=["<b>2.0</b>", "<b>1.5</b>"],
                             textposition=["bottom center", "middle left"], marker=dict(color=ORANGE, size=9),
                             textfont=dict(color=ORANGE), showlegend=False, hoverinfo="skip"), 1, 2)
    fig.add_trace(go.Scatter(x=[z[0]], y=[z[1]], mode="markers", marker=dict(color=TEXT, size=15), showlegend=False,
                             hoverinfo="skip"), 1, 2)
    style(fig, 380, legend=False)
    for c in (1, 2):
        fig.update_xaxes(range=[-3.6, 3.6], visible=False, row=1, col=c)
        fig.update_yaxes(range=[-3.6, 3.6], visible=False, scaleanchor=f"x{c if c > 1 else ''}", row=1, col=c)
    return fig


def score_map(me=None):
    d = load()
    S, pct = d["scores"], 100 * d["var"]
    fig = go.Figure()
    for c in CATS:
        k = d["cat"] == c
        fig.add_trace(go.Scattergl(x=S[k, 0], y=S[k, 1], mode="markers", name=c, opacity=.55,
                                   marker=dict(size=5, color=CAT_COL[c]),
                                   hovertemplate=f"{c}<br>PC1 %{{x:.0f}}<br>PC2 %{{y:.0f}}<extra></extra>"))
    if me is not None:
        fig.add_trace(go.Scatter(x=[me[0]], y=[me[1]], mode="markers", name="My photo",
                                 marker=dict(size=18, color="gold", line=dict(color="black", width=2))))
    style(fig, 470)
    fig.update_xaxes(title=f"PC1 ({pct[0]:.1f}%)")
    fig.update_yaxes(title=f"PC2 ({pct[1]:.1f}%)", scaleanchor="x")
    return fig


def ends(pc):
    """PC 점수가 가장 낮은 5장(위) / 가장 높은 5장(아래)."""
    d = load()
    s = d["scores"][:, pc]
    idx = list(np.argsort(s)[:5]) + list(np.argsort(s)[-5:][::-1])
    return grid([d["photos"][i] for i in idx], [d["cat"][i] for i in idx], 5, 360,
                bottom=[f"{s[i]:.0f}" for i in idx])


def eigen6():
    d = load()
    return grid([d["rot"][:, j] for j in range(6)], [f"PC{j + 1} ({100 * d['var'][j]:.1f}%)" for j in range(6)],
                3, 420, signed=True)


def pc_change(j):
    d = load()
    s = d["scores"][:, j].std(ddof=1)
    r = d["rot"][:, j]
    fig = make_subplots(rows=1, cols=4, subplot_titles=[f"PC{j + 1} eigenshoe", "Low score (-2 sd)", "Average shoe",
                                                         "High score (+2 sd)"], horizontal_spacing=.02)
    fig.add_trace(_heat(r, signed=True), 1, 1)
    for c, v in ((2, d["mean"] - 2 * s * r), (3, d["mean"]), (4, d["mean"] + 2 * s * r)):
        fig.add_trace(_heat(np.clip(v, 0, 255)), 1, c)
    _frame(fig, 250)
    for c in range(1, 5):
        fig.update_yaxes(scaleanchor=f"x{c if c > 1 else ''}", row=1, col=c)
    return fig


def _cor_ci(a, b):
    r = np.corrcoef(a, b)[0, 1]
    zf, se = np.arctanh(r), 1 / np.sqrt(len(a) - 3)
    return r, np.tanh(zf - 1.96 * se), np.tanh(zf + 1.96 * se)


@st.cache_data
def brightness_stats():
    d = load()
    b, S = d["bright"], d["scores"]
    r, lo, hi = _cor_ci(S[:, 0], b)
    within = [np.corrcoef(S[d["cat"] == c, 0], b[d["cat"] == c])[0, 1] for c in CATS]
    cos_b = float((d["rot"][:, 0] / 64).sum())
    pcs = []
    for j in range(6):
        rj, l, h = _cor_ci(S[:, j], b)
        pcs.append((f"PC{j + 1}", rj, 0 if l < 0 < h else min(abs(l), abs(h)), max(abs(l), abs(h))))
    return dict(r=r, lo=lo, hi=hi, within=within, cos_b=cos_b, pcs=pcs)


def bright_chart():
    d = load()
    st_ = brightness_stats()
    fig = go.Figure()
    for c in CATS:
        k = d["cat"] == c
        fig.add_trace(go.Scattergl(x=d["bright"][k], y=d["scores"][k, 0], mode="markers", name=c, opacity=.5,
                                   marker=dict(size=5, color=CAT_COL[c]), hoverinfo="skip"))
    a, b0 = np.polyfit(d["bright"], d["scores"][:, 0], 1)
    xs = np.array([d["bright"].min(), d["bright"].max()])
    fig.add_trace(go.Scatter(x=xs, y=a * xs + b0, mode="lines", name="Straight-line fit", line=dict(color=TEXT, width=3)))
    fig.update_layout(title=f"PC1 score vs photo brightness (r = {st_['r']:.2f})")
    fig.update_xaxes(title="Photo brightness (mean of 4,096 pixels)")
    fig.update_yaxes(title="PC1 score")
    return style(fig, 400)


def bright_pcs_chart():
    p = brightness_stats()["pcs"]
    # r 값은 막대 위가 아니라 축 이름 밑에 (오차 막대와 겹치지 않게)
    names = [f"{x[0]}<br>r = {x[1]:.2f}".replace("-0.00", "0.00") for x in p]
    fig = go.Figure(go.Bar(x=names, y=[abs(x[1]) for x in p], marker_color=[ORANGE] + [GREY] * 5,
                           error_y=dict(type="data", symmetric=False, array=[x[3] - abs(x[1]) for x in p],
                                        arrayminus=[abs(x[1]) - x[2] for x in p], color=TEXT),
                           hoverinfo="skip"))
    fig.update_layout(title="Correlation with photo brightness, PC1 to PC6")
    fig.update_yaxes(title="|r| with photo brightness", range=[0, 1.12])
    return style(fig, 330, legend=False)


def scree():
    v = 100 * load()["var"][:20]
    fig = go.Figure([go.Bar(x=list(range(1, 21)), y=v, name="Each PC", marker_color=GREY),
                     go.Scatter(x=list(range(1, 21)), y=np.cumsum(v), name="Cumulative", mode="lines+markers",
                                line=dict(color=ORANGE, width=3))])
    fig.update_layout(title="How much each PC explains (first 20 PCs)")
    fig.update_xaxes(title="PC", dtick=1)
    fig.update_yaxes(title="Variance explained (%)", range=[0, 100])
    return style(fig, 300)


def score_bars(x, K):
    z = get_scores(x, K)
    fig = go.Figure(go.Bar(x=list(range(1, K + 1)), y=z, marker_color=["#d6604d" if v >= 0 else "#4393c3" for v in z],
                           hovertemplate="PC%{x}: %{y:.0f}<extra></extra>"))
    fig.update_layout(title=f"My photo as {K} numbers (instead of 4,096 pixels)")
    fig.update_xaxes(title="PC")
    fig.update_yaxes(title="Score")
    return style(fig, 300, legend=False)


def rebuild(x, K):
    d = load()
    cum = 100 * np.cumsum(d["var"])
    ks = sorted({5, 10, BEST_K, 100, min(K, 100)})
    vec = [x] + [reconstruct(x, k) for k in ks]
    titles = ["Original"] + [f"K = {k}{' ★' if k == K else ''}<br>{cum[k - 1]:.0f}%" for k in ks]
    return grid(vec, titles, len(vec), 260)


def kacc_chart(K):
    a = load()["kacc"]
    fig = go.Figure()
    for method, col in (("euclidean", ORANGE), ("cosine", GREY)):
        s = a[a["method"] == method]
        for rule, dash, name in (("majority", None, "Top-5 majority"), ("nearest", "dot", "Best match only")):
            fig.add_trace(go.Scatter(x=s["K"], y=100 * s[rule], mode="lines", name=f"{method.title()} · {name}",
                                     line=dict(color=col, dash=dash, width=2.5),
                                     hovertemplate="K %{x}: %{y:.1f}%<extra></extra>"))
    eu = a[a["method"] == "euclidean"]
    best = eu.loc[eu["majority"].idxmax()]
    fig.add_vline(x=best["K"], line_dash="dash", line_color="#888")
    fig.add_vline(x=K, line_color="gold", line_width=3)
    fig.add_annotation(x=best["K"], y=100 * best["majority"], text=f"best K = {best['K']:.0f} ({100 * best['majority']:.1f}%)",
                       xanchor="left", yshift=14, showarrow=False)
    fig.update_layout(title="Category accuracy by K (leave-one-out on the catalogue)")
    fig.update_xaxes(title="K (number of PCs)")
    fig.update_yaxes(title="Accuracy (%)")
    return style(fig, 380)


def catacc_chart(K):
    c = load()["catacc"]
    fig = go.Figure([go.Scatter(x=c[c["category"] == k]["K"], y=100 * c[c["category"] == k]["accuracy"], name=k,
                                mode="lines", line=dict(color=CAT_COL[k], width=2.5)) for k in CATS])
    fig.add_vline(x=BEST_K, line_dash="dash", line_color="#888")
    fig.add_vline(x=K, line_color="gold", line_width=3)
    fig.update_layout(title="Category accuracy by K (Euclidean, top-5 majority)")
    fig.update_xaxes(title="K (number of PCs)")
    fig.update_yaxes(title="Accuracy (%)", range=[0, 100])
    return style(fig, 380)


def kacc(K):
    a = load()["kacc"]
    eu = a[a["method"] == "euclidean"].set_index("K")["majority"]
    return eu.get(K)


# ---------- Our Shoes ----------
@st.cache_data
def our_shoes():
    """팀원 신발 사진 목록: 파일 이름 = 이름_카테고리_번호.jpg."""
    rows = []
    for f in sorted(OUR.glob("*.jp*g")) + sorted(OUR.glob("*.png")):
        name, cat, _ = f.stem.split("_")
        rows.append(dict(file=str(f), name=name, category=cat, vec=prepare_upload(f)))
    return rows


# ---------- Explain PCA 7단계: 거리 vs 학습 모델 (안서연, Shiny tab_explain.R 7단계와 같은 숫자) ----------
# build/build_model_compare.R 로 미리 계산한 CSV 를 읽기만 함
MODEL_COL = {"kNN-5 (current)": TEXT, "LDA": "#8C8C8C", "Logistic regression": "#5A5A5A", "MLP (neural network)": ORANGE}


@st.cache_data
def model_data():
    r = lambda f: pd.read_csv(DATA / f)
    cv = r("model_cv.csv")
    s = cv.groupby(["K", "model"])["accuracy"].agg(["mean", "std"]).reset_index()   # fold 평균, 표준편차
    return dict(dist=r("model_distance.csv"), summ=dict(zip(*r("model_summary.csv").T.values)),
                cv=s, cat=r("model_category.csv"))


def dist_share_chart():
    d = model_data()["dist"].query("PC <= 10")
    x = [f"PC{p}" for p in d["PC"]]
    fig = go.Figure([go.Bar(x=x, y=100 * d["dist_share"], name="Share of the distance", marker_color=GREY),
                     go.Bar(x=x, y=100 * d["eta2"], name="Explained by category (eta squared)", marker_color=ORANGE)])
    fig.update_layout(barmode="group", title="What the distance weighs vs what tells the categories apart")
    fig.update_yaxes(title="%")
    return style(fig, 360)


def model_cv_chart():
    s = model_data()["cv"]
    fig = go.Figure()
    for m, col in MODEL_COL.items():
        t = s[s["model"] == m]
        fig.add_trace(go.Scatter(x=t["K"], y=100 * t["mean"], name=m, mode="lines+markers",
                                 line=dict(color=col, width=2.5),
                                 error_y=dict(type="data", array=100 * t["std"], color=col, thickness=1.2, width=4),
                                 hovertemplate="K %{x}: %{y:.1f}%<extra></extra>"))
    fig.update_layout(title="Same scores, different ways to predict the category")
    fig.update_xaxes(title="K (number of PC scores used)", tickvals=sorted(s["K"].unique()))
    fig.update_yaxes(title="Cross-validated accuracy (%)")
    return style(fig, 400)


def model_cat_chart():
    c = model_data()["cat"]
    fig = go.Figure()
    for m in ("kNN-5 (current)", "MLP (neural network)"):
        t = c[c["model"] == m]
        fig.add_trace(go.Bar(x=t["category"], y=100 * t["accuracy"], name=m, marker_color=MODEL_COL[m],
                             text=[f"{100 * v:.0f}" for v in t["accuracy"]], textposition="outside"))
    fig.update_layout(barmode="group", title="Accuracy by category at K = 34")
    fig.update_yaxes(title="Accuracy (%)", range=[0, 110])
    return style(fig, 340)


def model_texts():
    """7단계 'What we see' 글 3개 (Shiny explain_dist_text, explain_model_text, explain_model_cat_text 와 같은 문장)."""
    md = model_data(); d, ms, s, c = md["dist"], md["summ"], md["cv"], md["cat"]
    pct = lambda v: f"{100 * v:.1f}%"
    top = int(d["PC"][d["eta2"].idxmax()])
    dist = (f"PC1 makes up {pct(d['dist_share'][0])} of the distance, but the category explains only {d['eta2'][0]:.2f} of it, "
            f"because PC1 is mostly brightness (Step 3). PC{top} knows the most about the category ({d['eta2'].max():.2f}) yet makes up "
            f"only {pct(d['dist_share'][top - 1])} of the distance. So two shoes of similar brightness can look closer than two shoes "
            f"of the same kind. Measured over random pairs, a same-category pair is closer than a different-category pair only "
            f"{round(100 * ms['auc'])}% of the time (50% would mean the distance cannot tell at all). Simply giving every PC the same "
            f"spread (standardising the scores) already moves the Step 6 search from {pct(ms['loo_raw'])} to {pct(ms['loo_std'])}.")
    at34 = lambda m: s[(s["K"] == 34) & (s["model"] == m)]["mean"].iloc[0]
    mlp = s[s["model"] == "MLP (neural network)"].set_index("K")["mean"]
    knn = s[s["model"] == "kNN-5 (current)"].set_index("K")["mean"]
    gain = 100 * (mlp - knn.reindex(mlp.index))
    model = (f"At K = 34 the current search reaches {pct(at34('kNN-5 (current)'))}, LDA {pct(at34('LDA'))}, logistic regression "
             f"{pct(at34('Logistic regression'))} and the neural network {pct(at34('MLP (neural network)'))}. The neural network is "
             f"the best at every K, {gain.min():.1f} to {gain.max():.1f} points above the current search, and peaks at "
             f"{pct(mlp.max())} with K = {mlp.idxmax()}. The two straight-line models stay below the current search.")
    k = c[c["model"] == "kNN-5 (current)"].set_index("category")["accuracy"]
    m = c[c["model"] == "MLP (neural network)"].set_index("category")["accuracy"].reindex(k.index)
    i = (m - k).idxmax()
    cat = (f"{i} gain the most, from {pct(k[i])} to {pct(m[i])}. These are the shoes that Step 6 found hardest, because they "
           f"differ from shoes and slippers only in small details. Boots were already easy ({pct(k['Boots'])} with the current "
           f"search) and stay about the same.")
    return dist, model, cat


# ---------- Explain PCA 8단계: 회전된 신발 (Shiny R/rotation_helpers.R 를 그대로 옮김) ----------
# 사진 = 4,096 벡터 (행 순서, 0 = 검정 ~ 255 = 흰색)
def rotate_vec(v, deg):
    """deg 도 반시계로 회전 (크기·캔버스 그대로, 바깥은 흰색). 최근접 픽셀."""
    if deg == 0:
        return np.asarray(v, dtype=float)
    m = np.asarray(v, dtype=float).reshape(64, 64)
    th = np.deg2rad(deg)
    r, c = np.meshgrid(np.arange(1, 65), np.arange(1, 65), indexing="ij")
    rr, cc = r - 32.5, c - 32.5
    sr = np.round(np.cos(th) * rr + np.sin(th) * cc + 32.5).astype(int)
    sc = np.round(-np.sin(th) * rr + np.cos(th) * cc + 32.5).astype(int)
    ok = (sr >= 1) & (sr <= 64) & (sc >= 1) & (sc <= 64)
    out = np.full((64, 64), 255.0)
    out[ok] = m[sr[ok] - 1, sc[ok] - 1]
    return out.ravel()


def normalize_box(v):
    """어두운 픽셀(< 230)을 감싸는 상자 -> 긴 변 56칸 -> 64 x 64 가운데."""
    m = np.asarray(v, dtype=float).reshape(64, 64); dk = m < 230
    if not dk.any():
        return m.ravel()
    rows, cols = np.where(dk.any(1))[0], np.where(dk.any(0))[0]
    sub = m[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
    h, w = sub.shape; s = 56 / max(h, w)
    nh, nw = max(1, round(h * s)), max(1, round(w * s))
    ri = np.clip(np.round((np.arange(1, nh + 1) - .5) / s + .5), 1, h).astype(int) - 1
    ci = np.clip(np.round((np.arange(1, nw + 1) - .5) / s + .5), 1, w).astype(int) - 1
    out = np.full((64, 64), 255.0); r0, c0 = (64 - nh) // 2, (64 - nw) // 2
    out[r0:r0 + nh, c0:c0 + nw] = sub[np.ix_(ri, ci)]
    return out.ravel()


def long_axis_angle(v):
    """긴 축 각도: 어두운 정도를 무게로 한 픽셀 좌표의 2 x 2 공분산 -> 첫 고유벡터."""
    m = np.asarray(v, dtype=float).reshape(64, 64)
    w = np.maximum(255 - m, 0); w[w < 30] = 0
    if w.sum() == 0:
        return 0.0
    s = w.sum()
    r, c = np.meshgrid(np.arange(1, 65), np.arange(1, 65), indexing="ij")
    xx = c - (w * c).sum() / s
    yy = -(r - (w * r).sum() / s)
    C = np.array([[(w * xx ** 2).sum(), (w * xx * yy).sum()], [(w * xx * yy).sum(), (w * yy ** 2).sum()]]) / s
    vals, vecs = np.linalg.eigh(C)
    e = vecs[:, np.argmax(vals)]
    return float(np.degrees(np.arctan2(e[1], e[0])))


def align_vec(v):
    """긴 축을 수평으로 -> 밑창(더 무거운 쪽)이 아래로 -> 크기·위치 정규화."""
    v2 = rotate_vec(v, -long_axis_angle(v))
    rs = np.maximum(255 - v2.reshape(64, 64), 0).sum(1)
    if rs.sum() == 0:                       # 신발 픽셀이 없는(전부 흰) 사진은 그대로
        return np.asarray(v, dtype=float)
    idx = np.arange(1, 65); cm = (rs * idx).sum() / rs.sum()
    if rs[idx > cm].sum() < rs[idx < cm].sum():
        v2 = rotate_vec(v2, 180)
    return normalize_box(v2)


ROT_ANGLES = [0, 15, 30, 45, 90, 180]
ROT_LAB = {"current": "Current PCA", "box": "Resize only, then new PCA", "align": "Line up and resize, then new PCA"}


@st.cache_data
def rot_data():
    return pd.read_csv(DATA / "rotation_accuracy.csv"), dict(zip(*pd.read_csv(DATA / "rotation_summary.csv").T.values))


def rot_examples(x):
    """위: 각도별 회전, 아래: 회전 후 정렬."""
    vs = [rotate_vec(x, a) for a in ROT_ANGLES] + [align_vec(rotate_vec(x, a)) for a in ROT_ANGLES]
    titles = [f"rotated {a}°" for a in ROT_ANGLES] + ["lined up"] * len(ROT_ANGLES)
    return grid(vs, titles, len(ROT_ANGLES), 340)


def rot_acc_chart():
    a, _ = rot_data()
    fig = go.Figure()
    for m, col, dash in (("current", TEXT, None), ("box", "#8C8C8C", "dash"), ("align", ORANGE, None)):
        t = a[a["method"] == m]
        fig.add_trace(go.Scatter(x=t["angle"], y=100 * t["accuracy"], name=ROT_LAB[m], mode="lines+markers",
                                 line=dict(color=col, width=2.5, dash=dash), hovertemplate="%{x}°: %{y:.1f}%<extra></extra>"))
    fig.add_hline(y=25, line_dash="dot", line_color="#888")
    fig.update_layout(title="What happens when shoes are rotated? (K = 34)")
    fig.update_xaxes(title="Rotation of the search photo (degrees)", tickvals=ROT_ANGLES)
    fig.update_yaxes(title="Category accuracy (%)", range=[0, 100])
    return style(fig, 400)


def rot_refit_chart():
    a, _ = rot_data()
    fig = go.Figure()
    for m, name, col in (("align", "New PCA on lined-up photos", ORANGE), ("align_old", "Original eigenshoes", GREY)):
        t = a[a["method"] == m]
        fig.add_trace(go.Bar(x=[str(v) for v in t["angle"]], y=100 * t["accuracy"], name=name, marker_color=col))
    fig.update_layout(barmode="group", title="Lined up, with a new PCA or the old one")
    fig.update_xaxes(title="Rotation of the search photo (degrees)", type="category")
    fig.update_yaxes(title="Category accuracy (%)", range=[0, 100])
    return style(fig, 340)


def rot_texts():
    a, rs = rot_data()
    pct = lambda v: f"{100 * v:.1f}%"
    get = lambda m, ang: a[(a["method"] == m) & (a["angle"] == ang)]["accuracy"].iloc[0]
    al = a[a["method"] == "align"]["accuracy"]
    acc = (f"The current PCA drops from {pct(get('current', 0))} upright to {pct(get('current', 15))} at only 15 degrees and "
           f"{pct(get('current', 90))} at 90 degrees, below guessing. Resizing alone helps only a little at small angles. After lining "
           f"up, accuracy stays between {pct(al.min())} and {pct(al.max())} at every angle, so the search no longer cares how the "
           f"photo was tilted.")
    new_m, old_m = al.mean(), a[a["method"] == "align_old"]["accuracy"].mean()
    refit = (f"Yes. With the original eigenshoes accuracy is {100 * (new_m - old_m):.1f} points lower on average ({pct(old_m)} "
             f"against {pct(new_m)}). The original eigenshoes were made for upright shoes of different sizes. Lining up changes how "
             f"the photos differ from each other, and the first 34 original eigenshoes keep only {pct(rs['var_kept_original'])} of "
             f"that difference, against {pct(rs['var_kept_refit'])} for a PCA recomputed on the lined-up photos. Lining up makes the "
             f"photos comparable, and the new PCA gives axes that fit them.")
    return acc, refit
