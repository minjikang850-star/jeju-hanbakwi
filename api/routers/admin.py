"""관리자만 쓰는 주소: 해안·포구 목록·검색(커서) · 한 곳 · 추가 · 수정 · 숨김 (docs/api.md 의 /admin).

모든 주소에 get_admin_user 를 붙입니다(아래 router 의 dependencies).
관리자인지는 서버가 정합니다 — 환경변수 ADMIN_EMAILS 에 적힌 이메일로 로그인한 사람만 통과합니다.
화면에서 관리자 메뉴를 숨기는 것은 편의일 뿐이고, 막는 일은 여기서 합니다.
받아서 services/admin_places.py 에 넘기고 돌려주기만 합니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from auth import get_admin_user
from repo import get_repo
from routers.params import MAX_ROW_ID, RowId
from schemas import AdminPlace, AdminPlacePage, PlaceArea, PlaceCreate, PlaceKind, PlacePatch
from services import admin_places
from services.paging import MAX_PAGE_SIZE, PAGE_SIZE

router = APIRouter(prefix="/admin", tags=["관리자"], dependencies=[Depends(get_admin_user)])

NOT_FOUND = "해안·포구를 찾을 수 없습니다."


@router.get("/check", status_code=204)
def check_admin():
    """화면이 관리자 메뉴를 보일지 묻는 주소. 관리자면 204, 아니면 403(로그인 안 했으면 401)."""
    return Response(status_code=204)


@router.get("/places", response_model=AdminPlacePage)
def list_places(
    q: str | None = Query(default=None, max_length=40, description="이름 · 주소 일부"),
    area: PlaceArea | None = None,
    kind: PlaceKind | None = None,
    hidden: bool | None = Query(default=None, description="true = 숨긴 곳만, false = 보이는 곳만"),
    cursor: int | None = Query(default=None, ge=0, le=MAX_ROW_ID, description="앞 응답의 next_cursor"),
    size: int = Query(default=PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    repo=Depends(get_repo),
):
    return admin_places.list_places(repo, q=q, area=area, kind=kind, hidden=hidden, cursor=cursor, size=size)


@router.get("/places/{place_id}", response_model=AdminPlace)
def get_place(place_id: RowId, repo=Depends(get_repo)):
    try:
        return admin_places.get_place(repo, place_id)
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail=NOT_FOUND) from None


@router.post("/places", response_model=AdminPlace, status_code=201)
def add_place(body: PlaceCreate, repo=Depends(get_repo)):
    return admin_places.add_place(repo, body.model_dump())


@router.patch("/places/{place_id}", response_model=AdminPlace)
def update_place(place_id: RowId, body: PlacePatch, repo=Depends(get_repo)):
    changes = body.model_dump(exclude_unset=True)   # 보낸 칸만
    # 이름 · 종류 · 권역 · 숨김 · 태그는 비울 수 없는 칸이라 null 로 보내면 막습니다.
    if any(key in changes and changes[key] is None for key in ("title", "kind", "area", "hidden", "tags")):
        raise HTTPException(status_code=422, detail="이름 · 종류 · 권역 · 숨김 · 태그는 비울 수 없습니다.")
    try:
        return admin_places.update_place(repo, place_id, changes)
    except admin_places.NothingToChange:
        raise HTTPException(status_code=400, detail="고칠 내용이 없습니다.") from None
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail=NOT_FOUND) from None


@router.delete("/places/{place_id}", status_code=204)
def hide_place(place_id: RowId, repo=Depends(get_repo)):
    """지우기 = 숨기기 (되살리려면 PATCH 로 hidden=false)"""
    try:
        admin_places.hide_place(repo, place_id)
    except admin_places.NotFound:
        raise HTTPException(status_code=404, detail=NOT_FOUND) from None
    return Response(status_code=204)
