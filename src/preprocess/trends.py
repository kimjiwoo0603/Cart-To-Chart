"""A. Google Trends 전처리 (안서연)

data/raw/google_trends/*.csv (묶음 × 회차, 단독 키워드 × 회차) ->
  data/interim/cleaned_trends/keyword_weekly.csv       키워드별 주간 값 (단독 trends, 환산 trends_level)
  data/interim/cleaned_trends/conversion_factors.csv   묶음·회차별 환산 계수와 주별 비율 분포
  data/processed/weekly_trends/weekly_trends.csv       6품목 × 261주
  data/processed/weekly_trends/spikes.csv              spike 목록
  logs/trends_qc.md                                    점검 결과 (실행할 때마다 새로 씀)

두 가지 값 (결정 근거는 logs/preprocessing_log.md 2026-10-04, 2026-10-06 항목)
  trends        단독 수집값. 키워드마다 자기 스케일(0~100). 품목 간 직접 비교 불가.
                trends_yoy와 spike는 이 값으로 계산한다.
  trends_level  묶음 수집 + blanket 환산값. 품목 간 수준 비교용.

처리 순서
  1. "<1" -> 0.5, 빈 값 -> 결측
  2. 단독: 키워드별로 회차 평균 (결측은 빼고 평균)
  3. 묶음: 회차 = 묶음마다 받은 날짜순 번호. 묶음 b의 k회차는 묶음 1의 k회차 blanket으로 환산
     계수 = sum(묶음1 blanket) / sum(묶음b blanket) (묶음당 상수 하나). 환산 후 회차 평균
  4. 매핑표 note가 "대표"인 키워드로 품목 값을 정한다 (나머지 키워드는 keyword_weekly.csv에만)
  5. trends_yoy = trends - 52주 전 trends
  6. spike: 직전 12주 평균·표준편차로 z, z >= 2. 표준편차 하한 = max(1.0, 0.1 × 직전 12주 trends 평균)
     (trends_yoy 기준도 하한은 trends 평균으로 정함).
     앞 spike 주와 8주 미만 간격이면 같은 spike로 병합. is_spike는 병합된 spike의 첫 주에만 1.

사용법 (저장소 루트에서)
    python -m src.preprocess.trends
"""
from __future__ import annotations

import argparse
import datetime as dt
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import pandas as pd

from src.collect.google_trends import (ANCHOR, RAW_DIR, fetched_date,
                                       identify_query, read_trends_csv)

ROOT = Path(__file__).resolve().parents[2]
INTERIM_DIR = ROOT / "data" / "interim" / "cleaned_trends"
OUT_DIR = ROOT / "data" / "processed" / "weekly_trends"
MAPPING_PATH = ROOT / "mapping" / "keyword_product_mapping.csv"
QC_PATH = ROOT / "logs" / "trends_qc.md"

FIRST_WEEK = "2017-12-31"  # 2018-01-01(월)이 속한 주의 일요일
N_WEEKS = 261
MAIN_PRODUCTS = ["TOILET_PAPER", "SURFACE_CLEANING_WIPE", "PUZZLES",
                 "BAKING_PAN", "BLANKET", "DRINKING_CUP"]

LESS_THAN_ONE = 0.5
RANGE_THRESHOLD = 20  # 원본 스케일에서 회차 간 최대-최소
YOY_LAG = 52
Z_WINDOW = 12
Z_THRESHOLD = 2.0
STD_FLOOR = 1.0
STD_FLOOR_REL = 0.1  # 표준편차 하한 = max(1.0, 0.1 × 직전 12주 trends 평균)
MERGE_GAP = 8  # 앞 spike 주와 이 값 미만 간격이면 병합


def expected_weeks() -> pd.DatetimeIndex:
    return pd.date_range(FIRST_WEEK, periods=N_WEEKS, freq="7D")


def to_numeric(s: pd.Series) -> pd.Series:
    s = s.astype(str).str.strip()
    s = s.mask(s == "<1", str(LESS_THAN_ONE)).replace("", np.nan)
    return pd.to_numeric(s, errors="raise")


@dataclass
class Run:
    kind: str  # "bundle" | "single"
    key: int | str  # 묶음 번호 또는 단독 키워드
    run: int  # 같은 조회 안에서 받은 날짜순 번호 (1부터)
    date: dt.date
    path: Path
    raw: pd.DataFrame  # 원본 문자열, index = week
    values: pd.DataFrame  # 숫자, index = 261주 전체
    missing_weeks: list[str]
    extra_weeks: list[str]

    @property
    def label(self) -> str:
        return f"묶음 {self.key}" if self.kind == "bundle" else f"단독 {self.key}"


def load_runs(raw_dir: Path) -> tuple[dict[int, list[Run]], dict[str, list[Run]]]:
    weeks = expected_weeks()
    grouped: dict[tuple, list[tuple]] = {}
    for path in sorted(raw_dir.glob("*.csv")):
        df = read_trends_csv(path)
        grouped.setdefault(identify_query(df.columns[1:]), []).append(
            (fetched_date(path), path, df))

    bundles: dict[int, list[Run]] = {}
    singles: dict[str, list[Run]] = {}
    for (kind, key), items in sorted(grouped.items(), key=lambda x: (x[0][0], str(x[0][1]))):
        items.sort(key=lambda x: x[0])
        dates = [d for d, _, _ in items]
        if len(set(dates)) != len(dates):
            raise ValueError(f"{kind} {key}에 같은 날짜 파일이 2개 이상: {dates}")
        runs = []
        for k, (d, path, df) in enumerate(items, 1):
            raw = df.set_index("week")
            idx = pd.DatetimeIndex(pd.to_datetime(raw.index))
            values = raw.apply(to_numeric)
            values.index = idx
            values = values.reindex(weeks)
            missing = sorted(set(weeks) - set(idx)) + list(values.index[values.isna().any(axis=1)])
            runs.append(Run(
                kind=kind, key=key, run=k, date=d, path=path, raw=raw, values=values,
                missing_weeks=sorted({w.strftime("%Y-%m-%d") for w in missing}),
                extra_weeks=sorted(w.strftime("%Y-%m-%d") for w in set(idx) - set(weeks)),
            ))
        (bundles if kind == "bundle" else singles)[key] = runs

    if 1 not in bundles:
        raise ValueError("묶음 1 파일이 없어 환산 기준을 정할 수 없음")
    for b, rs in bundles.items():
        if len(rs) > len(bundles[1]):
            raise ValueError(f"묶음 {b}의 회차({len(rs)})가 묶음 1({len(bundles[1])})보다 많음")
    return bundles, singles


def all_runs(*groups: dict) -> list[Run]:
    return [r for g in groups for rs in g.values() for r in rs]


# ---------------------------------------------------------------- 점검

def peak_positions(runs: list[Run]) -> pd.DataFrame:
    """각 조회에서 100(정규화 기준)이 된 키워드와 주."""
    rows = []
    for r in runs:
        hits = [(kw, week) for kw in r.raw.columns
                for week in r.raw.index[r.raw[kw] == "100"]]
        rows.append({"query": r.label, "run": r.run, "run_date": r.date.isoformat(),
                     "peak": "; ".join(f"{kw} @ {w}" for kw, w in hits) or "(없음)"})
    df = pd.DataFrame(rows)
    df["peak_changed"] = df.groupby("query")["peak"].transform("nunique") > 1
    return df


def range_check(groups: dict) -> pd.DataFrame:
    """원본 스케일에서 회차 간 최대-최소 > RANGE_THRESHOLD 인 주."""
    rows = []
    for rs in groups.values():
        if len(rs) < 2:
            continue
        for kw in rs[0].values.columns:
            stacked = pd.concat({r.run: r.values[kw] for r in rs}, axis=1)
            rng = stacked.max(axis=1) - stacked.min(axis=1)
            for week in rng.index[rng > RANGE_THRESHOLD]:
                rows.append({"query": rs[0].label, "keyword": kw,
                             "week": week.strftime("%Y-%m-%d"),
                             "values": " / ".join(f"{v:g}" for v in stacked.loc[week]),
                             "range": rng[week]})
    return pd.DataFrame(rows, columns=["query", "keyword", "week", "values", "range"])


def single_resolution(singles: dict[str, list[Run]]) -> pd.DataFrame:
    """단독 수집값의 해상도: 원본의 "0"·"<1" 개수와 고유값 수."""
    rows = []
    for kw, rs in singles.items():
        for r in rs:
            s = r.raw[kw]
            rows.append({"keyword": kw, "run": r.run, "run_date": r.date.isoformat(),
                         "n_zero": int((s == "0").sum()), "n_lt1": int((s == "<1").sum()),
                         "n_unique": int(s.nunique()), "median": r.values[kw].median()})
    return pd.DataFrame(rows)


def measurement_noise(singles: dict[str, list[Run]]) -> pd.DataFrame:
    """단독 수집 회차 간 노이즈: 키워드·주마다 (회차 간 표준편차 / 회차 평균)의 분포.
    STD_FLOOR_REL(10%)이 측정 노이즈 수준과 맞는지 보는 근거."""
    rows = []
    for kw, rs in singles.items():
        if len(rs) < 2:
            continue
        stacked = pd.concat({r.run: r.values[kw] for r in rs}, axis=1)
        cv = (stacked.std(axis=1, ddof=1) / stacked.mean(axis=1)).dropna()
        rows.append({"keyword": kw, "n_runs": len(rs), "n_weeks": len(cv),
                     "p25": cv.quantile(.25), "median": cv.median(),
                     "p75": cv.quantile(.75), "p90": cv.quantile(.9), "max": cv.max(),
                     "share_over_10pct": (cv > STD_FLOOR_REL).mean(),
                     "median_of_mean": cv.median() / np.sqrt(len(rs))})
    return pd.DataFrame(rows)


# 추수감사절(11월 넷째 목요일)이 속한 주의 일요일
THANKSGIVING_WEEKS = {2018: "2018-11-18", 2019: "2019-11-24", 2020: "2020-11-22",
                      2021: "2021-11-21", 2022: "2022-11-20"}


def spike_months(spikes: pd.DataFrame) -> tuple[pd.DataFrame, pd.DataFrame]:
    """YoY spike 시작 주의 월별 분포(품목 × 월)와 10~12월 spike의 추수감사절 주 기준 위치."""
    yoy = spikes[spikes["basis"] == "trends_yoy"].copy()
    start = pd.to_datetime(yoy["start_week"])
    yoy["month"] = start.dt.month
    months = (yoy.groupby(["product_type", "month"]).size().unstack(fill_value=0)
              .reindex(index=MAIN_PRODUCTS, columns=range(1, 13), fill_value=0))
    months.columns = [f"{m}월" for m in months.columns]
    months["합계"] = months.sum(axis=1)
    months = months.reset_index()

    fall = yoy[yoy["month"].isin([10, 11, 12])].copy()
    tg = pd.to_datetime(fall["start_week"].str[:4].astype(int).map(THANKSGIVING_WEEKS))
    fall["thanksgiving_week"] = tg.dt.strftime("%Y-%m-%d")
    fall["weeks_from_thanksgiving"] = ((pd.to_datetime(fall["start_week"]) - tg).dt.days // 7)
    fall = fall[["product_type", "start_week", "peak_week", "thanksgiving_week",
                 "weeks_from_thanksgiving", "max_z"]]
    return months, fall


def spike_magnitude(spikes: pd.DataFrame) -> pd.DataFrame:
    """품목·기준별 spike 크기 요약 (RQ3 분류 규칙 논의용, 규칙은 아직 정하지 않음).
    ratio = peak_value / baseline_mean. trends_yoy 기준은 baseline이 0 근처·음수라 비율 대신
    rise_over_level = (peak_value - baseline_mean) / level_mean (직전 12주 trends 평균 대비 상승폭)."""
    s = spikes.copy()
    s["ratio"] = np.where(s["basis"] == "trends", s["peak_value"] / s["baseline_mean"], np.nan)
    s["rise_over_level"] = (s["peak_value"] - s["baseline_mean"]) / s["level_mean"]
    out = s.groupby(["product_type", "basis"]).agg(
        n_spikes=("spike_no", "size"),
        max_z_median=("max_z", "median"), max_z_max=("max_z", "max"),
        ratio_median=("ratio", "median"), ratio_max=("ratio", "max"),
        rise_over_level_median=("rise_over_level", "median"),
        rise_over_level_max=("rise_over_level", "max"),
    ).reset_index()
    out["o"] = out["product_type"].map(MAIN_PRODUCTS.index)
    return out.sort_values(["o", "basis"]).drop(columns="o")


# ---------------------------------------------------------------- 환산·평균

def conversion_factors(bundles: dict[int, list[Run]]) -> pd.DataFrame:
    rows = []
    for b, rs in bundles.items():
        for r in rs:
            ref_run = bundles[1][r.run - 1]
            ref, own = ref_run.values[ANCHOR], r.values[ANCHOR]
            ok = ref.notna() & own.notna() & (own > 0)
            ratio = ref[ok] / own[ok]
            rows.append({
                "bundle": b, "run": r.run, "run_date": r.date.isoformat(),
                "ref_date": ref_run.date.isoformat(),
                "factor": ref[ok].sum() / own[ok].sum(),
                "ratio_mean": ratio.mean(), "ratio_median": ratio.median(),
                "ratio_cv": ratio.std() / ratio.mean(),
                "ratio_min": ratio.min(), "ratio_max": ratio.max(),
                "n_weeks": int(ok.sum()),
            })
    return pd.DataFrame(rows)


def level_weekly(bundles: dict[int, list[Run]], factors: pd.DataFrame) -> pd.DataFrame:
    """묶음: 회차별 환산 후 평균. blanket은 기준 묶음(1)의 값을 쓴다."""
    f = factors.set_index(["bundle", "run"])["factor"]
    frames = []
    for b, rs in bundles.items():
        keywords = [k for k in rs[0].values.columns if b == 1 or k != ANCHOR]
        for kw in keywords:
            stacked = pd.concat({r.run: r.values[kw] * f[(b, r.run)] for r in rs}, axis=1)
            frames.append(pd.DataFrame({
                "week": stacked.index, "keyword": kw, "bundle": b,
                "trends_level": stacked.mean(axis=1, skipna=True),
                "n_runs_level": stacked.notna().sum(axis=1),
            }))
    return pd.concat(frames, ignore_index=True)


def single_weekly(singles: dict[str, list[Run]]) -> pd.DataFrame:
    """단독: 키워드별 회차 평균 (자기 스케일이라 환산 없음)."""
    frames = []
    for kw, rs in singles.items():
        stacked = pd.concat({r.run: r.values[kw] for r in rs}, axis=1)
        frames.append(pd.DataFrame({
            "week": stacked.index, "keyword": kw,
            "trends": stacked.mean(axis=1, skipna=True),
            "n_runs": stacked.notna().sum(axis=1),
        }))
    cols = ["week", "keyword", "trends", "n_runs"]
    return pd.concat(frames, ignore_index=True) if frames else pd.DataFrame(columns=cols)


def keyword_weekly(bundles, singles, factors) -> pd.DataFrame:
    kw = level_weekly(bundles, factors).merge(single_weekly(singles),
                                              on=["week", "keyword"], how="outer")
    return kw[["week", "keyword", "trends", "n_runs", "trends_level",
               "n_runs_level", "bundle"]].sort_values(["keyword", "week"])


# ---------------------------------------------------------------- 품목·YoY·spike

def representatives(mapping: pd.DataFrame) -> pd.DataFrame:
    """매핑표에서 note가 "대표"로 시작하는 키워드. 품목마다 정확히 하나여야 한다."""
    m = mapping.assign(keyword=mapping["keyword"].str.strip().str.lower())
    rep = m[m["note"].str.split(";").str[0].str.strip() == "대표"]
    counts = rep["product_type"].value_counts()
    bad = sorted(set(m["product_type"]) - set(counts.index)) + list(counts.index[counts > 1])
    if bad:
        raise ValueError(f"대표 키워드가 없거나 2개 이상인 품목: {bad}")
    return rep[["keyword", "product_type"]]


def product_weekly(kw: pd.DataFrame, mapping: pd.DataFrame) -> pd.DataFrame:
    known = set(mapping["keyword"].str.strip().str.lower())
    unmapped = sorted(set(kw["keyword"]) - known)
    if unmapped:
        raise ValueError(f"매핑표에 없는 키워드: {unmapped}")
    rep = representatives(mapping)
    rep = rep[rep["product_type"].isin(MAIN_PRODUCTS)]
    no_single = sorted(set(rep["keyword"]) - set(kw.loc[kw["trends"].notna(), "keyword"]))
    if no_single:
        raise ValueError(f"단독 수집값이 없는 대표 키워드: {no_single}")
    return kw.merge(rep, on="keyword")[["product_type", "week", "keyword",
                                         "trends", "trends_level"]]


def rolling_z(x: pd.Series, level: pd.Series) -> tuple[pd.Series, pd.Series, pd.Series]:
    """직전 Z_WINDOW주(이번 주 제외) 평균·표준편차로 z. 12주가 다 차야 계산.

    표준편차 하한 = max(STD_FLOOR, STD_FLOOR_REL × 직전 12주 level 평균).
    level은 항상 trends다. x가 trends_yoy일 때도 하한은 trends_yoy 평균(0 근처)이 아니라
    trends 평균으로 정한다. 반환: (z, x의 직전 평균, level의 직전 평균)
    """
    prev = x.shift(1).rolling(Z_WINDOW, min_periods=Z_WINDOW)
    mu = prev.mean()
    level_mu = level.shift(1).rolling(Z_WINDOW, min_periods=Z_WINDOW).mean()
    sd = np.maximum(prev.std().clip(lower=STD_FLOOR), STD_FLOOR_REL * level_mu)
    return (x - mu) / sd, mu, level_mu


def detect_spikes(weeks: pd.Series, x: pd.Series,
                  level: pd.Series) -> tuple[pd.Series, list[dict]]:
    """z >= 2 인 주를 찾아 연쇄 병합. (첫 주 표시, spike 목록) 반환."""
    x = x.reset_index(drop=True)
    level = level.reset_index(drop=True)
    weeks = weeks.reset_index(drop=True)
    z, mu, level_mu = rolling_z(x, level)
    flagged = np.flatnonzero((z >= Z_THRESHOLD).to_numpy())

    episodes: list[list[int]] = []
    for i in flagged:
        if episodes and i - episodes[-1][-1] < MERGE_GAP:
            episodes[-1].append(i)
        else:
            episodes.append([i])

    is_spike = pd.Series(0, index=x.index, dtype="int64")
    records = []
    for n, ep in enumerate(episodes, 1):
        start, end = ep[0], ep[-1]
        span = x.iloc[start:end + 1]
        peak = span.idxmax()
        is_spike.iloc[start] = 1
        records.append({
            "spike_no": n,
            "start_week": weeks[start], "peak_week": weeks[peak], "end_week": weeks[end],
            "length_weeks": end - start + 1, "n_flagged_weeks": len(ep),
            "baseline_mean": mu[start], "level_mean": level_mu[start],
            "start_value": x[start], "peak_value": x[peak],
            "start_z": z[start], "max_z": z.iloc[ep].max(),
        })
    return is_spike, records


def build_outputs(prod: pd.DataFrame) -> tuple[pd.DataFrame, pd.DataFrame]:
    parts, spike_rows = [], []
    for pt, g in prod.groupby("product_type", sort=False):
        g = g.sort_values("week").reset_index(drop=True)
        g["trends_yoy"] = g["trends"] - g["trends"].shift(YOY_LAG)
        week_str = g["week"].dt.strftime("%Y-%m-%d")
        for col, basis in (("is_spike", "trends"), ("is_spike_yoy", "trends_yoy")):
            flags, recs = detect_spikes(week_str, g[basis], g["trends"])
            g[col] = flags
            spike_rows += [{"product_type": pt, "keyword": g["keyword"].iloc[0],
                            "basis": basis, **r} for r in recs]
        parts.append(g)

    weekly = pd.concat(parts, ignore_index=True)
    weekly["week"] = weekly["week"].dt.strftime("%Y-%m-%d")
    weekly = weekly[["week", "keyword", "product_type", "trends", "trends_level",
                     "trends_yoy", "is_spike", "is_spike_yoy"]]
    spikes = pd.DataFrame(spike_rows, columns=[
        "product_type", "keyword", "basis", "spike_no", "start_week", "peak_week",
        "end_week", "length_weeks", "n_flagged_weeks", "baseline_mean",
        "level_mean", "start_value", "peak_value", "start_z", "max_z"])
    return weekly, spikes


# ---------------------------------------------------------------- 보고서

def md_table(df: pd.DataFrame, floatfmt: str = ".3f") -> str:
    if df.empty:
        return "(없음)\n"
    def fmt(v):
        if isinstance(v, (float, np.floating)):
            return "" if pd.isna(v) else format(v, floatfmt)
        return str(v)
    lines = ["| " + " | ".join(map(str, df.columns)) + " |",
             "|" + "---|" * len(df.columns)]
    lines += ["| " + " | ".join(fmt(v) for v in row) + " |"
              for row in df.itertuples(index=False)]
    return "\n".join(lines) + "\n"


def write_qc(path: Path, runs, peaks, factors, ranges, resolution, noise,
             kw, weekly, spikes) -> None:
    files = pd.DataFrame([{"query": r.label, "run": r.run, "run_date": r.date.isoformat(),
                           "file": r.path.name, "missing_weeks": len(r.missing_weeks),
                           "extra_weeks": len(r.extra_weeks)} for r in runs])
    missing = pd.DataFrame([{"query": r.label, "run": r.run, "weeks": ", ".join(r.missing_weeks)}
                            for r in runs if r.missing_weeks])
    n_runs = (kw.groupby("keyword")[["n_runs", "n_runs_level"]]
              .agg(["min", "max"]).fillna(0).astype(int))
    n_runs.columns = [f"{a}_{b}" for a, b in n_runs.columns]
    n_runs = n_runs.reset_index()
    summary = (spikes.groupby(["product_type", "basis"]).size().unstack(fill_value=0)
               .reindex(MAIN_PRODUCTS).fillna(0).astype(int).reset_index()
               if not spikes.empty else spikes)
    months, fall = spike_months(spikes)
    magnitude = spike_magnitude(spikes)

    text = f"""# Google Trends 전처리 점검 결과

`python -m src.preprocess.trends` 실행 시 자동 생성 ({dt.datetime.now():%Y-%m-%d %H:%M}). 결정 사항은 `preprocessing_log.md` 참고.

## 입력 파일
{md_table(files)}
## 결측 주 (0으로 채우지 않고 결측으로 둠)
{md_table(missing)}
## 단독 수집 해상도
원본의 `0`·`<1` 개수와 고유값 수 (261주 중). 고유값이 적으면 spike를 잡기 어렵다.

{md_table(resolution, ".1f")}
## 단독 수집 측정 노이즈 (표준편차 하한 10%의 근거)
키워드·주마다 CV = 회차 간 표준편차(ddof=1) / 회차 평균. `share_over_10pct` = CV가 10%를 넘는 주의 비율. `median_of_mean` = median / √회차 수 (평균 낸 `trends`에 남는 노이즈의 대략값).

{md_table(noise)}
## 정규화 기준(100) 위치
묶음에서 회차마다 100이 된 키워드·주가 바뀌면 회차별로 스케일이 다르다는 뜻이고, 회차별 환산 후 평균하는 근거가 된다.

{md_table(peaks)}
## 환산 계수와 주별 비율 분포 (묶음, trends_level용)
`factor` = sum(묶음 1 blanket) / sum(이 묶음 blanket), 같은 회차끼리. `ratio_*`는 주별 비율(묶음 1 blanket_t / 이 묶음 blanket_t)의 분포. CV가 작고 min~max가 좁으면 상수 하나로 환산해도 된다는 근거다.

{md_table(factors, ".4f")}
## 회차 간 차이 > {RANGE_THRESHOLD} (원본 스케일)
{md_table(ranges, ".1f")}
## 키워드별 평균에 쓴 회차 수
`n_runs` = 단독(trends), `n_runs_level` = 묶음(trends_level).

{md_table(n_runs)}
## 출력
- weekly_trends.csv: {len(weekly)}행, 품목 {weekly['product_type'].nunique()}개, 주 {weekly['week'].nunique()}개 ({weekly['week'].min()} ~ {weekly['week'].max()})
- spikes.csv: {len(spikes)}건 (단독 수집값 기준)

### 품목별 spike 수 (RQ3 유행형/꾸준형 분류용)
{md_table(summary)}
### spike 크기 요약 (RQ3 분류 규칙 논의용, 규칙은 미정)
`ratio` = peak_value / baseline_mean (trends 기준만). trends_yoy는 baseline이 0 근처·음수라 비율이 의미 없어서 `rise_over_level` = (peak_value − baseline_mean) / level_mean(직전 12주 trends 평균)을 함께 본다.

{md_table(magnitude, ".2f")}
### YoY spike 시작 주의 월별 분포
월은 시작 주(일요일)의 월. 11월 집중 여부 확인용.

{md_table(months)}
### 10~12월 YoY spike와 추수감사절 주의 거리
`weeks_from_thanksgiving` = 시작 주 − 그해 추수감사절이 속한 주 (주 단위). YoY는 52주 전과 비교하므로 추수감사절 주가 해마다 앞뒤로 움직이면(예: 2018-11-18 → 2019-11-24는 52주 뒤 2019-11-17과 한 주 어긋남) 쇼핑 시즌 효과가 YoY에 남을 수 있다.

{md_table(fall, ".2f")}"""
    path.write_text(text, encoding="utf-8")


# ---------------------------------------------------------------- 실행

def run(raw_dir: Path = RAW_DIR, interim_dir: Path = INTERIM_DIR, out_dir: Path = OUT_DIR,
        mapping_path: Path = MAPPING_PATH, qc_path: Path = QC_PATH) -> None:
    bundles, singles = load_runs(raw_dir)
    runs = all_runs(bundles, singles)
    peaks = peak_positions(runs)
    ranges = range_check({**{("b", k): v for k, v in bundles.items()},
                          **{("s", k): v for k, v in singles.items()}})
    resolution = single_resolution(singles)
    noise = measurement_noise(singles)
    factors = conversion_factors(bundles)
    kw = keyword_weekly(bundles, singles, factors)

    mapping = pd.read_csv(mapping_path, dtype=str, keep_default_na=False)
    prod = product_weekly(kw, mapping)
    prod = prod.assign(o=prod["product_type"].map(MAIN_PRODUCTS.index)).sort_values(["o", "week"]).drop(columns="o")
    weekly, spikes = build_outputs(prod)

    expected = len(MAIN_PRODUCTS) * N_WEEKS
    if len(weekly) != expected or weekly["week"].min() != FIRST_WEEK:
        print(f"경고: weekly_trends {len(weekly)}행 (기대 {expected}), 첫 주 {weekly['week'].min()}")

    interim_dir.mkdir(parents=True, exist_ok=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    kw_out = kw.assign(week=kw["week"].dt.strftime("%Y-%m-%d"))
    kw_out.to_csv(interim_dir / "keyword_weekly.csv", index=False)
    factors.to_csv(interim_dir / "conversion_factors.csv", index=False)
    weekly.to_csv(out_dir / "weekly_trends.csv", index=False)
    spikes.to_csv(out_dir / "spikes.csv", index=False)
    write_qc(qc_path, runs, peaks, factors, ranges, resolution, noise, kw, weekly, spikes)

    print(f"weekly_trends.csv {len(weekly)}행, spikes.csv {len(spikes)}건, 점검 결과 {qc_path}")
    if peaks["peak_changed"].any():
        print("  회차마다 100 위치가 바뀐 조회 있음 (점검 결과 참고)")
    if not ranges.empty:
        print(f"  회차 간 차이 > {RANGE_THRESHOLD}: {len(ranges)}건")


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--raw-dir", type=Path, default=RAW_DIR)
    p.add_argument("--interim-dir", type=Path, default=INTERIM_DIR)
    p.add_argument("--out-dir", type=Path, default=OUT_DIR)
    p.add_argument("--mapping", type=Path, default=MAPPING_PATH)
    p.add_argument("--qc", type=Path, default=QC_PATH)
    args = p.parse_args()
    run(args.raw_dir, args.interim_dir, args.out_dir, args.mapping, args.qc)


if __name__ == "__main__":
    main()
