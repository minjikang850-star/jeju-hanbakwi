"""오늘의 바당 추천 (docs/api.md 의 GET /coast/today).

지금 시각(한국) · 계절 · 날씨 · 일출·일몰을 보고 "오늘의 주제" 하나를 정한 뒤, 그 주제의 해시태그가 붙은 장소를 고릅니다.
주제는 위에서부터 먼저 맞는 것 하나입니다.
  1) 비 · 눈 · 센 바람  → 바람 피해 즐기는 바다 (카페 · 국물 · 해산물, 실내 가게만)
  2) 밤                 → 밤바다 · 포구 (회 · 해산물)
  3) 해 뜰 무렵          → 일출
  4) 해 질 녘            → 노을
  5) 낮 (계절)           → 여름 해수욕 · 가을 산책 · 겨울 절경 드라이브 · 봄 배 타기
날씨 · 일출·일몰을 못 받아도 추천은 합니다(계절 · 어림 시각으로).
같은 날 같은 주제면 같은 곳이 나오고, 날마다 시작점을 돌려 다른 곳이 먼저 나옵니다.
"""

from datetime import date, datetime

from services import sea_state, sun_times, weather as weather_service

PICK_COUNT = 6
WINDY_MS = 10  # 이보다 세면 바닷가 걷기가 힘들어 "바람 피하기" 로

# 일출·일몰을 못 받았을 때 쓰는 달별 어림 시각 (제주, 분). 한국천문연구원 값의 달 가운데쯤.
APPROX_SUN = {
    1: (7 * 60 + 35, 17 * 60 + 45), 2: (7 * 60 + 15, 18 * 60 + 15), 3: (6 * 60 + 45, 18 * 60 + 40),
    4: (6 * 60 + 5, 19 * 60 + 5), 5: (5 * 60 + 40, 19 * 60 + 30), 6: (5 * 60 + 30, 19 * 60 + 45),
    7: (5 * 60 + 40, 19 * 60 + 45), 8: (6 * 60, 19 * 60 + 20), 9: (6 * 60 + 20, 18 * 60 + 45),
    10: (6 * 60 + 40, 18 * 60 + 5), 11: (7 * 60 + 5, 17 * 60 + 35), 12: (7 * 60 + 25, 17 * 60 + 25),
}

# 주제: 제목 · 한 줄 이유 · 찾을 해시태그(하나라도 있으면) · 화면에서 "더 보기"로 거를 대표 태그
THEMES = {
    # 비 · 바람: 바깥을 걷는 곳(산책길 · 포구)은 빼고 실내인 가게만
    "shelter": {"title": "비·바람 피해 즐기는 바다", "tags": ["카페", "해장국", "국수", "해산물", "베이커리"], "tag": "카페",
                "reason": "바닷가를 걷기 어려운 날이에요. 창밖으로 바다를 보는 카페나 몸을 녹일 국물 · 해산물 집을 골랐어요."},
    "night": {"title": "밤바다와 포구의 저녁", "tags": ["회", "해산물", "갈치", "포구"], "tag": "회",
              "reason": "해가 졌어요. 불 켜진 포구를 걷고 싱싱한 회 · 해산물로 하루를 마무리해 보세요."},
    "sunrise": {"title": "바다 위로 뜨는 해", "tags": ["일출"], "tag": "일출",
                "reason": "곧 해가 떠요. 동쪽 바다에서 해돋이를 맞아 보세요."},
    "sunset": {"title": "오늘의 노을 바다", "tags": ["노을"], "tag": "노을",
               "reason": "해 질 녘이 다가와요. 노을이 고운 바다로 가 보세요."},
    "swim": {"title": "물놀이하기 좋은 바다", "tags": ["해수욕", "물가 체험", "스노클링", "카약", "서핑"], "tag": "해수욕",
             "reason": "물에 들어가기 좋은 계절이에요. 얕고 맑은 해변과 물놀이 체험을 골랐어요."},
    "boat": {"title": "봄바다 배 타고 한 바퀴", "tags": ["배 타기", "배·물 체험"], "tag": "배 타기",
             "reason": "바다가 잔잔해지는 봄이에요. 배를 타고 섬과 해안 절벽을 바다 쪽에서 보세요."},
    "walk": {"title": "선선한 바닷길 산책", "tags": ["산책", "지질·풍경"], "tag": "산책",
             "reason": "걷기 좋은 계절이에요. 바다를 따라 이어지는 산책길을 골랐어요."},
    "scenic": {"title": "겨울 바다 절경 드라이브", "tags": ["지질·풍경", "지질", "드라이브"], "tag": "지질·풍경",
               "reason": "겨울 바다는 물빛이 더 짙어요. 차로 돌며 해안 절경을 보고, 바람이 세면 차 안에서 바다를 즐겨요."},
}

SEASONS = {12: "겨울", 1: "겨울", 2: "겨울", 3: "봄", 4: "봄", 5: "봄",
           6: "여름", 7: "여름", 8: "여름", 9: "여름", 10: "가을", 11: "가을"}


def _minutes(hhmm: str) -> int:
    hour, minute = hhmm.split(":")
    return int(hour) * 60 + int(minute)


def time_label(now: datetime, sunrise: int, sunset: int) -> str:
    m = now.hour * 60 + now.minute
    if m < sunrise - 60 or m >= sunset + 40:
        return "밤"
    if m < sunrise + 90:
        return "아침"
    if m >= sunset - 150:
        return "해 질 녘"
    return "낮" if m < 15 * 60 else "오후"


def choose_theme(now: datetime, weather: dict | None, sun: dict | None) -> str:
    """주제 이름 하나 (THEMES 의 열쇠). 순수 함수라 시각 · 날씨를 넣어 바로 시험합니다."""
    sunrise, sunset = (_minutes(sun["sunrise"]), _minutes(sun["sunset"])) if sun else APPROX_SUN[now.month]
    if weather and (weather["rain"] or weather["wind"] >= WINDY_MS):
        return "shelter"
    label = time_label(now, sunrise, sunset)
    if label == "밤":
        return "night"
    if label == "아침":
        return "sunrise"
    if label == "해 질 녘":
        return "sunset"
    season = SEASONS[now.month]
    if season == "여름":
        # 여름이어도 쌀쌀한 날(23℃ 아래)은 물놀이 대신 산책
        return "swim" if weather is None or weather["temp"] >= 23 else "walk"
    return {"봄": "boat", "가을": "walk", "겨울": "scenic"}[season]


def pick_places(places: list[dict], tags: list[str], day: date, count: int = PICK_COUNT) -> list[dict]:
    """주제의 태그마다 맞는 곳을 모아(한 곳은 앞쪽 태그 한 묶음에만), 묶음마다 날짜로 시작점을 돌린 뒤
    태그를 번갈아 한 곳씩 count 곳. → 카페만 6곳처럼 한 가지로 몰리지 않고, 날마다 다른 곳이 먼저 나옴."""
    groups, used = [], set()
    for tag in tags:
        group = sorted((p for p in places if tag in p["tags"] and p["id"] not in used), key=lambda p: p["id"])
        used |= {p["id"] for p in group}
        if group:
            start = day.toordinal() % len(group)
            groups.append(group[start:] + group[:start])
    picked = []
    while len(picked) < count and any(groups):
        for group in groups:
            if group and len(picked) < count:
                picked.append(group.pop(0))
    return picked


def wave_text(wave: dict) -> str:
    """{min 1.0, max 1.4} → "파도 1.0~1.4m" (같으면 하나만)"""
    lo, hi = f"{wave['min_m']:.1f}", f"{wave['max_m']:.1f}"
    return f"파도 {lo if lo == hi else f'{lo}~{hi}'}m"


def describe(weather: dict | None, label: str, season: str, wave: dict | None = None) -> str:
    """"지금 제주 · 겨울 낮 · 흐림 12℃ · 바람 6m/s · 파도 1.0~1.4m" 같은 한 줄"""
    parts = [f"{season} {label}"]
    if weather:
        parts.append(f"{weather['summary']} {weather['temp']}℃")
        parts.append(f"바람 {weather['wind']:g}m/s")
    if wave:
        parts.append(wave_text(wave))
    return "지금 제주 · " + " · ".join(parts)


def today_pick(repo, now: datetime, weather: dict | None, sun: dict | None, sea: dict | None = None) -> dict:
    key = choose_theme(now, weather, sun)
    theme = THEMES[key]
    sunrise, sunset = (_minutes(sun["sunrise"]), _minutes(sun["sunset"])) if sun else APPROX_SUN[now.month]
    label = time_label(now, sunrise, sunset)
    season = SEASONS[now.month]
    places = pick_places(repo.list_coast(), theme["tags"], now.date())
    sources = ["바당올레 장소 데이터"]
    if weather:
        sources.append(f"날씨: {weather['source']}")
    if sun:
        sources.append("일출·일몰: 한국천문연구원")
    wave = sea_state.island_wave(sea) if sea else None
    if sea:
        sources.append(f"파도: {sea['source'].split(' · ')[0]}")
    return {
        "date": now.date().isoformat(),
        "season": season,
        "time_label": label,
        "situation": describe(weather, label, season, wave),
        "weather": weather,
        "wave": wave,
        "theme": {"key": key, "title": theme["title"], "reason": theme["reason"], "tag": theme["tag"]},
        "places": places,
        "sources": sources,
    }


def today_now(repo, now: datetime | None = None) -> dict:
    """주소가 부르는 함수: 지금 시각 · 날씨 · 일출·일몰 · 파도를 모아 추천. 바깥 서비스가 실패하면 그 값 없이."""
    now = now or datetime.now(sun_times.KST)
    try:
        weather = weather_service.current_weather()
    except weather_service.WeatherUnavailable:
        weather = None
    try:
        sun = sun_times.sun_times(now.date())
    except sun_times.SunUnavailable:
        sun = None
    try:
        sea = sea_state.sea_state()
    except sea_state.SeaUnavailable:
        sea = None
    return today_pick(repo, now, weather, sun, sea)
