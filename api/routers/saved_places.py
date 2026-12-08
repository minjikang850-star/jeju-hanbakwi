"""찜한 곳 주소 (docs/api.md 의 GET /me/saved-places, PUT · DELETE /me/saved-places/{place_id}).

받아서 services/saved_places.py 에 넘기고 돌려주기만 합니다.
로그인한 사람만 — 사용자 ID 는 서버가 토큰으로 확인한 user.id 만 씁니다.
"""

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from auth import get_current_user
from repo import get_repo
from routers.params import MAX_ROW_ID, RowId
from schemas import SavedPlace, SavedPlaceList, User
from services.paging import MAX_PAGE_SIZE, PAGE_SIZE, cut_page
from services.saved_places import MAX_SAVED, PlaceMissing, TooMany, save_place

router = APIRouter(prefix="/me/saved-places", tags=["찜한 곳"])


@router.get("", response_model=SavedPlaceList)
def list_saved(
    cursor: int | None = Query(default=None, ge=0, le=MAX_ROW_ID, description="앞 응답의 next_cursor"),
    size: int = Query(default=PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    user: User = Depends(get_current_user),
    repo=Depends(get_repo),
):
    items, next_cursor = cut_page(repo.list_saved_places(user.id, before_id=cursor, size=size + 1), size)
    return {"items": items, "next_cursor": next_cursor}


@router.put("/{place_id}", response_model=SavedPlace)
def add_saved(place_id: RowId, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return save_place(repo, user.id, place_id)
    except PlaceMissing as error:
        raise HTTPException(status_code=404, detail="해안·포구를 찾을 수 없습니다.") from error
    except TooMany as error:
        detail = {"code": "too_many", "message": f"찜은 {MAX_SAVED}곳까지 할 수 있어요. 안 가는 곳을 풀어 주세요."}
        raise HTTPException(status_code=400, detail=detail) from error


@router.delete("/{place_id}", status_code=204)
def delete_saved(place_id: RowId, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    repo.delete_saved_place(user.id, place_id)
    return Response(status_code=204)
