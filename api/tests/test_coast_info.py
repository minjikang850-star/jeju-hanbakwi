"""GET /coast/{id}/info — 한국관광공사 여행 정보. 진짜 TourAPI 는 부르지 않고 fetch_tour 를 가짜로 바꿉니다."""

import pytest

from services import tour_info as tour

REAL_TABLE = dict(tour.TOUR_PLACES)  # 가짜로 바꾸기 전 진짜 표

# 가짜 FakeRepo 의 장소 번호(1~6)를 표에 넣어 시험합니다.
REAL_SHOWERS = dict(tour.SHOWERS)  # 표 자체 확인용 (다른 테스트는 비워 둠)

FAKE_TABLE = {3: ("126435", "12", "same"), 6: ("1013246", "38", "near")}

ANSWERS = {
    "detailCommon2": {"title": "성산일출봉 [유네스코 세계자연유산]", "modifiedtime": "20261124171000"},
    "detailIntro2": {
        "infocenter": "064-783-0959",
        "usetime": "[11월~2월]<br>06:00~18:00",
        "restdate": "매월 첫째 주 월요일",
        "parking": "가능",
        "chkpet": "",
    },
    "detailWithTour2": {
        "parking": "장애인 전용 주차구역 8대_무장애 편의시설",
        "restroom": "장애인 화장실 있음",
        "wheelchair": "대여가능(1대/관리사무소)",
        "route": "경사로 있음",
        "lactationroom": "수유실 있음",
    },
}


@pytest.fixture(autouse=True)
def fake_tour(monkeypatch):
    tour.official_info.cache_clear()
    calls = []
    monkeypatch.setattr(tour, "TOUR_PLACES", FAKE_TABLE)
    monkeypatch.setattr(tour, "SHOWERS", {})  # 샤워장 표는 따로 확인
    monkeypatch.setattr(tour, "fetch_tour", lambda service, op, params: calls.append(op) or ANSWERS[op])
    yield calls
    tour.official_info.cache_clear()


def test_official_info_fields(client):
    body = client.get("/coast/3/info").json()
    assert body["status"] == "official"
    assert body["official_title"] == "성산일출봉 [유네스코 세계자연유산]"
    assert body["updated"] == "2026-11-24"
    f = body["fields"]
    assert f["hours"] == "[11월~2월] · 06:00~18:00"  # <br> 은 " · " 로
    assert f["closed"] == "매월 첫째 주 월요일"
    assert f["parking"] == "가능 · 장애인 주차: 장애인 전용 주차구역 8대"
    assert f["restroom"] == "장애인 화장실 있음"
    assert f["wheelchair"] == "대여가능(1대/관리사무소)"
    assert f["access"] == "경사로 있음"
    assert f["family"] == "수유실 있음"
    # 공식 자료에 없는 칸은 지어내지 않고 None
    assert f["pet"] is None and f["fee"] is None and f["stroller"] is None
    assert body["source"] == "한국관광공사 관광정보(TourAPI)"


def test_shower_from_visitjeju_table(client, monkeypatch):
    # TourAPI 에 없는 샤워장은 비짓제주에서 확인한 표 값만, 출처를 덧붙여서
    monkeypatch.setattr(tour, "SHOWERS", {3: "샤워실 · 탈의실 있음"})
    body = client.get("/coast/3/info").json()
    assert body["fields"]["shower"] == "샤워실 · 탈의실 있음"
    assert body["source"] == "한국관광공사 관광정보(TourAPI) · 샤워장: 비짓제주 (2026-12-07 확인)"
    assert client.get("/coast/6/info").json()["fields"]["shower"] is None  # 표에 없는 곳은 지어내지 않음


def test_real_shower_table_is_well_formed():
    assert REAL_SHOWERS and all(isinstance(pid, int) and "샤워" in text for pid, text in REAL_SHOWERS.items())


def test_same_place_is_asked_once(client, fake_tour):
    client.get("/coast/3/info")
    client.get("/coast/3/info")
    assert fake_tour.count("detailIntro2") == 1


def test_shop_street_has_no_fields(client, fake_tour):
    body = client.get("/coast/6/info").json()
    assert body["status"] == "shops"
    assert all(v is None for v in body["fields"].values())
    assert fake_tour == []  # 가게 거리는 바깥에 묻지 않음


def test_not_in_table_is_none(client):
    assert client.get("/coast/1/info").json()["status"] == "none"


def test_unknown_place_is_404(client):
    assert client.get("/coast/999/info").status_code == 404


def test_tourapi_down_is_503(client, monkeypatch):
    def down(*args):
        raise tour.InfoUnavailable("시험용 고장")

    monkeypatch.setattr(tour, "fetch_tour", down)
    assert client.get("/coast/3/info").status_code == 503


def test_shopping_fields_use_their_own_names():
    f = tour.to_fields({"opentime": "08:00~21:00", "restdateshopping": "연중무휴", "parkingshopping": "가능", "restroom": "있음"}, {})
    assert (f["hours"], f["closed"], f["parking"], f["restroom"]) == ("08:00~21:00", "연중무휴", "가능", "있음")


def test_real_table_is_well_formed():
    """진짜 표: 장소 번호 1~149, contentid·종류는 숫자, 관계는 same/near"""
    assert len(REAL_TABLE) == 122
    for pid, (cid, ctype, rel) in REAL_TABLE.items():
        assert 1 <= pid <= 149 and cid.isdigit() and ctype.isdigit() and rel in ("same", "near")


def test_kakao_shop_info(client, monkeypatch, fake_tour):
    """TourAPI 에 없는 맛집은 카카오맵에서 옮겨 적은 값을, 출처를 바꿔 돌려줍니다."""
    monkeypatch.setattr(tour, "KAKAO_PLACES", {2: {"official_title": "어느 식당", "hours": "07:00~15:00", "closed": "수요일"}})
    body = client.get("/coast/2/info").json()
    assert body["status"] == "official" and body["official_title"] == "어느 식당"
    assert body["source"] == tour.KAKAO_SOURCE
    assert (body["fields"]["hours"], body["fields"]["closed"], body["fields"]["fee"]) == ("07:00~15:00", "수요일", None)
    assert fake_tour == []  # 바깥에 묻지 않음


def test_every_food_place_has_info():
    """맛집 76곳(74~149)은 모두 TourAPI 나 카카오맵 표 둘 중 한 곳에만 있습니다."""
    kakao = tour.KAKAO_PLACES
    assert not set(kakao) & set(REAL_TABLE)
    food = set(range(74, 150))
    assert food - set(REAL_TABLE) - set(kakao) == set()
    for shop in kakao.values():
        assert set(shop) <= {"official_title", *tour.EMPTY_FIELDS} and shop["official_title"]


def test_food_hours_override_tourapi(client, monkeypatch):
    """맛집은 TourAPI 운영시간 대신 한 모양으로 맞춘 표의 값을 쓰고, 출처에 그 사실을 붙입니다."""
    monkeypatch.setattr(tour, "FOOD_HOURS", {3: ("09:30~20:30 (마지막 주문 20:00)", "화요일")})
    body = client.get("/coast/3/info").json()
    assert body["fields"]["hours"] == "09:30~20:30 (마지막 주문 20:00)"
    assert body["fields"]["closed"] == "화요일"
    assert body["fields"]["parking"] == "가능 · 장애인 주차: 장애인 전용 주차구역 8대"  # 다른 칸은 TourAPI 그대로
    assert body["source"] == f"한국관광공사 관광정보(TourAPI) · {tour.FOOD_HOURS_SOURCE}"


def test_food_hours_table_is_one_shape():
    """맛집 76곳 모두 운영시간·쉬는 날이 있고, 시간은 "00:00~00:00 (마지막 주문 00:00)" 모양입니다."""
    import re

    from services.food_hours import FOOD_HOURS

    assert set(FOOD_HOURS) == set(range(74, 150))
    t = r"\d{2}:\d{2}"
    span = rf"(?:[월화수목금토일·~]+ )?{t}~{t}"
    shape = re.compile(rf"^{span}(?: · {span})*(?: \(마지막 주문 {t}(?: · {t})?\))?$")
    for pid, (hours, closed) in FOOD_HOURS.items():
        assert closed, pid
        assert hours == "임시 휴업 중" or shape.match(hours), (pid, hours)
