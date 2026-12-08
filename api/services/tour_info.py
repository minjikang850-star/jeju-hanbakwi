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
from services.food_hours import FOOD_HOURS, FOOD_HOURS_SOURCE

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
    # 74~89 맛집: TourAPI 음식점(39)에 같은 가게가 있는 곳만 (2026-12-04 이름·주소로 맞춤)
    74: ("1828395", "39", "same"),  # 순옥이네명가
    75: ("2854211", "39", "same"),  # 인그리드
    76: ("2808937", "39", "same"),  # 오드랑베이커리
    77: ("1847757", "39", "same"),  # 해녀촌
    78: ("2678751", "39", "same"),  # 명진전복
    79: ("2877937", "39", "same"),  # 연미정
    80: ("2859164", "39", "same"),  # 그리운바다 성산포
    81: ("2854364", "39", "same"),  # 하하호호 (우도)
    82: ("2781375", "39", "same"),  # 공천포식당
    83: ("2763767", "39", "same"),  # 바다를본돼지 (판포)
    84: ("2858680", "39", "same"),  # 카페콜라
    88: ("2833244", "39", "same"),  # 솔동산고기국수
    # 90~149 맛집: 음식 종류별로 더한 곳 (TourAPI 음식점에서 고름. 113~115 해장국 3곳은 TourAPI 에 없음)
    90: ("2792536", "39", "same"),  # 안녕협재씨
    91: ("2854403", "39", "same"),  # 함덕회춘
    92: ("2780263", "39", "same"),  # 꽃밥 (애월)
    93: ("2836808", "39", "same"),  # 지은이네밥상
    94: ("2861952", "39", "same"),  # 제주에가면
    95: ("2862097", "39", "same"),  # 담백 (월정리)
    96: ("4002695", "39", "same"),  # 대들보 (법환)
    97: ("2831590", "39", "same"),  # 고집돌우럭 (중문)
    98: ("2805243", "39", "same"),  # 몰래물밥상
    99: ("1984286", "39", "same"),  # 용두암해촌
    100: ("2847894", "39", "same"),  # 부촌 (성산)
    101: ("2853435", "39", "same"),  # 갈치공장
    102: ("2906322", "39", "same"),  # 항아리조림
    103: ("2783376", "39", "same"),  # 순천미향 (사계)
    104: ("2753037", "39", "same"),  # 제주갈치 대기정
    105: ("2854417", "39", "same"),  # 훈남횟집 (함덕)
    106: ("2870619", "39", "same"),  # 바당한그릇
    107: ("2941421", "39", "same"),  # 수눌음 (모슬포)
    108: ("133990", "39", "same"),  # 큰갯물횟집
    109: ("2847737", "39", "same"),  # 제주선채향
    110: ("2791425", "39", "same"),  # 중문수두리보말칼국수
    111: ("2864216", "39", "same"),  # 애월리순메밀막국수
    112: ("2851126", "39", "same"),  # 산지해장국 (제주항)
    116: ("4002730", "39", "same"),  # 바다풍경 정육식당
    117: ("2851717", "39", "same"),  # 애월그때그집
    118: ("2899428", "39", "same"),  # 흑본오겹 (함덕)
    119: ("3059362", "39", "same"),  # 혼저 (협재)
    120: ("2906174", "39", "same"),  # 금돈가 (애월)
    121: ("2819792", "39", "same"),  # 그시절그짬뽕
    122: ("2781325", "39", "same"),  # 홍성방 (모슬포)
    123: ("2839794", "39", "same"),  # 임성반점
    124: ("2860639", "39", "same"),  # 송림반점
    125: ("2853644", "39", "same"),  # 잇칸시타
    126: ("2847791", "39", "same"),  # 사계의시간
    127: ("2828666", "39", "same"),  # 우동가게 (표선)
    128: ("2852108", "39", "same"),  # 심바카레
    129: ("2792543", "39", "same"),  # 수우동 (협재)
    130: ("2899605", "39", "same"),  # 반디파스타 (함덕)
    131: ("2870608", "39", "same"),  # 로맨틱새우 (곽지)
    132: ("2876488", "39", "same"),  # 바타타식탁
    133: ("2843749", "39", "same"),  # 글라글라하와이
    134: ("2940076", "39", "same"),  # 카고크루즈
    135: ("2940065", "39", "same"),  # 칠분의오
    136: ("2899623", "39", "same"),  # 무거버거
    137: ("2726291", "39", "same"),  # 떡하니문어떡볶이
    138: ("2837033", "39", "same"),  # 협재해물라면오빠네
    139: ("2861515", "39", "same"),  # 하라케케
    140: ("2790670", "39", "same"),  # 사일리커피
    141: ("2852520", "39", "same"),  # 커피스케치
    142: ("2877645", "39", "same"),  # 서귀피안 베이커리
    143: ("2850913", "39", "same"),  # 가는곶 세화
    144: ("2861455", "39", "same"),  # 릴로 (하도)
    145: ("2864429", "39", "same"),  # 카페이면
    146: ("2851902", "39", "same"),  # 노을리
    147: ("3038449", "39", "same"),  # 더힐링타임
    148: ("2862068", "39", "same"),  # 비양놀
    149: ("2853302", "39", "same"),  # 마노커피하우스
}

# TourAPI 에 없는 맛집 7곳은 카카오맵 장소 정보에서 사람이 옮겨 적은 값(문의·주차 …)을 씁니다.
# 운영시간·쉬는 날은 맛집 76곳 모두 services/food_hours.py 한 곳에서 같은 모양으로 덮어씁니다.
# (가게가 바꾸면 달라질 수 있어 확인한 날을 출처에 함께 적습니다. 없는 칸은 None — 지어내지 않습니다)
KAKAO_SOURCE = "카카오맵 장소 정보 (2026-12-04 확인)"
KAKAO_PLACES: dict[int, dict] = {
    85: {"official_title": "미영이네 본점", "contact": "064-792-0077"},
    86: {"official_title": "해변횟집", "contact": "064-799-7710", "parking": "무료 주차", "pet": "반려동물 동반 가능"},
    87: {"official_title": "화순한가네식당", "contact": "070-4119-5912", "parking": "무료 주차"},
    89: {"official_title": "허그인 제주", "contact": "0503-7152-9117", "parking": "무료 주차"},
    113: {"official_title": "산지해장국 성산점", "contact": "064-782-4978",
          "parking": "매장 앞 5대, 근처 무료 공용 주차장"},
    114: {"official_title": "금능해장국", "contact": "064-743-7755",
          "parking": "가게 앞 주차 공간, 근처 마을 공용 주차장", "pet": "반려동물 동반 가능"},
    115: {"official_title": "맨도롱 해장국", "contact": "064-733-2402", "parking": "주차 불가, 근처 공영 주차장 이용"},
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


EMPTY_FIELDS = {**{k: None for k in to_fields({}, {})}, "shower": None}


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


# 샤워장: TourAPI 에 없는 항목이라, 비짓제주 공식 페이지(편의시설 · 상세설명)에 샤워장 · 샤워실이 적힌 해수욕장만 옮겨 적습니다.
# 적혀 있지 않은 곳은 넣지 않습니다. (없다는 뜻이 아니라 확인하지 못함)
SHOWERS = {
    3: "샤워장 · 탈의실 있음",            # 김녕 CONT_000000000500083 (상세설명)
    4: "샤워실 · 탈의실 있음",            # 중문색달 CONT_000000000500604 (편의시설)
    5: "탈의 및 샤워장 있음",             # 이호테우 CNTS_200000000007344 (편의시설)
    34: "샤워실 있음 (온수 샤워 가능)",   # 금능 CONT_000000000500079 (상세설명)
}
SHOWER_SOURCE = "샤워장: 비짓제주 (2026-12-07 확인)"


def place_info(place_id: int) -> dict:
    """응답 모양(TravelInfo). 장소가 DB 에 있는지는 주소(router)가 먼저 확인합니다."""
    info = _base_info(place_id)
    if place_id in FOOD_HOURS:
        # 맛집은 운영시간·쉬는 날을 한 모양으로 맞춘 표의 값을 씁니다 (TourAPI 글은 모양이 제각각)
        hours, closed = FOOD_HOURS[place_id]
        source = info["source"] if info["source"] == KAKAO_SOURCE else f"{info['source']} · {FOOD_HOURS_SOURCE}"
        info = {**info, "status": "official", "source": source, "fields": {**info["fields"], "hours": hours, "closed": closed}}
    if place_id in SHOWERS:
        info = {**info, "source": f"{info['source']} · {SHOWER_SOURCE}", "fields": {**info["fields"], "shower": SHOWERS[place_id]}}
    return info


def _base_info(place_id: int) -> dict:
    entry = TOUR_PLACES.get(place_id)
    base = {"place_id": place_id, "source": SOURCE, "updated": None, "official_title": None, "fields": dict(EMPTY_FIELDS)}
    if entry is None and place_id in KAKAO_PLACES:
        shop = dict(KAKAO_PLACES[place_id])
        title = shop.pop("official_title")
        return {**base, "status": "official", "source": KAKAO_SOURCE, "official_title": title, "fields": {**base["fields"], **shop}}
    if entry is None:
        return {**base, "status": "none"}
    content_id, content_type, relation = entry
    if relation == "near":
        return {**base, "status": "shops"}
    return {**base, "status": "official", **official_info(content_id, content_type)}
