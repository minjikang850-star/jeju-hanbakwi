"""지금 제주 바다 상태 (파도 · 수온 · 물때). 기상청 해수욕장 관측값과 Open-Meteo Marine 예측을 서버에서 묻습니다.

- 파도 · 수온은 기상청 관측값(공식)을 먼저 쓰고, 못 받은 권역만 Open-Meteo 예측값을 씁니다.
- 물때는 기상청 값이 해수욕장 개장 기간에만 있어서, Open-Meteo 의 시간별 해수면 높이로 찾습니다.
- 화면은 이 서비스들을 직접 부르지 않고 서버 주소(GET /coast/sea)만 부릅니다.
- 권역 4곳을 따로 묻습니다. (바다 상태는 섬 북쪽 · 남쪽이 크게 다를 수 있어서)
- 30분 동안은 기억해 두었다가 다시 묻지 않습니다. 실패는 기억하지 않습니다.
- 물때는 공식 조석표가 아니라 시간별 해수면 높이에서 찾은 추정값입니다. 그래서 공식 링크를 함께 줍니다.
"""

import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

import httpx

from config import settings

MARINE_URL = "https://marine-api.open-meteo.com/v1/marine"
SOURCE = "Open-Meteo Marine"
KMA_SOURCE = "기상청 해수욕장 관측"
KMA_URL = "https://apis.data.go.kr/1360000/BeachInfoservice"
KST = timezone(timedelta(hours=9))
SOURCE_URL = "https://open-meteo.com/en/docs/marine-weather-api"
TIDE_URL = "https://www.khoa.go.kr/swtc/main.do"  # 국립해양조사원 바다누리 (공식 물때)
CACHE_SECONDS = 1800

# 권역마다 바닷가 한 점 (constants.COAST_AREAS 와 같은 이름)
AREA_POINTS = {
    "제주시": (33.54, 126.67),   # 함덕 앞바다
    "동부": (33.46, 126.94),     # 성산 앞바다
    "서귀포시": (33.23, 126.56),  # 서귀포항 앞바다
    "서부": (33.40, 126.24),     # 협재 앞바다
}


# 권역마다 기상청 해수욕장 번호 2곳. 번호는 기상청 목록에서 물때 기준 관측소가 제주 · 성산포 · 서귀포 · 모슬포인 곳
# (2026-12-07 에 번호마다 물어 확인). 두 곳 중 높은 파도를 써서 조심하는 쪽으로 보여 줍니다.
AREA_BEACHES = {"제주시": (17, 18), "동부": (24, 342), "서귀포시": (9, 347), "서부": (4, 346)}


class SeaUnavailable(Exception):
    """바다 정보 서비스가 답하지 않음 → 화면은 바다 정보 칸을 숨김"""


def fetch_marine() -> list[dict]:
    """네 점을 한 번에 묻고 점마다 JSON 을 돌려줍니다. 테스트에서는 이 함수만 가짜로 바꿉니다."""
    points = list(AREA_POINTS.values())
    params = {
        "latitude": ",".join(str(p[0]) for p in points),
        "longitude": ",".join(str(p[1]) for p in points),
        "current": "wave_height,wave_period,sea_surface_temperature,sea_level_height_msl",
        "hourly": "sea_level_height_msl",
        "timezone": "Asia/Seoul",
        "forecast_days": 2,       # 밤에 물어도 다음 만조 · 간조가 보이게
        "cell_selection": "sea",  # 육지 칸이 아니라 가장 가까운 바다 칸 값
    }
    try:
        response = httpx.get(MARINE_URL, params=params, timeout=5)
        response.raise_for_status()
        data = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise SeaUnavailable(f"바다 정보 서비스에 묻지 못했습니다: {error}") from error
    return data if isinstance(data, list) else [data]  # 한 점만 물으면 목록이 아니라 하나로 옴


def fetch_kma(operation: str, beach_num: int) -> dict:
    """기상청 해수욕장 서비스에 한 번 묻고 item 하나를 돌려줍니다. 테스트에서는 이 함수만 가짜로 바꿉니다."""
    key = settings.kasi_api_key
    if not key:
        raise SeaUnavailable("공공데이터포털 키가 없습니다.")
    params = {"serviceKey": key, "dataType": "JSON", "numOfRows": "1", "pageNo": "1",
              "beach_num": str(beach_num), "searchTime": datetime.now(KST).strftime("%Y%m%d%H%M")}
    try:
        response = httpx.get(f"{KMA_URL}/{operation}", params=params, timeout=5)
        response.raise_for_status()
        return response.json()["response"]["body"]["items"]["item"][0]
    except (httpx.HTTPError, ValueError, KeyError, IndexError, TypeError) as error:
        raise SeaUnavailable(f"기상청 해수욕장 서비스에 묻지 못했습니다: {type(error).__name__}") from error


def _kma_one(job: tuple[str, int, str]) -> float | None:
    operation, beach, field = job
    try:
        return float(fetch_kma(operation, beach)[field])
    except (SeaUnavailable, KeyError, TypeError, ValueError):
        return None


def fetch_kma_areas() -> dict:
    """권역마다 {wave, temp, tm}. 못 받은 권역은 빠집니다. 바깥 실패로 멈추지 않습니다. (8곳 × 2가지를 한꺼번에)"""
    jobs = [(op, b, f) for beaches in AREA_BEACHES.values() for b in beaches
            for op, f in (("getWhBuoyBeach", "wh"), ("getTwBuoyBeach", "tw"))]
    with ThreadPoolExecutor(max_workers=8) as pool:
        values = dict(zip(jobs, pool.map(_kma_one, jobs)))
    out = {}
    for area, beaches in AREA_BEACHES.items():
        waves = [v for b in beaches if (v := values[("getWhBuoyBeach", b, "wh")]) is not None]
        temps = [v for b in beaches if (v := values[("getTwBuoyBeach", b, "tw")]) is not None]
        if waves and temps:
            out[area] = {"wave": max(waves), "temp": sum(temps) / len(temps)}
    return out


def wave_level(height: float) -> str:
    if height < 0.5:
        return "calm"
    if height < 1.5:
        return "moderate"
    if height < 2.5:
        return "high"
    return "rough"


def water_feel(temp: float) -> str:
    if temp < 18:
        return "cold"
    if temp < 23:
        return "cool"
    return "warm"


def find_tide(times: list[str], levels: list, now: str) -> dict | None:
    """시간별 해수면 높이에서 지금 이후 첫 만조(봉우리) · 간조(골)와 오르는 중인지 찾습니다."""
    rows = [(t, float(v)) for t, v in zip(times, levels) if v is not None]
    after = [i for i, (t, _) in enumerate(rows) if t > now]
    if not rows or not after:
        return None
    nxt = after[0]
    current = next((v for t, v in rows if t == now), rows[nxt - 1][1] if nxt > 0 else rows[nxt][1])
    high = low = None
    for i in range(max(nxt, 1), len(rows) - 1):
        prev, here, ahead = rows[i - 1][1], rows[i][1], rows[i + 1][1]
        if high is None and here >= prev and here > ahead:
            high = rows[i][0][11:16]
        if low is None and here <= prev and here < ahead:
            low = rows[i][0][11:16]
    return {
        "now_m": round(current, 2),
        "trend": "rising" if rows[nxt][1] >= current else "falling",
        "next_high": high,
        "next_low": low,
    }


def parse_area(area: str, data: dict) -> dict:
    """한 점의 응답 → 권역 하나. 모양이 다르면 KeyError/TypeError/ValueError."""
    now = data["current"]
    wave = round(float(now["wave_height"]), 1)
    temp = round(float(now["sea_surface_temperature"]), 1)
    hourly = data.get("hourly") or {}
    return {
        "area": area,
        "wave_height_m": wave,
        "wave_period_s": round(float(now["wave_period"]), 1) if now.get("wave_period") is not None else None,
        "wave_level": wave_level(wave),
        "water_temp_c": temp,
        "water_feel": water_feel(temp),
        "tide": find_tide(hourly.get("time") or [], hourly.get("sea_level_height_msl") or [], now["time"]),
    }


def with_observed(area: str, base: dict | None, kma: dict) -> dict:
    """기상청 관측값(있으면)으로 파도 · 수온을 덮어씁니다. 예측값이 없으면 관측값만으로(물때 없음)."""
    wave, temp = round(kma["wave"], 1), round(kma["temp"], 1)
    return {
        **(base or {"area": area, "wave_period_s": None, "tide": None}),
        "wave_height_m": wave,
        "wave_level": wave_level(wave),
        "water_temp_c": temp,
        "water_feel": water_feel(temp),
        "observed": True,
    }


def parse_sea(points: list[dict], kma: dict | None = None, now: datetime | None = None) -> dict:
    """예측 응답(네 점) + 기상청 관측(권역별) → GET /coast/sea 응답. 둘 다 없는 권역은 빼고, 한 곳도 없으면 SeaUnavailable."""
    kma = kma or {}
    areas, updated, used = [], None, set()
    for i, area in enumerate(AREA_POINTS):
        base = None
        try:
            base = {**parse_area(area, points[i]), "observed": False}
            updated = updated or points[i]["current"]["time"]
        except (IndexError, KeyError, TypeError, ValueError):
            pass  # 예측을 못 받은 권역 — 관측값이 있으면 그것만으로
        if area in kma:
            areas.append(with_observed(area, base, kma[area]))
            used.add(KMA_SOURCE)
        elif base:
            areas.append(base)
        else:
            continue  # 이 권역만 빼고 나머지는 보여 줍니다
        if base:
            used.add(SOURCE)
    if not areas:
        raise SeaUnavailable("바다 정보 응답 모양이 다릅니다.")
    updated = updated or (now or datetime.now(KST)).strftime("%Y-%m-%dT%H:00")
    source = " · ".join(s for s in (KMA_SOURCE, SOURCE) if s in used)
    return {"areas": areas, "updated": updated, "source": source, "source_url": SOURCE_URL, "tide_url": TIDE_URL}


_cache: dict = {"at": 0.0, "value": None}


def sea_state(now: float | None = None) -> dict:
    """지금 바다 상태. 30분 안에 다시 부르면 기억한 값."""
    now = time.time() if now is None else now
    if _cache["value"] is not None and now - _cache["at"] < CACHE_SECONDS:
        return _cache["value"]
    try:
        points = fetch_marine()
    except SeaUnavailable:
        points = []  # 예측이 꺼져도 기상청 관측값으로 보여 줄 수 있음
    value = parse_sea(points, fetch_kma_areas())
    _cache.update(at=now, value=value)
    return value


def island_wave(state: dict) -> dict:
    """오늘의 바당 추천에 붙일 섬 둘레 파도: 가장 낮은 · 높은 값과 가장 높은 곳의 단계"""
    waves = [a["wave_height_m"] for a in state["areas"]]
    top = max(waves)
    return {"min_m": min(waves), "max_m": top, "level": wave_level(top)}


def clear_cache() -> None:
    _cache.update(at=0.0, value=None)
