"""제주의 일출·일몰 시각 (docs/api.md 의 GET /coast/sun).

공식 값은 한국천문연구원(KASI)이 계산해 공공데이터포털로 내놓는 "출몰시각 정보" 입니다.
지역별 조회(getAreaRiseSetInfo)에 지역 "제주" 를 넣어 묻습니다.

- 인증키(KASI_API_KEY)는 비밀 값이라 api/.env 에만 둡니다. 없으면 SunUnavailable → 503.
- 같은 날짜는 기억해 두었다가 다시 묻지 않습니다. (하루 값은 바뀌지 않음)
"""

import xml.etree.ElementTree as ET
from datetime import date, datetime, timedelta, timezone
from functools import lru_cache

import httpx

from config import settings

KASI_URL = "https://apis.data.go.kr/B090041/openapi/service/RiseSetInfoService/getAreaRiseSetInfo"
SOURCE_URL = "https://astro.kasi.re.kr/life/pageView/9"  # 한국천문연구원 일출일몰시각계산 (장소별 값 확인용)
LOCATION = "제주"
KST = timezone(timedelta(hours=9))


class SunUnavailable(Exception):
    """키가 없거나 공식 서비스가 답하지 않음 → 503 (화면은 공식 사이트 링크로 대신 안내)"""


def today_kst() -> date:
    """서버(Vercel)는 UTC 로 돌아서, 한국 날짜는 따로 구합니다. (오전 9시 전 날짜가 하루 밀리는 실수 방지)"""
    return datetime.now(KST).date()


def fetch_kasi(day: date) -> str:
    """공공데이터포털에 한 번 묻고 XML 글자를 돌려줍니다. 테스트에서는 이 함수만 가짜로 바꿉니다."""
    if not settings.kasi_api_key:
        raise SunUnavailable("api/.env 에 KASI_API_KEY 가 없습니다.")
    params = {"serviceKey": settings.kasi_api_key, "locdate": day.strftime("%Y%m%d"), "location": LOCATION}
    try:
        response = httpx.get(KASI_URL, params=params, timeout=8)
        response.raise_for_status()
        return response.text
    except httpx.HTTPError as error:
        raise SunUnavailable(f"출몰시각 서비스에 묻지 못했습니다: {error}") from error


def _hhmm(raw: str | None) -> str:
    """"0746" 또는 "0746  " → "07:46" """
    text = (raw or "").strip()
    if len(text) < 4 or not text[:4].isdigit():
        raise SunUnavailable(f"시각 모양이 이상합니다: {raw!r}")
    return f"{text[:2]}:{text[2:4]}"


def parse_kasi(xml_text: str) -> dict:
    """KASI 응답 XML → {sunrise, sunset}. 오류 응답(인증키 문제 등)이면 SunUnavailable."""
    try:
        root = ET.fromstring(xml_text)
    except ET.ParseError as error:
        raise SunUnavailable("응답이 XML 이 아닙니다.") from error
    code = root.findtext(".//resultCode")
    item = root.find(".//item")
    if code != "00" or item is None:
        # 인증키 오류는 <OpenAPI_ServiceResponse> 안의 returnAuthMsg 로 옵니다. (키 값은 들어 있지 않음)
        reason = root.findtext(".//returnAuthMsg") or root.findtext(".//resultMsg") or "값 없음"
        raise SunUnavailable(f"출몰시각 서비스 오류: {reason}")
    return {"sunrise": _hhmm(item.findtext("sunrise")), "sunset": _hhmm(item.findtext("sunset"))}


@lru_cache(maxsize=64)
def sun_times(day: date) -> dict:
    """한 날짜의 제주 일출·일몰 (응답 모양 그대로). 실패는 기억하지 않습니다."""
    times = parse_kasi(fetch_kasi(day))
    return {
        "date": day.isoformat(),
        "location": LOCATION,
        **times,
        "source": "한국천문연구원",
        "source_url": SOURCE_URL,
    }
