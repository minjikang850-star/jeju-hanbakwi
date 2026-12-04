"""장소 한 곳의 여행 정보 (docs/api.md 의 GET /coast/{id}/info).

공식 값은 한국관광공사 관광정보(TourAPI, 공공데이터포털)입니다.
- 국문 관광정보: detailCommon2(기준일) · detailIntro2(운영시간·쉬는 날·주차·반려동물·유모차 …)
- 무장애 여행정보: detailWithTour2(휠체어·장애인 화장실·장애인 주차·수유실 …)

- 키는 공공데이터포털 계정 키(KASI_API_KEY 와 같은 키)라 api/.env 에만 둡니다.
- 공식 글은 태그만 지우고 그대로 씁니다. 없는 항목은 None — 지어내지 않습니다.
- 같은 장소는 기억해 두었다가 다시 묻지 않습니다. (개발 계정은 하루 호출 수에 한도가 있음)
"""

import re
from functools import lru_cache

import httpx

from config import settings

BASE = "https://apis.data.go.kr/B551011"
SOURCE = "한국관광공사 관광정보(TourAPI)"

# 우리 장소 번호 → (TourAPI contentid, contenttypeid, same|near)
#   same: 같은 장소라 공식 상세 정보를 씀
#   near: 가게가 모인 거리라 주소만 가까운 공식 장소에서 가져왔고, 운영시간·주차 등은 가게마다 다름
# 이 표에 없는 곳(예: 애월항)은 공식 관광정보에 등록되지 않은 곳입니다. 2026-12-02 에 이름·거리로 맞춤.
TOUR_PLACES: dict[int, tuple[str, str, str]] = {
    1: ("126451", "12", "same"),  # 함덕해수욕장 → 함덕해수욕장 (함덕 서우봉 해변)
    2: ("127490", "12", "same"),  # 협재해수욕장 → 협재해수욕장
    3: ("129400", "12", "same"),  # 김녕해수욕장 → 김녕해수욕장
    4: ("126449", "12", "same"),  # 중문색달해수욕장 → 중문색달해수욕장
    5: ("126448", "12", "same"),  # 이호테우해수욕장 → 이호테우해변
    6: ("128794", "12", "same"),  # 표선해수욕장 → 표선해수욕장
    7: ("126435", "12", "same"),  # 성산일출봉 → 성산일출봉 [유네스코 세계자연유산]
    8: ("127813", "12", "same"),  # 섭지코지 → 섭지코지
    9: ("228854", "12", "same"),  # 용머리해안 → 용머리해안
    10: ("127053", "12", "same"),  # 대포동 주상절리대 → 대포주상절리
    11: ("126470", "12", "same"),  # 외돌개 → 외돌개(제주)
    12: ("2930935", "12", "same"),  # 한담해안산책로 → 한담해안산책로
    13: ("126672", "12", "same"),  # 송악산 둘레길 → 송악산
    14: ("129617", "12", "same"),  # 쇠소깍 → 쇠소깍
    15: ("228853", "12", "same"),  # 용두암 → 용두암
    16: ("2794659", "12", "same"),  # 도두항 → 도두항
    17: ("2792599", "12", "same"),  # 한림항 → 한림항
    18: ("2781327", "12", "same"),  # 모슬포항 → 운진항
    19: ("879234", "12", "same"),  # 서귀포항 · 새연교 → 새연교
    20: ("2738728", "12", "same"),  # 법환포구 → 법환포구
    21: ("2800664", "12", "same"),  # 성산항 → 제주 성산항
    22: ("2742256", "12", "same"),  # 오조포구 → 오조포구
    23: ("1013246", "38", "same"),  # 동문재래시장 → 동문재래시장
    24: ("2765319", "38", "near"),  # 서부두 횟집 거리 → 서부두수산시장
    25: ("2794659", "12", "near"),  # 도두항 앞 식당가 → 도두항
    26: ("126451", "12", "near"),  # 함덕 해변 앞 카페·식당 → 함덕해수욕장 (함덕 서우봉 해변)
    27: ("2800664", "12", "near"),  # 성산항 앞 식당가 → 제주 성산항
    28: ("2930935", "12", "near"),  # 한담 카페 거리 → 한담해안산책로
    29: ("2792599", "12", "near"),  # 한림항 앞 식당가 → 한림항
    30: ("2781327", "12", "near"),  # 모슬포항 식당가 → 운진항
    31: ("1013258", "38", "same"),  # 서귀포매일올레시장 → 서귀포매일올레시장
    32: ("127492", "12", "near"),  # 중문관광단지 식당가 → 중문관광단지
    33: ("127870", "12", "same"),  # 곽지해수욕장 → 곽지해수욕장
    34: ("591866", "12", "same"),  # 금능해수욕장 → 금능해수욕장
    35: ("1918639", "12", "same"),  # 월정리해수욕장 → 월정리해변(월정리해수욕장)
    36: ("1621077", "12", "same"),  # 세화해수욕장 → 세화해수욕장
    37: ("129401", "12", "same"),  # 삼양해수욕장 → 삼양해수욕장
    38: ("126443", "12", "same"),  # 화순금모래해수욕장 → 화순금모래해수욕장
    39: ("2715650", "12", "same"),  # 사계해안 → 사계해변
    40: ("2564158", "12", "same"),  # 광치기해변 → 광치기해변
    41: ("126434", "12", "same"),  # 수월봉 → 수월봉
    42: ("2792595", "12", "same"),  # 자구내포구 → 자구내포구
    43: ("2781326", "12", "same"),  # 김녕항 → 김녕항
    45: ("2930935", "12", "near"),  # 애월 해안도로 카페 거리 → 한담해안산책로
    46: ("1918639", "12", "near"),  # 월정리 카페 거리 → 월정리해변(월정리해수욕장)
    47: ("1621077", "12", "near"),  # 세화 해녀 식당가 → 세화해수욕장
    # 48~73: 트윈쉽스 참고자료의 해안 장소 (2026-12-04 이름·주소로 맞춤). 51 월정리 투명카약은 해변 정보와 달라 넣지 않음
    48: ("127363", "12", "same"),  # 우도 잠수함
    49: ("128154", "12", "same"),  # 성산포 유람선
    50: ("1064572", "28", "same"),  # 김녕 요트투어
    52: ("130857", "14", "same"),  # 제주해녀박물관
    53: ("2023328", "12", "same"),  # 하도어촌체험휴양마을
    55: ("126445", "12", "same"),  # 토끼섬 문주란 자생지
    56: ("660972", "12", "same"),  # 하도리 철새도래지
    57: ("2602741", "12", "same"),  # 종달리 해안도로
    58: ("2785869", "12", "same"),  # 판포포구 스노클링
    59: ("2663250", "12", "same"),  # 신창풍차해안도로
    60: ("2791501", "12", "same"),  # 애월해안도로
    62: ("128793", "12", "same"),  # 형제섬
    64: ("2740056", "12", "same"),  # 산방산 유람선 (화순항)
    65: ("2738715", "12", "same"),  # 남방큰돌고래 · 신도리 앞바다
    66: ("126665", "12", "same"),  # 서귀포 잠수함 (문섬)
    67: ("128838", "12", "same"),  # 서귀포 유람선
    70: ("127048", "12", "same"),  # 문섬 연산호 군락
    71: ("2738742", "12", "same"),  # 보목포구
    72: ("2740129", "12", "same"),  # 위미항
    73: ("2791511", "12", "same"),  # 추자도 여객선 (제주항)
}


class InfoUnavailable(Exception):
    """키가 없거나 TourAPI 가 답하지 않음 → 503"""


def fetch_tour(service: str, operation: str, params: dict) -> dict:
    """TourAPI 한 번 묻고 item 하나(dict)를 돌려줍니다. 없으면 {}. 테스트에서는 이 함수만 가짜로 바꿉니다."""
    key = settings.kasi_api_key
    if not key:
        raise InfoUnavailable("api/.env 에 공공데이터포털 키(KASI_API_KEY)가 없습니다.")
    query = {"serviceKey": key, "MobileOS": "ETC", "MobileApp": "jejuhanbakwi", "_type": "json", **params}
    try:
        response = httpx.get(f"{BASE}/{service}/{operation}", params=query, timeout=10)
        response.raise_for_status()
        body = response.json()["response"]
    except (httpx.HTTPError, ValueError, KeyError) as error:
        raise InfoUnavailable(f"TourAPI 에 묻지 못했습니다: {type(error).__name__}") from error
    if body.get("header", {}).get("resultCode") != "0000":
        raise InfoUnavailable(f"TourAPI 오류: {body.get('header', {}).get('resultMsg')}")
    items = body.get("body", {}).get("items")
    item = items.get("item") if isinstance(items, dict) else None
    return item[0] if item else {}


def clean(text: str | None) -> str | None:
    """공식 글의 HTML 태그를 지우고 공백을 정리합니다. 빈 글이면 None."""
    if not text:
        return None
    text = re.sub(r"<br\s*/?>", " · ", text, flags=re.IGNORECASE)
    text = re.sub(r"<[^>]+>", "", text)
    text = text.replace("_무장애 편의시설", "")  # 무장애 자료에 붙어 오는 분류 꼬리표
    text = re.sub(r"\s+", " ", text).strip(" ·")
    return text or None


def first(item: dict, *keys: str) -> str | None:
    """종류(관광지·쇼핑·음식점 …)마다 칸 이름이 달라서, 있는 칸 중 처음 것을 씁니다."""
    for key in keys:
        value = clean(item.get(key))
        if value:
            return value
    return None


def join(*parts: str | None) -> str | None:
    values = [p for p in parts if p]
    return " · ".join(values) if values else None


def to_fields(intro: dict, access: dict) -> dict:
    """국문 소개(intro) + 무장애(access) → 화면에 보일 칸."""
    disabled_parking = clean(access.get("parking"))
    return {
        "contact": first(intro, "infocenter", "infocentershopping", "infocenterfood", "infocenterculture", "infocenterleports"),
        "hours": first(intro, "usetime", "opentime", "opentimefood", "usetimeculture", "usetimeleports"),
        "closed": first(intro, "restdate", "restdateshopping", "restdatefood", "restdateculture", "restdateleports"),
        "fee": first(intro, "usefee", "usefeeleports"),
        "parking": join(
            first(intro, "parking", "parkingshopping", "parkingfood", "parkingculture", "parkingleports"),
            f"장애인 주차: {disabled_parking}" if disabled_parking else None,
        ),
        "restroom": join(first(intro, "restroom"), first(access, "restroom")),
        "pet": first(intro, "chkpet", "chkpetshopping", "chkpetculture", "chkpetleports"),
        "stroller": join(
            first(intro, "chkbabycarriage", "chkbabycarriageshopping", "chkbabycarriageculture", "chkbabycarriageleports"),
            first(access, "stroller"),
        ),
        "wheelchair": first(access, "wheelchair"),
        "access": join(first(access, "route"), first(access, "exit"), first(access, "elevator")),
        "transit": first(access, "publictransport"),
        "family": join(first(access, "lactationroom"), first(access, "babysparechair"), first(access, "infantsfamilyetc")),
    }


EMPTY_FIELDS = {k: None for k in to_fields({}, {})}


@lru_cache(maxsize=128)
def official_info(content_id: str, content_type: str) -> dict:
    common = fetch_tour("KorService2", "detailCommon2", {"contentId": content_id})
    intro = fetch_tour("KorService2", "detailIntro2", {"contentId": content_id, "contentTypeId": content_type})
    access = fetch_tour("KorWithService2", "detailWithTour2", {"contentId": content_id})
    modified = common.get("modifiedtime", "")
    return {
        "official_title": clean(common.get("title")),
        "fields": to_fields(intro, access),
        "updated": f"{modified[:4]}-{modified[4:6]}-{modified[6:8]}" if len(modified) >= 8 else None,
    }


def place_info(place_id: int) -> dict:
    """응답 모양(TravelInfo). 장소가 DB 에 있는지는 주소(router)가 먼저 확인합니다."""
    entry = TOUR_PLACES.get(place_id)
    base = {"place_id": place_id, "source": SOURCE, "updated": None, "official_title": None, "fields": dict(EMPTY_FIELDS)}
    if entry is None:
        return {**base, "status": "none"}
    content_id, content_type, relation = entry
    if relation == "near":
        return {**base, "status": "shops"}
    return {**base, "status": "official", **official_info(content_id, content_type)}
