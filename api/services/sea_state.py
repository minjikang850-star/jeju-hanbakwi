"""지금 제주 바다 상태 (파도 · 수온 · 물때). Open-Meteo Marine 을 서버에서 묻습니다.

- 키가 필요 없는 공개 서비스입니다. 화면은 이 서비스를 직접 부르지 않고 서버 주소(GET /coast/sea)만 부릅니다.
- 권역 4곳의 바닷가 한 점씩을 한 번에 묻습니다. (바다 상태는 섬 북쪽 · 남쪽이 크게 다를 수 있어서)
- 30분 동안은 기억해 두었다가 다시 묻지 않습니다. 실패는 기억하지 않습니다.
- 물때는 공식 조석표가 아니라 시간별 해수면 높이에서 찾은 추정값입니다. 그래서 공식 링크를 함께 줍니다.
"""

import time

import httpx

MARINE_URL = "https://marine-api.open-meteo.com/v1/marine"
SOURCE = "Open-Meteo Marine"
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


def parse_sea(points: list[dict]) -> dict:
    """네 점 응답 → GET /coast/sea 응답. 받지 못한 권역은 빼고, 한 곳도 없으면 SeaUnavailable."""
    areas, updated = [], None
    for area, data in zip(AREA_POINTS, points):
        try:
            areas.append(parse_area(area, data))
            updated = updated or data["current"]["time"]
        except (KeyError, TypeError, ValueError):
            continue  # 이 권역만 빼고 나머지는 보여 줍니다
    if not areas:
        raise SeaUnavailable("바다 정보 응답 모양이 다릅니다.")
    return {"areas": areas, "updated": updated, "source": SOURCE, "source_url": SOURCE_URL, "tide_url": TIDE_URL}


_cache: dict = {"at": 0.0, "value": None}


def sea_state(now: float | None = None) -> dict:
    """지금 바다 상태. 30분 안에 다시 부르면 기억한 값."""
    now = time.time() if now is None else now
    if _cache["value"] is not None and now - _cache["at"] < CACHE_SECONDS:
        return _cache["value"]
    value = parse_sea(fetch_marine())
    _cache.update(at=now, value=value)
    return value


def clear_cache() -> None:
    _cache.update(at=0.0, value=None)
