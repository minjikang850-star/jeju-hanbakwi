"""해안·포구 주소 (내 주제 "바다 따라 제주 한 바퀴"): 선택지, 목록(거르기), 도로 경로, 한 곳. 누구나 볼 수 있습니다."""

from datetime import date
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query, Request

from constants import COAST_AREAS, COAST_KINDS
from repo import get_repo
from routers.params import RowId
from schemas import CoastList, CoastPlace, CoastRoute, SeaState, SunTimes, TodayPick, TravelInfo
from services.rate_limit import TooFast, client_ip, route_limit
from services.road_route import PlaceNotFound, RouteUnavailable, coast_route
from services.sea_state import SeaUnavailable, sea_state
from services.sun_times import SunUnavailable, sun_times, today_kst
from services.today_pick import today_now
from services.tour_info import InfoUnavailable, place_info

router = APIRouter(prefix="/coast", tags=["해안·포구"])

# 정해진 값만 받습니다. 그 밖의 값은 FastAPI 가 422 로 돌려보냅니다.
# (constants.py 의 목록과 같아야 해서 테스트에서 둘을 비교합니다)
CoastArea = Literal["제주시", "동부", "서귀포시", "서부"]
CoastKind = Literal["해변", "해안 명소", "포구", "맛집"]


@router.get("/meta")
def coast_meta():
    return {"kinds": COAST_KINDS, "areas": COAST_AREAS}


@router.get("", response_model=CoastList)
def list_coast(
    area: CoastArea | None = None,
    kind: CoastKind | None = None,
    tag: str | None = Query(default=None, min_length=1, max_length=20),
    repo=Depends(get_repo),
):
    items = repo.list_coast(area=area, kind=kind, tag=tag)
    return {"items": items, "total": len(items)}


# /{place_id} 보다 먼저 적어야 "sun"·"route"·"today" 를 장소 번호로 읽지 않습니다.
@router.get("/today", response_model=TodayPick)
def get_today_pick(repo=Depends(get_repo)):
    """오늘의 바당 추천: 시각 · 계절 · 날씨 · 일출·일몰로 주제 하나와 장소 몇 곳 (services/today_pick.py)"""
    return today_now(repo)


@router.get("/sun", response_model=SunTimes)
def get_sun_times(day: date | None = Query(default=None, alias="date")):
    try:
        return sun_times(day or today_kst())
    except SunUnavailable as error:
        raise HTTPException(status_code=503, detail="일출·일몰 시각을 지금 가져올 수 없습니다.") from error



@router.get("/sea", response_model=SeaState)
def get_sea_state():
    try:
        return sea_state()
    except SeaUnavailable as error:
        raise HTTPException(status_code=503, detail="바다 정보를 지금 가져올 수 없습니다.") from error


@router.get("/route", response_model=CoastRoute)
def get_coast_route(
    request: Request,
    # 숫자 2~10개를 쉼표로. 모양이 틀리면 FastAPI 가 422 로 돌려보냅니다.
    ids: str = Query(pattern=r"^\d{1,9}(,\d{1,9}){1,9}$", examples=["12,9,41"]),
    mode: str = Query("car", pattern=r"^(car|transit|walk)$"),
    repo=Depends(get_repo),
):
    try:
        route_limit.check(client_ip(request.headers, request.client.host if request.client else None))
    except TooFast as slow:
        raise HTTPException(status_code=429, detail="잠시 뒤 다시 시도해 주세요.", headers={"Retry-After": str(slow.retry_after)}) from None
    try:
        return coast_route(repo, [int(i) for i in ids.split(",")], mode)
    except PlaceNotFound as error:
        raise HTTPException(status_code=404, detail="해안·포구를 찾을 수 없습니다.") from error
    except RouteUnavailable as error:
        raise HTTPException(status_code=503, detail="도로 경로를 지금 가져올 수 없습니다.") from error


@router.get("/{place_id}", response_model=CoastPlace)
def get_coast_place(place_id: RowId, repo=Depends(get_repo)):
    place = repo.get_coast_place(place_id)
    if place is None:
        raise HTTPException(status_code=404, detail="해안·포구를 찾을 수 없습니다.")
    return place


@router.get("/{place_id}/info", response_model=TravelInfo)
def get_coast_info(place_id: RowId, repo=Depends(get_repo)):
    if repo.get_coast_place(place_id) is None:
        raise HTTPException(status_code=404, detail="해안·포구를 찾을 수 없습니다.")
    try:
        return place_info(place_id)
    except InfoUnavailable as error:
        raise HTTPException(status_code=503, detail="여행 정보를 지금 가져올 수 없습니다.") from error
