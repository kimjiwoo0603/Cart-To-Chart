# ============================================================
# chart_why.R  (김지우)  - 그래프마다 "왜 이 그래프인가" 한 줄
# ------------------------------------------------------------
# 2026-12-06 TA 조언: AI 가 시각화를 추천했더라도 "왜 이 시각화 방법이어야 하는지" 우리가 설명할 수 있어야 함
#   -> 그래프 카드 제목 옆 ⓘ 에 마우스를 올리면 이 한 줄이 보인다.
# 쓰는 곳: R/ui_common.R 의 plot_card() 가 제목으로 여기서 찾아서 자동으로 붙임 (제목이 같아야 함)
#          Overview 작은 그래프는 tab_data1.R 의 d1_story_card() 에서 직접 씀
# Streamlit 쪽 같은 글: streamlit/why_text.py (글을 고치면 같이 고치기)
# ============================================================

chart_why <- c(
  "Share of reviews that are negative, each week (4-week average)" =
    "Lines over the same weeks show WHEN negative reviews rose. Both charts share one y-axis and the orange fill is the gap to 2019, so the two groups can be compared at a glance.",
  "Clue: how much did Google searches jump?" =
    "Sorted bars rank the six products by one number. z puts every product on the same 'how unusual' scale, whatever its normal search level.",
  "Change in negative reviews during each product's search spike" =
    "Bars that start at zero show the size and direction of the change for each product, so you can check your guess in one look.",
  "Out of 10 truly negative reviews, how many did each tool find?" =
    "One number per tool (found out of 10) makes side-by-side bars the simplest fair comparison of the three tools.",
  "Share of negative reviews, 2019 vs 2020 (4-week moving average)" =
    "A line over the calendar shows when complaints rose. Laying 2019 over the same weeks removes the normal seasonal pattern, so the gap is the 2020 effect.",
  "Negative reviews: 2019 (grey) -> 2020 (orange)" =
    "A dumbbell joins each product's 2019 and 2020 values, so the length of the bar is the change itself, and all six products fit on one chart.",
  "How often reviews mention each topic" =
    "Bars compare how often each complaint topic appears, so the main reasons stand out without reading thousands of reviews.",
  "Emotions in your words (NRC dictionary)" =
    "One bar per emotion shows which feelings your words carry and how strongly, at a glance.",
  "How many stars would this person give?" =
    "Shows the predicted stars together with the words that pushed the score up or down, so you can see why the model decided.",
  "STL: searches = trend + season + remainder" =
    "Stacking data, trend, season and remainder on one time axis shows which part of a jump is normal (trend, season) and which part is the real surprise (remainder).",
  "How many times bigger was the spring 2020 surprise?" =
    "A lollipop chart on a log scale fits ratios from 0.2x to 40x on one axis. The line at 1x means 'as big as the biggest surprise in other years'.",
  "Average shoe" =
    "Drawn as a picture because the average of 2,000 photos is itself a photo. Every PC is measured from this shoe.",
  "My photo minus the average" =
    "A red-blue map shows exactly which pixels make this photo different from the average, which is the part PCA works on.",
  "Catalogue on PC1 and PC2" =
    "A scatter plot is the natural view of two scores per shoe. Colouring by category shows whether PC1 and PC2 already separate shoe types.",
  "What do the ends of PC1 and PC2 look like?" =
    "Real shoes from both ends of an axis are the easiest way to see what that PC means.",
  "The first six eigenshoes" =
    "Each eigenvector has one weight per pixel, so drawing it as a 64 x 64 picture shows which parts of the shoe it looks at.",
  "What does one PC change?" =
    "Adding and subtracting one PC from the average shoe shows its effect as a picture instead of 4,096 numbers.",
  "Is PC1 just brightness?" =
    "A scatter plot of brightness against PC1 score shows how tightly the two move together.",
  "Which PC follows brightness?" =
    "One bar per PC makes the correlation sizes easy to compare, so the PC that tracks brightness stands out.",
  "How much each PC explains" =
    "Bars show each PC's share and the line shows the running total, so you can see where adding more PCs stops helping.",
  "My photo as K scores" =
    "One bar per PC, coloured by sign, shows the photo's recipe: how much of each eigenshoe it uses.",
  "Rebuilding my photo from K PCs" =
    "Rebuilt photos side by side show directly what detail each extra K adds.",
  "Overall accuracy by K" =
    "A line over K shows the trend and where accuracy peaks, which is how we chose K = 34.",
  "Accuracy by K for each category" =
    "One line per category shows which shoe types are easy or hard at each K.",
  "Where does the distance look?" =
    "Bars per PC show which PCs make up most of the distance, in other words what the search actually looks at.",
  "Distance vs trained models" =
    "Lines over K with error bars compare the search methods on the same footing and show how stable each one is.",
  "Which categories gain?" =
    "Paired bars per category show exactly where the trained model beats the distance search.",
  "Rotate, then line up" =
    "Showing the rotated photos before and after lining up makes the fix visible.",
  "Accuracy by rotation angle" =
    "Accuracy against angle shows how fast the search breaks as the shoe turns, and how much lining up recovers.",
  "Do we need a new PCA after lining up?" =
    "Two bars compare the same task with and without a new PCA, which answers a yes/no question simply.",
  "Pixel contributions" =
    "A red-blue map shows which pixels pushed this photo's score up or down."
)
