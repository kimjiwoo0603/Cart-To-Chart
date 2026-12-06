# ============================================================
# ui_common.R  (담당: 김지우 - 공통 디자인)
# ------------------------------------------------------------
# 모든 탭이 같이 쓰는 디자인 재료를 모아 둔 파일.
#   ctc_theme      앱 전체 색·글꼴 (bslib 테마)
#   tab_intro()    탭 맨 위 "질문 + 한 줄 답" 카드
#   info_label()   입력 이름 옆 ⓘ 표시 + 마우스 올리면 설명(tooltip)
#   plot_card()    그래프 하나를 카드로 감싸기 (전체화면 버튼 포함)
#   terms_box()    접었다 펴는 용어 설명(accordion)
#   term()         용어 하나 = 쉬운 설명 + 그림 + 수식 (terms_box 안에 넣음)
#   barcode()      Home 통로 줄 오른쪽 바코드 그림 (마우스 올리면 빨간 스캔선)
# bslib 는 shiny 를 설치하면 같이 설치되는 패키지라 따로 설치할 필요 없음.
#
# [처음 읽는 사람을 위한 안내]
# 이 파일이 하는 일
#   앱의 "공통 디자인 재료"를 모아 둔 곳. 탭 파일들이 여기 함수를 불러서 같은 모양을 낸다.
#   여기를 고치면 모든 탭이 한꺼번에 바뀐다 -> 고친 뒤 탭을 2~3개 열어서 확인하기.
#
# 자주 고치는 곳
#   - 앱 전체 색, 글꼴       -> 맨 위 ctc_theme (bs_theme)
#   - 카드, 버튼, 표 모양     -> 아래쪽 CSS 글(문자열) 부분. 클래스 이름(.accent, .btn-accent 등)으로 찾기
#   - 탭 맨 위 질문 카드      -> tab_intro()
#   - 그래프 카드 + 아래 설명 -> plot_card()
#
# 디자인 규칙 (팀 합의)
#   검정 바탕, 오렌지(#FF9900)는 글자, 테두리, 밑줄에만. 오렌지로 꽉 채운 버튼은 "주 버튼" 하나만.
# ============================================================

library(bslib)

# ---- 1. 테마 -------------------------------------------------
# 검정 바탕 + 오렌지는 "포인트"로만 (글자, 테두리, 밑줄). 오렌지로 꽉 채운 면은 쓰지 않음.
# 글꼴은 Google Fonts 의 Inter 를 링크로만 불러온다(local = FALSE: 서버에 내려받지 않음).
ctc_theme <- bs_theme(
  version   = 5,
  primary   = "#FF9900",
  secondary = "#111111",
  base_font    = font_collection(font_google("Inter", local = FALSE), "system-ui", "sans-serif"),
  heading_font = font_collection(font_google("Inter", local = FALSE), "system-ui", "sans-serif"),
  "border-radius" = "0.6rem"
) |>
  bs_add_rules("
    /* 상단바: 항상 검정 */
    :root { --bslib-navbar-default-bg: #000000; --bslib-navbar-inverse-bg: #000000; }
    [data-bs-theme] .navbar.navbar-default, [data-bs-theme] .navbar { background-color: #000000 !important;
      border-bottom: 1px solid #262626; }
    .navbar .navbar-brand { color: #FFFFFF !important; font-weight: 700; letter-spacing: .02em; }
    .navbar .navbar-brand .brand-accent { color: #FF9900; }
    .navbar .nav-link { color: rgba(255,255,255,.7) !important; }
    .navbar .nav-link:hover, .navbar .nav-link.active, .navbar .nav-link.show { color: #FFFFFF !important; }
    .navbar .nav-link.active { box-shadow: inset 0 -2px 0 #FF9900; }
    .navbar bslib-input-dark-mode { color: #FFFFFF; --text-1: #FFFFFF; --text-2: #FFFFFF; }

    /* 배경: 밝은 모드 연회색, 다크 모드 검정 */
    [data-bs-theme='light'] body { background-color: #F5F5F3; }
    [data-bs-theme='dark'] body { background-color: #0B0B0B; }
    /* 카드가 아닌 상자(배너, Insight 3칸, 토이 결과)의 배경: 밝은 모드 흰색, 다크 모드 진회색 (2026-12-04 밝은 모드에서 글자가 안 보이던 문제) */
    :root, [data-bs-theme='light'] { --ctc-panel: #FFFFFF; }
    [data-bs-theme='dark'] { --ctc-panel: #161616; }
    [data-bs-theme='dark'] .card, [data-bs-theme='dark'] .bslib-value-box.default,
    [data-bs-theme='dark'] .accordion-item, [data-bs-theme='dark'] .accordion-button {
      background-color: #161616 !important; border-color: #262626; }
    [data-bs-theme='dark'] .card-header { border-color: #262626; }

    /* 버튼: 오렌지 테두리 + 글자만 (채우지 않음) */
    .btn-primary { background: transparent; color: #FF9900; border: 1.5px solid #FF9900; font-weight: 600; }
    .btn-primary:hover, .btn-primary:focus, .btn-primary:active { background: rgba(255,153,0,.12) !important;
      color: #FF9900 !important; border-color: #FF9900 !important; }
    [data-bs-theme='light'] .btn-primary, [data-bs-theme='light'] .btn-primary:hover { color: #111111 !important; }

    /* 탭 버튼: 선택된 것은 채우지 않고 오렌지 글자 + 밑줄 */
    .nav-pills .nav-link.active, .nav-pills .show > .nav-link { background: transparent; color: #FF9900;
      box-shadow: inset 0 -2px 0 #FF9900; border-radius: 0; }
    .nav-pills .nav-link { color: inherit; }
    .nav-underline .nav-link.active { color: #FF9900; border-bottom-color: #FF9900; }

    /* 보조 버튼 (Previous 등): 회색 테두리 */
    .btn-ghost { background: transparent; color: inherit; border: 1.5px solid rgba(128,128,128,.5); }
    .btn-ghost:hover { border-color: #FF9900; color: #FF9900; }
    /* 결과 한 줄 띠: 큰 예측값 + 옆에 작은 설명 */
    .result-strip .card-body { display: flex !important; flex-direction: row !important; align-items: baseline;
      gap: 1.4rem; flex-wrap: wrap; padding: .8rem 1.2rem; }
    .result-strip .card-body > * { margin: 0; }
    .result-strip .label { opacity: .7; }
    .result-strip .big { font-size: 1.6rem; font-weight: 700; }
    .result-strip .note { opacity: .85; }
    /* 포인트 상자: 왼쪽 오렌지 줄 하나 */
    .accent { border-left: 4px solid #FF9900 !important; }
    .muted-accent { border-left: 4px solid #6B6B6B !important; }
    .tab-intro .intro-q { font-weight: 600; margin-bottom: 0; }
    .tab-intro .card-body { padding: .7rem 1rem; }
    .accordion-button:not(.collapsed) { color: #FF9900; background: transparent; }
    .shiny-notification { border-left: 4px solid #FF9900; }

    /* 위쪽 입력 막대(toolbar): 입력창을 한 줄로 */
    .toolbar .card-body { padding: .8rem 1rem .2rem; }
    .toolbar .form-group, .toolbar .shiny-input-container { margin-bottom: .6rem; }
    .toolbar .btn { margin-top: 1.9rem; }
    /* 입력 막대 안의 드롭다운 목록이 카드 밖으로 펼쳐져도 잘리지 않게 */
    .toolbar, .toolbar .card-body { overflow: visible !important; }

    /* 용어 설명: 쉬운 설명 -> 그림 -> 수식(작게) */
    .term-img { width: 100%; max-width: 820px; border-radius: .5rem; margin: .2rem 0 .9rem; }
    .term-formula { font-size: .9rem; opacity: .75; }

    /* Data 1 Overview: 큰 숫자 + 태그 + 방법 단계 한 줄 */
    .d1-big { font-size: 2.2rem; font-weight: 700; line-height: 1.1; }
    .d1-big .text-body-secondary { font-size: .95rem; font-weight: 400; display: block; margin-bottom: .2rem; }
    .d1-big .d1-arrow { opacity: .5; }
    .d1-big .accent-text { color: #FF9900; }
    /* Overview 카드: When / About 를 크게 (2026-12-04) */
    .d1-wa { display: grid; grid-template-columns: 1fr 1.3fr; gap: 1rem; margin-bottom: .7rem; }
    .d1-wa-label { font-size: .78rem; letter-spacing: .08em; text-transform: uppercase; opacity: .65; }
    .d1-wa-big { font-size: 1.7rem; font-weight: 700; line-height: 1.15; }
    @media (max-width: 576px) { .d1-wa { grid-template-columns: 1fr; } }
    .accent-text { color: #FF9900; }
    .d1-groups { display: flex !important; flex-direction: column !important; gap: 1rem; justify-content: center; }
    .d1-group { display: flex; gap: .9rem; align-items: flex-start; }
    .d1-group > i, .d1-group > svg { color: #FF9900; font-size: 1.9rem; width: 2.2rem; margin-top: .2rem; }
    .d1-method-head { display: flex; gap: .8rem; align-items: center; }
    .d1-num { font-size: 2rem; font-weight: 700; color: #FF9900; line-height: 1; border: 2px solid #FF9900; border-radius: 50%;
              width: 2.8rem; height: 2.8rem; display: flex; align-items: center; justify-content: center; flex: none; }
    .d1-screen { font-family: ui-monospace, Menlo, Consolas, monospace; font-size: .8rem; background: rgba(128,128,128,.12);
                 border: 1px solid rgba(128,128,128,.35); border-radius: 6px; padding: .6rem .7rem; line-height: 1.5; }
    .d1-screen .in { opacity: .75; margin-bottom: .3rem; }
    .d1-method .card-body { display: flex; flex-direction: column; }
    .d1-method .card-body > p:last-child { margin-top: auto !important; padding-top: .6rem; }
    .d1-flow { width: 100%; border-radius: 6px; margin-top: .8rem; }
    .d1-screen .out { color: #FF9900; font-weight: 600; margin-top: .3rem; }
    .step-text > strong.accent-text { display: block; margin-bottom: .3rem; }
    .d1-tags { display: flex; flex-wrap: wrap; gap: .5rem; margin: .8rem 0 .4rem; }
    .d1-tag { border: 1px solid rgba(128,128,128,.4); border-radius: 999px; padding: .2rem .75rem; font-size: .88rem; }
    .d1-tag strong { color: #FF9900; font-weight: 600; }
    .d1-steps { display: flex !important; flex-direction: row !important; flex-wrap: wrap; gap: 1.2rem 2rem; justify-content: space-between; }
    .d1-step { display: flex; gap: .7rem; align-items: flex-start; }
    .d1-step > i, .d1-step > svg { color: #FF9900; font-size: 1.3rem; margin-top: .15rem; }

    /* Data 1 Try it: 별 5개 (회색 위에 오렌지를 별점만큼 겹침) + 긍정/부정 막대 */
    .d1-stars-row { display: flex; align-items: baseline; gap: 1rem; margin-bottom: .6rem; }
    .d1-stars { position: relative; display: inline-block; font-size: 2.6rem; line-height: 1; color: #3A3A3A; }
    .d1-of { font-size: 1.1rem; opacity: .6; font-weight: 400; }
    .d1-stars .on { position: absolute; left: 0; top: 0; overflow: hidden; white-space: nowrap; color: #FF9900; }
    .d1-tone { display: flex; height: 30px; border-radius: 6px; overflow: hidden; font-size: .85rem; font-weight: 600; margin-bottom: .4rem; }
    .d1-tone .pos { background: #6B6B6B; color: #FFFFFF; display: flex; align-items: center; padding-left: .6rem; white-space: nowrap; }
    .d1-tone .neg { background: #FF9900; color: #111111; display: flex; align-items: center; justify-content: flex-end; padding-right: .6rem; white-space: nowrap; }

    /* Home */
    .home-title { font-size: 3rem; font-weight: 800; letter-spacing: -.02em; line-height: 1.05; }
    .home-title .accent-text { color: #FF9900; }
    .stat .num { font-size: 2rem; font-weight: 700; line-height: 1.1; }
    .stat .num::after { content: ''; display: block; width: 28px; height: 3px; background: #FF9900; margin: .35rem 0; }
    .stat { font-size: .9rem; opacity: .8; }
    .aisle-row { display: flex; align-items: center; gap: 1rem; padding: .9rem .4rem;
      border-bottom: 1px solid rgba(128,128,128,.25); text-decoration: none !important; color: inherit !important; }
    .aisle-row:hover { background: rgba(255,153,0,.06); }
    /* shiny 새 버전은 actionLink 글자를 span.action-label 로 한 번 감쌈 -> 그 안의 것들도 한 줄로 */
    .aisle-row .action-label { display: contents; }
    /* 통로 줄 오른쪽 바코드: 마우스를 올리면 빨간 스캔선이 위아래로 지나감 (CSS만 사용) */
    .aisle-row .barcode { position: relative; margin-left: auto; color: inherit; opacity: .8; }
    .aisle-row .barcode::after { content: ''; position: absolute; left: -4px; right: -4px; top: 50%;
      height: 2px; background: #FF3B30; box-shadow: 0 0 6px #FF3B30; opacity: 0; }
    .aisle-row:hover .barcode::after { opacity: 1; animation: scan .9s ease-in-out infinite alternate; }
    @keyframes scan { from { top: 5%; } to { top: 90%; } }
    .aisle-row .no { font-size: 1.4rem; font-weight: 700; color: #FF9900; width: 2.5rem; }
    .aisle-row .ttl { font-weight: 600; }
    .aisle-row .q { font-size: .88rem; opacity: .7; }
    .aisle-row .go { color: #FF9900; }
    .home-use { padding: .9rem 0; border-top: 1px solid rgba(128,128,128,.25); }
    .home-use .hu-name { color: #FF9900; font-weight: 700; font-size: .95rem; letter-spacing: .04em; text-transform: uppercase; }
    .home-use .hu-data { font-size: 1.6rem; font-weight: 700; line-height: 1.3; margin: .2rem 0; }
    .home-use .hu-for { font-size: 1.15rem; opacity: .85; }
    .home-use.final .hu-data { color: #FF9900; }
    .home-use .hu-tag { display: inline-block; border: 1px solid #FF9900; color: #FF9900; border-radius: 4px;
                        font-size: .72rem; font-weight: 700; padding: 0 .35rem; margin-right: .55rem; vertical-align: middle; }
    .aisle-tags { display: flex; flex-wrap: wrap; gap: .35rem; margin-top: .4rem; }
    .aisle-tags .d1-tag { font-size: .78rem; padding: .1rem .55rem; }
    /* Data 1: 큰 단어 칸 (아이콘 + 큰 단어 + 작은 설명) */
    .d1-key { display: flex; gap: .9rem; align-items: flex-start; height: 100%; }
    .d1-key > i, .d1-key > svg { color: #FF9900; font-size: 1.7rem; width: 2rem; margin-top: .25rem; flex: none; }
    .d1-key .k-label { font-size: .78rem; letter-spacing: .06em; text-transform: uppercase; opacity: .65; }
    .d1-key .k-big { font-size: 1.25rem; font-weight: 700; line-height: 1.3; margin: .1rem 0 .25rem; }
    .d1-key .k-small { font-size: .9rem; opacity: .8; }
    .d1-one { font-size: 1.2rem; font-weight: 700; line-height: 1.45; margin-bottom: .3rem; }
    .d1-why { font-size: 1.15rem; font-weight: 600; }
    .d1-mini-steps { display: flex; flex-direction: column; gap: .7rem; margin: .6rem 0 1rem; }
    .d1-plan-item { margin-bottom: .55rem; }
    /* Insight 탭: 최종 인사이트 큰 글씨 + TOY 배지 */
    .insight-hero .k-label { font-size: .8rem; letter-spacing: .08em; text-transform: uppercase; opacity: .65; }
    .insight-big { font-size: 2rem; font-weight: 700; line-height: 1.35; margin-top: .4rem; }
    /* Insight 탭 Final insight: 배너 + 3칸 + How it works (3칸은 Home 에도) */
    .ins-hero { position: relative; display: grid; grid-template-columns: 5fr 7fr; gap: 1.5rem; align-items: center;
                border: 1px solid rgba(255,153,0,.55); border-radius: 14px; padding: 1.4rem 1.6rem;
                background: radial-gradient(circle at 18% 60%, rgba(255,153,0,.16), transparent 55%), var(--ctc-panel); }
    .ins-l1 { font-size: 2.1rem; font-weight: 700; line-height: 1.15; }
    .ins-l2 { font-size: 3.6rem; font-weight: 800; color: #FF9900; line-height: 1.05; margin: .15rem 0 .6rem; }
    .ins-l3 { font-size: 1.35rem; line-height: 1.4; opacity: .92; }
    .ins-bubble { background: #F3E6D3; color: #1A1A1A; font-weight: 700; border-radius: 999px; padding: .7rem 1.2rem;
                  display: inline-flex; align-items: center; gap: .4rem; }
    .ins-hero > .ins-bubble { position: absolute; top: 1rem; right: 1.2rem; transform: rotate(-6deg); font-size: 1.05rem; }
    .ins-card { height: 100%; border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 1.1rem 1.2rem; background: var(--ctc-panel);
      display: flex; flex-direction: column; }
    .ins-card > .btn { margin-top: auto !important; align-self: flex-start; }
    .ins-head { display: flex; gap: .6rem; align-items: center; font-size: 1.02rem; }
    .ins-head > i, .ins-head > svg { color: #FF9900; font-size: 1.5rem; }
    .ins-q { font-size: 1.45rem; font-weight: 700; margin: .5rem 0 .7rem; line-height: 1.25; }
    .ins-row { display: flex; gap: 1rem; align-items: center; justify-content: space-between; }
    .ins-small { opacity: .8; }
    .ins-pill-row { display: flex; gap: .6rem; align-items: center; margin-bottom: .5rem; }
    .ins-pill { background: rgba(128,128,128,.25); border-radius: 999px; padding: .2rem .7rem; font-size: .9rem; white-space: nowrap; }
    .ins-bigicon { color: #FF9900; font-size: 3.2rem; opacity: .9; }
    .ins-check { display: flex; gap: .55rem; align-items: center; font-size: 1.05rem; margin-bottom: .35rem; }
    .ins-check > i, .ins-check > svg { color: #FF9900; }
    .ins-how { border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 1.1rem 1.3rem; background: var(--ctc-panel); }
    .ins-how-title { font-size: 1.3rem; font-weight: 700; display: flex; gap: .55rem; align-items: center; margin-bottom: .8rem; }
    .ins-how-title > i, .ins-how-title > svg { color: #FF9900; }
    .ins-how-row { display: flex; flex-wrap: wrap; gap: 1rem; align-items: center; justify-content: space-between; }
    .ins-step { text-align: center; max-width: 220px; }
    .ins-circle { width: 84px; height: 84px; border-radius: 50%; margin: 0 auto .6rem; display: flex; align-items: center; justify-content: center;
                  background: rgba(255,153,0,.12); border: 1px solid rgba(255,153,0,.5); color: #FF9900; font-size: 2rem; }
    .ins-step-t { font-weight: 700; font-size: 1.08rem; }
    .ins-step-n { font-size: .9rem; opacity: .75; }
    .ins-arrow { color: rgba(128,128,128,.8); font-size: 1.4rem; }
    .ins-bubble-2 { font-size: 1.15rem; border-radius: 22px; padding: 1rem 1.3rem; max-width: 330px; }
    .ins-bubble-2 svg { color: #1A1A1A; flex: none; }
    @media (max-width: 900px) { .ins-hero { grid-template-columns: 1fr; } .ins-l2 { font-size: 2.6rem; } .ins-hero > .ins-bubble { position: static; transform: none; } }
    .badge-toy { border: 1px solid #FF9900; color: #FF9900; border-radius: 4px; padding: .05rem .45rem; font-size: .8rem; font-weight: 700; letter-spacing: .08em; }
    .d1-plan-item .when { color: #FF9900; font-weight: 600; margin-right: .4rem; }
    /* 토이: 주의 한 줄 + 체크박스 목록 */
    .plan-alert { font-size: 1.3rem; font-weight: 600; line-height: 1.4; padding: .4rem 0 1rem; display: flex; gap: .6rem; align-items: baseline; }
    .plan-alert > i, .plan-alert > svg { color: #FF9900; }
    .plan-alert.calm { font-weight: 500; opacity: .85; }
    /* 체크리스트: 한 줄 = 테두리 상자 [체크박스 | 날짜(주황) + 업무(굵게) / 할 일] (2026-12-03 정렬 개선) */
    .plan-checks .shiny-options-group { display: flex; flex-direction: column; gap: .7rem; }
    .plan-checks .checkbox { margin: 0; }
    .plan-checks .checkbox label { display: flex; align-items: center; gap: 1.1rem; width: 100%; cursor: pointer;
      border: 1px solid rgba(255,153,0,.35); border-radius: 10px; padding: .9rem 1.1rem; }
    .plan-checks .checkbox label:hover { border-color: #FF9900; }
    .plan-checks input[type=checkbox] { accent-color: #FF9900; width: 1.35rem; height: 1.35rem; flex: none; margin: 0; }
    .plan-checks .when { color: #FF9900; font-weight: 700; font-size: 1.2rem; margin-right: .5rem; }
    .plan-checks .pc-who { font-weight: 700; font-size: 1.2rem; }
    .plan-checks .pc-what { opacity: .8; font-size: 1.02rem; margin-top: .15rem; }
    .plan-checks input:checked + span { text-decoration: line-through; opacity: .5; }
    /* 토이 맨 위 큰 제목 */
    .toy-title { margin: 1.2rem 0 1.2rem; }
    .toy-title h2 { font-weight: 800; font-size: 2rem; margin-bottom: .3rem; }
    /* 입력: 번호 단계 + 넓은 간격 */
    /* 토이 '먼저 할 일' 흐름도 (tab_insight.R output$insight_plan_flow). .on = 지금 입력이 지나가는 길 */
    .fl-row { display: grid; grid-template-columns: minmax(0, 1fr) 4.2rem minmax(0, .55fr); gap: .5rem; align-items: center; }
    .fl-q { border: 1px dashed rgba(128,128,128,.45); border-radius: 10px; padding: .5rem .8rem; opacity: .5; }
    .fl-q.on { border: 1px solid #FF9900; opacity: 1; }
    .fl-no { color: #FF9900; font-weight: 700; margin-right: .45rem; }
    .fl-sub { display: block; font-size: .8rem; opacity: .75; }
    .fl-lab { font-size: .85rem; opacity: .45; text-align: center; }
    .fl-lab.on { opacity: 1; color: #FF9900; font-weight: 700; }
    .fl-res { border: 1px solid rgba(128,128,128,.35); border-radius: 999px; padding: .35rem .7rem; text-align: center; font-weight: 600; opacity: .45; }
    .fl-res.on { border: 2px solid #FF9900; color: #FF9900; opacity: 1; }
    .fl-down { padding: .2rem 0 .2rem 1.2rem; font-size: .85rem; opacity: .45; }
    .fl-down.on { opacity: 1; color: #FF9900; font-weight: 700; }
    .fl-after { display: flex; flex-wrap: wrap; gap: .45rem; align-items: center; margin: 1rem 0; }
    .fl-step { border: 1px solid rgba(128,128,128,.35); border-radius: 10px; padding: .45rem .75rem; opacity: .5; flex: 1 1 9rem; }
    .fl-step.on { border-color: #FF9900; opacity: 1; }
    .fl-final strong { color: #FF9900; font-size: 1.15rem; }
    .fl-arr { color: #FF9900; }
    .plan-form .plan-step { position: relative; padding-left: 2.6rem; margin-bottom: 1.4rem; }
    .plan-form .plan-no { position: absolute; left: 0; top: 0; width: 1.8rem; height: 1.8rem; border-radius: 50%;
      border: 1.5px solid #FF9900; color: #FF9900; font-weight: 700; display: flex; align-items: center; justify-content: center; }
    .plan-form .plan-step > .shiny-input-container > label, .plan-form .plan-step > .form-group > label { font-weight: 600; }
    /* 주요 행동 버튼 = 주황으로 채움 (이 버튼만) */
    .btn-accent { background: #FF9900; color: #111111; border: 1.5px solid #FF9900; font-weight: 700; padding: .6rem 1rem; }
    .btn-accent:hover, .btn-accent:focus, .btn-accent:active { background: #FFB240 !important; color: #111111 !important; border-color: #FFB240 !important; }
    /* 먼저 할 일 (상태) + 근거 */
    .plan-first, .plan-warn { height: 100%; border: 1px solid rgba(128,128,128,.3); border-radius: 12px; padding: 1.1rem 1.3rem;
      background: var(--ctc-panel); margin-bottom: 1rem; }
    .plan-first .pf-label, .plan-warn .pw-label { font-size: .85rem; letter-spacing: .08em; text-transform: uppercase; opacity: .7;
      display: flex; gap: .5rem; align-items: center; }
    .plan-first .pf-job { font-size: 2.6rem; font-weight: 800; color: #FF9900; line-height: 1.1; margin-top: .3rem; }
    .plan-first .pf-head { font-size: 1.25rem; font-weight: 700; margin-bottom: .8rem; }
    .plan-first .pf-why { border-top: 1px solid rgba(128,128,128,.3); padding-top: .7rem; font-size: .98rem; }
    .plan-first .pf-why ul { margin: .3rem 0 0; padding-left: 1.2rem; opacity: .85; }
    /* 주의 카드: 숫자를 크게 */
    .plan-warn { border-color: rgba(255,153,0,.6); }
    .plan-warn .pw-label > i, .plan-warn .pw-label > svg { color: #FF9900; font-size: 1.1rem; }
    .plan-warn .pw-big { font-size: 2.6rem; font-weight: 800; color: #FF9900; line-height: 1.1; margin: .3rem 0 .5rem; }
    .plan-warn .pw-sub { font-size: 1.05rem; line-height: 1.5; }
    .plan-warn .pw-note { font-size: .85rem; opacity: .65; margin-top: .4rem; }
    .plan-warn.calm { border-color: rgba(128,128,128,.3); }
    .plan-warn.calm .pw-big { color: inherit; }

    /* 읽기 쉬운 화면 (2026-12-03): 아이콘 칸 대신 '질문 -> 큰 답 -> 한 줄' 과 번호 목록
       answer-block = 탭 맨 위 큰 답 / big-list = 번호 + 큰 한 줄 + 작은 근거 / story-row = Home 이야기 3줄 */
    .answer-block { padding: 1.4rem 0 1.1rem; border-bottom: 1px solid rgba(128,128,128,.25); margin-bottom: 1.2rem; }
    .answer-block .ab-q { color: #FF9900; font-weight: 600; font-size: 1.05rem; margin-bottom: .35rem; }
    .answer-block .ab-a { font-size: 2.1rem; font-weight: 800; line-height: 1.2; max-width: 980px; }
    .answer-block .ab-sub { font-size: 1.3rem; font-weight: 500; line-height: 1.4; margin-top: .45rem; max-width: 980px; opacity: .9; }
    .answer-block .ab-note { font-size: 1.05rem; opacity: .75; margin-top: .55rem; max-width: 980px; }
    .big-list { margin: .2rem 0 1rem; }
    .big-list .bl-row { display: grid; grid-template-columns: 3.2rem 1fr; gap: .4rem 1rem; padding: .9rem 0;
                        border-top: 1px solid rgba(128,128,128,.22); }
    .big-list .bl-row:first-child { border-top: none; }
    .big-list .bl-no { font-size: 2rem; font-weight: 800; color: #FF9900; line-height: 1; }
    .big-list .bl-main { font-size: 1.35rem; font-weight: 700; line-height: 1.3; }
    .big-list .bl-note { font-size: .98rem; opacity: .75; margin-top: .2rem; }
    .story-row { display: grid; grid-template-columns: 11rem 1fr auto; gap: 1.4rem; align-items: center;
                 padding: 1.3rem 0; border-top: 1px solid rgba(128,128,128,.25); }
    .story-row .sr-big { font-size: 2.7rem; font-weight: 800; color: #FF9900; line-height: 1; }
    .story-row .sr-label { font-size: .85rem; letter-spacing: .08em; text-transform: uppercase; opacity: .65; }
    .story-row .sr-text { font-size: 1.3rem; font-weight: 600; line-height: 1.35; }
    .story-row .sr-sub { font-size: 1rem; opacity: .75; margin-top: .25rem; }
    /* 도움말(ⓘ) 말풍선: 한국어가 단어 중간에서 끊기지 않게, 넓게 (한두 줄로 읽히게) */
    .tooltip-inner { word-break: keep-all; max-width: 560px; text-align: left; font-size: .92rem; line-height: 1.5; padding: .5rem .75rem; }
    /* 그래프 위 축 설명 한 줄 (작고 흐리게) */
    .why-tip div { margin-bottom: .3rem; } .why-tip div:last-child { margin-bottom: 0; }
    .why-tip strong { color: #FF9900; }
    .fx-note { font-size: .8rem; opacity: .75; text-align: center; margin: -.4rem 0 .6rem; cursor: help; }
    .axis-note { font-size: .8rem; opacity: .7; line-height: 1.35; margin-bottom: .25rem; }
    /* Home 흐름 3줄 (Why / How / What we got): 왼쪽 작은 주황 이름표 + 오른쪽 한 문장, 줄 사이 얇은 선 */
    .why-how { border-left: 3px solid #FF9900; padding-left: 1.2rem; max-width: 1100px; }
    .why-how .wh-row { display: grid; grid-template-columns: 8.5rem 1fr; gap: 1rem; padding: .55rem 0;
                       border-top: 1px solid rgba(128,128,128,.2); }
    .why-how .wh-row:first-child { border-top: none; }
    .why-how .wh-label { color: #FF9900; font-weight: 700; font-size: .9rem; letter-spacing: .08em; text-transform: uppercase; padding-top: .2rem; }
    .why-how .wh-text { font-size: 1.12rem; line-height: 1.45; }
    @media (max-width: 700px) { .why-how .wh-row { grid-template-columns: 1fr; gap: .2rem; } }
    .home-eyebrow { font-size: .95rem; letter-spacing: .12em; text-transform: uppercase; opacity: .7; margin-bottom: .6rem; }
    .home-more { opacity: .8; padding-top: 1rem; border-top: 1px solid rgba(128,128,128,.25); }
    @media (max-width: 900px) { .story-row { grid-template-columns: 1fr; gap: .5rem; } .answer-block .ab-a { font-size: 1.6rem; } }

    /* Our Shoes 신발장: 검정 무광 장 + 칸마다 위에서 비추는 따뜻한 조명 + 얇은 호두나무 선반 + 유리문 두 짝
       (문은 탭을 열 때마다 양쪽으로 열림. 신발 사진은 배경을 지운 PNG, build/build_shoe_cutouts.R) */
    .cabinet { position: relative; perspective: 1600px; padding: 10px; border-radius: 12px;
      background: #121212; border: 1px solid #2C2C2C; box-shadow: 0 24px 40px -18px rgba(0,0,0,.8); }
    .cabinet .shelf { position: relative; min-height: 160px; margin: 0 0 10px; padding: 2rem 1rem 0;
      align-items: flex-end; gap: 1.1rem; border-radius: 6px 6px 0 0;
      background: radial-gradient(ellipse 60% 85% at 50% 0%, rgba(255,196,128,.20), rgba(255,196,128,0) 70%), #1A1A1A;
      border-bottom: 8px solid #6E4A2C; box-shadow: inset 0 1px 0 rgba(255,214,160,.35), 0 3px 0 #4A301B; }
    .cabinet .shelf:last-child { margin-bottom: 0; }
    .cabinet .shelf .plate { position: absolute; top: .55rem; left: .8rem; min-width: 0; padding: 0; border: none;
      background: none; color: #D9B37C; font-size: .72rem; letter-spacing: .14em; text-transform: uppercase; }
    .cabinet .shoe-slot img { height: 92px; max-width: 150px; background: none; padding: 0; border-radius: 0;
      filter: drop-shadow(0 7px 6px rgba(0,0,0,.65)); transition: transform .2s, filter .2s; }
    .cabinet .shoe-slot:hover img { transform: translateY(-6px) scale(1.04); }
    .cabinet .shoe-slot.picked img { outline: none; filter: drop-shadow(0 0 10px rgba(255,153,0,.75)); }
    .cabinet .shoe-slot .cat { color: #9A9A9A; font-size: .7rem; letter-spacing: .06em; margin: .35rem 0 .25rem; }
    .cabinet .door { position: absolute; top: 10px; bottom: 10px; width: calc(50% - 10px); pointer-events: none;
      background: linear-gradient(115deg, rgba(255,255,255,.10), rgba(255,255,255,0) 40%), rgba(24,24,24,.82);
      border: 3px solid #2E2E2E; border-radius: 8px; }
    .cabinet .door::after { content: ''; position: absolute; top: 40%; width: 4px; height: 90px; border-radius: 2px;
      background: linear-gradient(180deg, #E6C48F, #9C7A45); }
    .cabinet .door.left  { left: 10px;  transform-origin: left center;  animation: door-left 1.3s ease-in-out .25s forwards; }
    .cabinet .door.right { right: 10px; transform-origin: right center; animation: door-right 1.3s ease-in-out .25s forwards; }
    .cabinet .door.left::after  { right: 12px; }
    .cabinet .door.right::after { left: 12px; }
    @keyframes door-left  { 80% { opacity: 1; } to { transform: rotateY(-100deg); opacity: 0; } }
    @keyframes door-right { 80% { opacity: 1; } to { transform: rotateY(100deg);  opacity: 0; } }

    /* Our Shoes 신발장: 선반(아래 두꺼운 판) + 이름표 + 신발 */
    .shelf { display: flex; align-items: flex-end; gap: .7rem; padding: .8rem .6rem 0; margin-bottom: 1.1rem;
      border-bottom: 10px solid #3A3A3A; box-shadow: 0 8px 8px -6px rgba(0,0,0,.7); min-height: 120px; }
    [data-bs-theme='light'] .shelf { border-bottom-color: #CFC8BC; box-shadow: 0 8px 8px -6px rgba(0,0,0,.15); }
    .shelf .plate { align-self: center; min-width: 70px; text-align: center; font-size: .8rem; font-weight: 600;
      color: #FF9900; border: 1px solid #FF9900; border-radius: .3rem; padding: .15rem .4rem; }
    .shoe-slot { cursor: pointer; text-align: center; }
    .shoe-slot img { height: 80px; width: auto; max-width: 110px; background: #FFFFFF; border-radius: .4rem;
      padding: 2px; transition: transform .15s; }
    .shoe-slot:hover img { transform: translateY(-5px); }
    .shoe-slot.picked img { outline: 3px solid #FF9900; outline-offset: 2px; }
    .shoe-slot .cat { font-size: .75rem; opacity: .7; margin: .2rem 0 .3rem; }

    /* 사진 타일, 단계 설명 */
    .shoe-tile { text-align: center; font-size: .85rem; }
    .shoe-tile img { width: 100%; max-width: 140px; border-radius: .5rem; background: #FFFFFF; }
    .step-text { font-size: 1.02rem; line-height: 1.6; opacity: .9; margin-bottom: .8rem; }
  ")

# ---- 카트 로고 (그림 파일 없이 SVG 도형으로 직접 그림) ----------
# 손잡이 + 바구니 + 바퀴 2개, 바구니 안에 막대그래프 3개 = "Cart To Chart"
# size: 높이(px). 색은 오렌지 테두리 + 막대는 글자색을 따라감(currentColor)
ctc_logo <- function(size = 28) {
  tags$svg(viewBox = "0 0 64 48", height = size, width = size * 64 / 48,
    style = "vertical-align: middle; margin-right: .45rem;",
    tags$path(d = "M2 6 H10 L17 32 H52", fill = "none", stroke = "#FF9900",
              `stroke-width` = 4, `stroke-linecap` = "round", `stroke-linejoin` = "round"),
    tags$path(d = "M12 12 H58 L52 28 H16 Z", fill = "none", stroke = "#FF9900",
              `stroke-width` = 4, `stroke-linejoin` = "round"),
    tags$rect(x = 22, y = 20, width = 6, height = 8,  fill = "currentColor"),
    tags$rect(x = 32, y = 14, width = 6, height = 14, fill = "currentColor"),
    tags$rect(x = 42, y = 17, width = 6, height = 11, fill = "currentColor"),
    tags$circle(cx = 22, cy = 41, r = 4, fill = "#FF9900"),
    tags$circle(cx = 47, cy = 41, r = 4, fill = "#FF9900")
  )
}

# 상단바 왼쪽 제목: 카트 로고 + Cart To Chart (Chart 만 오렌지)
ctc_title <- tags$span(ctc_logo(26), "Cart To ", tags$span(class = "brand-accent", "Chart"))

# ---- 2. 탭 맨 위 소개 카드 ------------------------------------
# question: 이 탭이 묻는 질문 / answer: 한 줄 결론(정해지기 전이면 비워도 됨)
tab_intro <- function(question, answer = NULL) {
  card(class = "tab-intro accent",
    card_body(
      p(class = "intro-q", question),
      if (!is.null(answer)) p(class = "text-body-secondary mb-0 mt-1", answer)
    )
  )
}

# 큰 답 블록: 질문(작은 주황) -> 답(아주 큰 글씨) -> 한 줄 메모. 아이콘 없음
# sub = 큰 답 바로 아래 작은 글씨 한 줄 (선택)
answer_block <- function(question, answer, note = NULL, sub = NULL) {
  div(class = "answer-block",
      div(class = "ab-q", question), div(class = "ab-a", answer),
      if (!is.null(sub)) div(class = "ab-sub", sub),
      if (!is.null(note)) div(class = "ab-note", note))
}
# 번호 목록: list(c("큰 한 줄", "작은 근거"), ...) -> 1 / 2 / 3 이 크게
big_list <- function(items) {
  div(class = "big-list", lapply(seq_along(items), function(i)
    div(class = "bl-row", div(class = "bl-no", i),
        div(div(class = "bl-main", items[[i]][1]),
            if (length(items[[i]]) > 1) div(class = "bl-note", items[[i]][2])))))
}

# ---- 3. 입력 이름 + ⓘ 설명 -------------------------------------
# 예) sliderInput("search_K", info_label("Number of PCs (K)", "설명"), ...)
info_label <- function(label, help) {
  tooltip(span(label, icon("circle-info", class = "text-body-secondary")), help)
}

# 그래프 제목 + ⓘ (마우스를 올리면 한국어 도움말 4칸: 그래프 / 축 / 왜 / 결론, R/chart_why.R)
#   why = chart_why 의 한 항목 c(kind, axes, why, so)
why_label <- function(title, why) {
  tooltip(span(title, icon("circle-info", class = "text-body-secondary")), why_html(why))
}
why_html <- function(why) {
  div(class = "why-tip", lapply(names(why_labels), function(k) div(strong(why_labels[[k]]), " · ", why[[k]])))
}
# 카드가 아닌 곳의 그래프 제목: 굵은 제목 + ⓘ 도움말 + 축 한 줄 (chart_why / chart_axes 에서 찾음)
why_title <- function(title) {
  tagList(div(class = "small fw-semibold mt-1", why_label(title, chart_why[[title]])),
          div(class = "axis-note", chart_axes[[title]]))
}
# 수식 + 아래 작은 "What this formula says" ⓘ (마우스를 올리면 한국어 한 줄, R/chart_why.R 의 fx_ko)
fx <- function(tex) {
  hit <- Filter(function(x) grepl(x[1], tex, fixed = TRUE), fx_ko)
  if (length(hit) == 0) return(tex)
  div(class = "fx", tex,
      div(class = "fx-note", tooltip(span(icon("circle-info"), "What this formula says"), hit[[1]][2])))
}

# ---- 4. 그래프 카드 ------------------------------------------
# full_screen = TRUE 이면 카드 오른쪽 아래에 확대 버튼이 생긴다 (시연 때 크게 보기)
# 제목이 R/chart_why.R 의 chart_why 에 있으면 제목 옆 ⓘ 에 "왜 이 그래프인가" 한 줄을 붙임 (2026-12-06 TA 조언)
plot_card <- function(title, ..., footer = NULL) {
  has_why <- is.character(title) && title %in% names(chart_why)
  card(full_screen = TRUE,
    card_header(if (has_why) why_label(title, chart_why[[title]]) else title),
    # 축 설명 한 줄 (R/chart_why.R 의 chart_axes): x, y 가 무엇인지 + 지표면 계산식
    card_body(if (is.character(title) && !is.na(chart_axes[title])) div(class = "axis-note", chart_axes[[title]]), ...),
    if (!is.null(footer)) card_footer(footer)
  )
}

# ---- 5. 용어 설명 (접었다 펴기) ---------------------------------
# terms: c("용어" = "설명", ...) 형태. 처음에는 모두 접혀 있다.
terms_box <- function(terms, title = "Key terms") {
  card(
    card_header(title),
    # 용어마다 패널 하나씩 만든 뒤 do.call 로 accordion() 에 한꺼번에 넣는다
    # 설명이 글자 하나면 p() 로 감싸고, term() 으로 만든 것(글+그림+수식)이면 그대로 넣는다
    do.call(accordion, c(list(open = FALSE),
      # 용어 이름 옆 ⓘ = 한국어 설명 (R/chart_why.R 의 terms_ko)
      unname(Map(function(t, d) accordion_panel(
                   if (t %in% names(terms_ko)) tagList(t, tooltip(icon("circle-info", class = "text-body-secondary ms-1"), terms_ko[[t]])) else t,
                   if (is.character(d)) p(d) else d, value = t),
                 names(terms), terms))))
  )
}

# 용어 하나: 쉬운 설명(문단 여러 개 가능) + 그림(www/ 안 파일, 선택) + 수식(선택)
# 예) term(c("첫 문단", "둘째 문단"), img = "terms/pca_axes.png", formula = "\\[ ... \\]")
term <- function(text, img = NULL, formula = NULL) {
  tagList(
    lapply(text, p),
    if (!is.null(img)) tags$img(src = img, class = "term-img", alt = ""),
    if (!is.null(formula)) div(class = "term-formula", fx(formula))
  )
}

# 바코드 그림 (SVG 막대). 막대 굵기를 seed 로 정해서 통로마다 다른 모양
# 색은 글자색을 따라감(currentColor) -> 다크/라이트 모드 모두 보임
barcode <- function(seed, width = 70, height = 30) {
  w <- c(1, 2, 1, 3, 1, 1, 2, 1, 3, 2, 1, 1, 2, 3, 1, 2, 1)
  w <- w[(seq_along(w) + seed) %% length(w) + 1]      # 통로마다 순서를 조금 바꿈
  x <- cumsum(c(0, head(w, -1) + 1.5))                # 막대 시작 위치 (막대 사이 1.5 간격)
  # svg 에는 CSS 스캔선(::after)을 못 붙여서 span 으로 한 번 감쌈
  span(class = "barcode",
    tags$svg(viewBox = paste(0, 0, max(x + w), 30), width = width, height = height,
             preserveAspectRatio = "none", style = "display: block;",
             lapply(seq_along(w), function(i) tags$rect(x = x[i], y = 0, width = w[i], height = 30,
                                                        fill = "currentColor"))))
}

# ---- 6. 단계 이동 버튼 ([Previous] / [Next]) -------------------
# navset 의 id, 단계 제목들, 이전/다음 버튼 id 를 받아서
# 버튼을 누르면 앞/뒤 단계로 nav_select() 한다. (Explain PCA 에서 사용)
# 화면 쪽 버튼: 첫 단계에서는 Previous, 마지막 단계에서는 Next step 을 숨김 (conditionalPanel = 브라우저에서 바로 판단)
step_buttons <- function(nav_id, steps, prev_id, next_id) {
  div(class = "d-flex justify-content-between mb-3",
    conditionalPanel(sprintf("input.%s && input.%s != '%s'", nav_id, nav_id, steps[1]),
      actionButton(prev_id, "Previous", icon = icon("arrow-left"), class = "btn-ghost")),
    conditionalPanel(sprintf("input.%s != '%s'", nav_id, steps[length(steps)]), class = "ms-auto",
      actionButton(next_id, "Next step", icon = icon("arrow-right"), class = "btn-primary")))
}
step_nav_server <- function(input, nav_id, steps, prev_id, next_id) {
  move <- function(by) {
    now <- match(input[[nav_id]], steps)
    if (is.na(now)) now <- 1
    nav_select(nav_id, steps[min(max(now + by, 1), length(steps))])
  }
  observeEvent(input[[prev_id]], move(-1))
  observeEvent(input[[next_id]], move(+1))
}

# ---- 7. 위쪽 입력 막대 -----------------------------------------
# 사이드바 대신 입력창을 화면 위에 가로 한 줄로 놓는다. col_widths 합 = 12
toolbar <- function(..., col_widths) {
  card(class = "toolbar", card_body(layout_columns(col_widths = col_widths, ...)))
}

# ---- 8. 결과 한 줄 띠 -------------------------------------------
# 예) result_strip("Predicted", "Sandals", "Actual: Sandals | Correct", ok = TRUE)
# ok = TRUE 면 왼쪽 오렌지 줄, FALSE 면 회색 줄
result_strip <- function(label, value, ..., ok = TRUE) {
  card(class = paste("result-strip", if (isTRUE(ok)) "accent" else "muted-accent"),
    card_body(span(class = "label", label), span(class = "big", value),
              lapply(list(...), function(x) span(class = "note", x))))
}
