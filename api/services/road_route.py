"""코스의 실제 도로 거리·시간 (docs/api.md 의 GET /coast/route).

직선거리는 바다·오름을 돌아가는 제주 길과 차이가 커서(예: 김녕 → 오조포구 직선 18km, 도로 25km),
OSRM(OpenStreetMap 도로 자료로 길을 찾는 서버)에 실제 도로 경로를 묻습니다.

- 좌표는 화면에서 받지 않고 DB 에서 꺼냅니다. (아무 좌표나 넣어 이 서버를 남의 길찾기 중계에 쓰지 못하게)
- 같은 순서는 기억해 두었다가 다시 묻지 않습니다. 공개 시험 서버는 "초당 1번 정도" 만 쓰라는 규칙이 있어서입니다.
- 시간은 도로 길이·제한 속도로 어림한 값이라 막히는 길·신호·주차는 들어 있지 않습니다.
- 이동수단(자차·대중교통·도보)은 같은 도로 경로를 쓰고 시간만 다르게 셉니다. (OSRM 공개 서버는 차 길만 알려 줘서)
"""

import math
from functools import lru_cache

import httpx

from config import settings


class PlaceNotFound(Exception):
    """없는 장소 번호가 섞여 있음 → 404"""


class RouteUnavailable(Exception):
    """도로 경로 서버가 응답하지 않거나 길을 못 찾음 → 503 (화면은 직선 어림값으로 대신 보여 줌)"""


Point = tuple[float, float]  # (위도, 경도)

MODES = ("car", "transit", "walk")
WALK_KMH = 4  # 걷는 빠르기
BUS_KMH = 20  # 제주 버스 평균 빠르기 (정류장에 서는 시간 포함 어림)
BUS_WAIT_MINUTES = 10  # 구간마다 정류장까지 걷기 + 버스 기다리기
WALK_ONLY_KM = 1.0  # 이보다 가까우면 버스 대신 걸어서


def leg_minutes(mode: str, km: float, car_minutes: int) -> int:
    """한 구간의 시간. 대중교통·도보는 도로 길이로 어림합니다. (버스 시간표 API 는 무료로 쓸 수 없어서)"""
    walk = math.ceil(km / WALK_KMH * 60)
    if mode == "walk" or (mode == "transit" and km <= WALK_ONLY_KM):
        return walk
    if mode == "transit":
        return math.ceil(km / BUS_KMH * 60) + BUS_WAIT_MINUTES
    return car_minutes


def fetch_osrm(points: tuple[Point, ...]) -> dict:
    """OSRM 에 한 번 묻습니다. 테스트에서는 이 함수만 가짜로 바꿔 끼웁니다."""
    # OSRM 은 "경도,위도" 순서입니다. (위도,경도가 아님에 주의)
    coords = ";".join(f"{lng},{lat}" for lat, lng in points)
    url = f"{settings.osrm_url}/route/v1/driving/{coords}"
    params = {"overview": "simplified", "geometries": "geojson"}
    # 공개 서버 예절: 누가 부르는지 알 수 있게 이름을 붙입니다. (개인 정보는 넣지 않음)
    headers = {"User-Agent": "jeju-hanbakwi-learning/1.0 (educational sample)"}
    try:
        response = httpx.get(url, params=params, headers=headers, timeout=8)
        response.raise_for_status()
        return response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise RouteUnavailable(f"도로 경로 서버에 묻지 못했습니다: {error}") from error


@lru_cache(maxsize=256)
def road_route(points: tuple[Point, ...]) -> dict:
    """좌표 순서 → 구간별 km·분, 경로 선, 합계. (실패하면 기억하지 않고 예외를 던집니다)"""
    data = fetch_osrm(points)
    if data.get("code") != "Ok" or not data.get("routes"):
        raise RouteUnavailable(f"도로 경로를 찾지 못했습니다: {data.get('code')}")
    route = data["routes"][0]
    legs = [
        {"km": round(leg["distance"] / 1000, 1), "minutes": math.ceil(leg["duration"] / 60)}
        for leg in route["legs"]
    ]
    path = [[lat, lng] for lng, lat in route["geometry"]["coordinates"]]
    return {"legs": legs, "path": path}


def coast_route(repo, ids: list[int], mode: str = "car") -> dict:
    """장소 번호 순서 → 응답 모양(CoastRoute). 같은 번호가 두 번 나와도 순서대로 따릅니다."""
    places = {p["id"]: p for p in repo.get_coast_places(sorted(set(ids)))}
    missing = [i for i in ids if i not in places]
    if missing:
        raise PlaceNotFound(f"없는 장소 번호: {missing}")

    result = road_route(tuple((places[i]["lat"], places[i]["lng"]) for i in ids))
    # 기억해 둔 도로 경로(차 기준)는 그대로 두고, 이동수단에 맞춘 시간만 새로 셉니다.
    legs = [
        {"from_id": a, "to_id": b, "km": leg["km"], "minutes": leg_minutes(mode, leg["km"], leg["minutes"])}
        for (a, b), leg in zip(zip(ids, ids[1:]), result["legs"], strict=True)
    ]
    return {
        "source": "osrm",
        "mode": mode,
        "legs": legs,
        "path": result["path"],
        "total_km": round(sum(leg["km"] for leg in legs), 1),
        "total_minutes": sum(leg["minutes"] for leg in legs),
    }
