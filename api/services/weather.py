"""제주 지금 날씨 (오늘의 바당 추천에서 씀). Open-Meteo 의 현재 날씨를 서버에서 묻습니다.

- 키가 필요 없는 공개 서비스입니다. 화면은 이 서비스를 직접 부르지 않고 서버 주소만 부릅니다.
- 10분 동안은 기억해 두었다가 다시 묻지 않습니다. (방문할 때마다 바깥 서비스를 부르지 않게)
- 못 받으면 WeatherUnavailable → 추천은 날씨 없이 계절 · 시각만으로 합니다.
"""

import time

import httpx

OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"
SOURCE = "Open-Meteo"
SOURCE_URL = "https://open-meteo.com/"
# 제주시 바닷가 (제주국제공항 근처). 섬 전체 날씨를 한 점으로 어림합니다.
JEJU = {"latitude": 33.51, "longitude": 126.52}
CACHE_SECONDS = 600

# WMO 날씨 코드 → 한국어 (https://open-meteo.com/en/docs 의 WMO Weather interpretation codes)
WEATHER_TEXT = {
    0: "맑음", 1: "대체로 맑음", 2: "구름 조금", 3: "흐림", 45: "안개", 48: "안개",
    51: "이슬비", 53: "이슬비", 55: "이슬비", 56: "어는 이슬비", 57: "어는 이슬비",
    61: "약한 비", 63: "비", 65: "강한 비", 66: "어는 비", 67: "어는 비",
    71: "약한 눈", 73: "눈", 75: "강한 눈", 77: "싸락눈",
    80: "소나기", 81: "소나기", 82: "강한 소나기", 85: "눈 소나기", 86: "눈 소나기",
    95: "뇌우", 96: "뇌우", 99: "뇌우",
}
WET_CODES = {51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99}


class WeatherUnavailable(Exception):
    """날씨 서비스가 답하지 않음 → 추천은 날씨 없이"""


def fetch_open_meteo() -> dict:
    """한 번 묻고 JSON 을 돌려줍니다. 테스트에서는 이 함수만 가짜로 바꿉니다."""
    params = {
        **JEJU,
        "current": "temperature_2m,weather_code,wind_speed_10m,precipitation",
        "wind_speed_unit": "ms",
        "timezone": "Asia/Seoul",
    }
    try:
        response = httpx.get(OPEN_METEO_URL, params=params, timeout=5)
        response.raise_for_status()
        return response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise WeatherUnavailable(f"날씨 서비스에 묻지 못했습니다: {error}") from error


def parse_weather(data: dict) -> dict:
    """Open-Meteo 응답 → {summary, temp, wind, rain, wet}. 모양이 다르면 WeatherUnavailable."""
    try:
        now = data["current"]
        code = int(now["weather_code"])
        temp = round(float(now["temperature_2m"]))
        wind = round(float(now["wind_speed_10m"]), 1)
        rain = float(now.get("precipitation") or 0)
    except (KeyError, TypeError, ValueError) as error:
        raise WeatherUnavailable("날씨 응답 모양이 다릅니다.") from error
    return {
        "summary": WEATHER_TEXT.get(code, "날씨 정보"),
        "temp": temp,                         # ℃ (반올림)
        "wind": wind,                         # m/s
        "rain": rain > 0 or code in WET_CODES,  # 비 · 눈이 오는 중인가
        "source": SOURCE,
        "source_url": SOURCE_URL,
    }


_cache: dict = {"at": 0.0, "value": None}


def current_weather(now: float | None = None) -> dict:
    """지금 제주 날씨. 10분 안에 다시 부르면 기억한 값. 실패는 기억하지 않습니다."""
    now = time.time() if now is None else now
    if _cache["value"] is not None and now - _cache["at"] < CACHE_SECONDS:
        return _cache["value"]
    value = parse_weather(fetch_open_meteo())
    _cache.update(at=now, value=value)
    return value


def clear_cache() -> None:
    _cache.update(at=0.0, value=None)
