"""GET /coast/route — 실제 도로 거리·시간. 진짜 OSRM 은 부르지 않고 fetch_osrm 을 가짜로 바꿉니다."""

import pytest

from services import road_route


def fake_osrm(points):
    """구간마다 12.34km · 601초(→ 11분), 경로 선은 [경도, 위도] 로 줍니다(OSRM 모양)."""
    return {
        "code": "Ok",
        "routes": [
            {
                "legs": [{"distance": 12340, "duration": 601} for _ in points[1:]],
                "geometry": {"coordinates": [[lng, lat] for lat, lng in points]},
            }
        ],
    }


@pytest.fixture(autouse=True)
def fresh_cache():
    """테스트끼리 기억해 둔 경로가 섞이지 않게 비웁니다."""
    road_route.road_route.cache_clear()
    yield
    road_route.road_route.cache_clear()


def test_route_follows_given_order(client, monkeypatch):
    calls = []
    monkeypatch.setattr(road_route, "fetch_osrm", lambda points: calls.append(points) or fake_osrm(points))

    body = client.get("/coast/route", params={"ids": "3,1,4"}).json()

    assert [(leg["from_id"], leg["to_id"]) for leg in body["legs"]] == [(3, 1), (1, 4)]
    assert body["legs"][0] == {"from_id": 3, "to_id": 1, "km": 12.3, "minutes": 11}  # 601초 → 올림 11분
    assert body["total_km"] == 24.6 and body["total_minutes"] == 22
    assert body["source"] == "osrm" and body["mode"] == "car"
    # 경로 선은 [위도, 경도] 로 뒤집어 줍니다. (가짜 데이터는 모두 33.4, 126.5)
    assert body["path"][0] == [33.4, 126.5]
    # 좌표는 화면이 아니라 DB(가짜 저장소)에서 꺼냅니다.
    assert calls == [((33.4, 126.5), (33.4, 126.5), (33.4, 126.5))]


def test_same_route_is_asked_once(client, monkeypatch):
    calls = []
    monkeypatch.setattr(road_route, "fetch_osrm", lambda points: calls.append(points) or fake_osrm(points))
    client.get("/coast/route", params={"ids": "1,2"})
    client.get("/coast/route", params={"ids": "1,2"})
    assert len(calls) == 1


@pytest.mark.parametrize("ids", ["1", "1,", "a,b", "1,2,3,4,5,6,7,8,9,10,11", ""])
def test_bad_ids_are_422(client, ids):
    assert client.get("/coast/route", params={"ids": ids}).status_code == 422


def test_unknown_place_is_404(client, monkeypatch):
    monkeypatch.setattr(road_route, "fetch_osrm", fake_osrm)
    assert client.get("/coast/route", params={"ids": "1,999"}).status_code == 404


def test_router_down_is_503_and_not_remembered(client, monkeypatch):
    def down(points):
        raise road_route.RouteUnavailable("시험용 고장")

    monkeypatch.setattr(road_route, "fetch_osrm", down)
    response = client.get("/coast/route", params={"ids": "1,2"})
    assert response.status_code == 503
    assert response.json()["detail"] == "도로 경로를 지금 가져올 수 없습니다."

    # 고장이 풀리면 바로 다시 됩니다. (실패는 기억하지 않음)
    monkeypatch.setattr(road_route, "fetch_osrm", fake_osrm)
    assert client.get("/coast/route", params={"ids": "1,2"}).status_code == 200


def test_no_route_found_is_503(client, monkeypatch):
    monkeypatch.setattr(road_route, "fetch_osrm", lambda points: {"code": "NoRoute", "routes": []})
    assert client.get("/coast/route", params={"ids": "1,2"}).status_code == 503


def test_place_detail_still_works_after_route_path(client):
    """"/coast/route" 를 먼저 적어도 "/coast/{id}" 는 그대로 동작해야 합니다."""
    assert client.get("/coast/1").json()["title"] == "함덕해수욕장"


def test_mode_changes_only_minutes(client, monkeypatch):
    """도보 = 시속 4km, 대중교통 = 시속 20km + 10분 기다리기. 거리·경로 선은 같고, 도로 경로는 한 번만 묻습니다."""
    calls = []
    monkeypatch.setattr(road_route, "fetch_osrm", lambda points: calls.append(points) or fake_osrm(points))
    car = client.get("/coast/route", params={"ids": "1,2"}).json()
    walk = client.get("/coast/route", params={"ids": "1,2", "mode": "walk"}).json()
    bus = client.get("/coast/route", params={"ids": "1,2", "mode": "transit"}).json()

    assert walk["mode"] == "walk" and bus["mode"] == "transit"
    assert walk["legs"][0]["km"] == car["legs"][0]["km"] == 12.3
    assert walk["path"] == car["path"]
    assert walk["legs"][0]["minutes"] == 185  # 12.3km ÷ 4km/h = 184.5분 → 올림
    assert bus["legs"][0]["minutes"] == 37 + 10  # 12.3km ÷ 20km/h = 36.9분 → 37 + 기다리기 10
    assert bus["total_minutes"] == 47
    assert len(calls) == 1


def test_short_transit_leg_is_walked():
    assert road_route.leg_minutes("transit", 0.8, 3) == 12  # 1km 이하는 걸어서 (0.8 ÷ 4 × 60)
    assert road_route.leg_minutes("car", 0.8, 3) == 3


def test_bad_mode_is_422(client):
    assert client.get("/coast/route", params={"ids": "1,2", "mode": "bike"}).status_code == 422
