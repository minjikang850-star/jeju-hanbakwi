"""나만의 바당길 주소 (docs/api.md 의 GET · POST /me/courses, DELETE /me/courses/{id}).

받아서 services/my_courses.py 에 넘기고 돌려주기만 합니다.
로그인한 사람만 — 사용자 ID 는 서버가 토큰으로 확인한 user.id 만 씁니다. (본문의 ID 는 받지 않음)
"""

from fastapi import APIRouter, Depends, HTTPException, Query, Response

from auth import get_current_user
from repo import get_repo
from routers.params import MAX_ROW_ID, RowId
from schemas import MyCourse, MyCourseIn, MyCourseList, User
from services.my_courses import MAX_COURSES, PlaceMissing, TooMany, save_course
from services.paging import MAX_PAGE_SIZE, PAGE_SIZE, cut_page

router = APIRouter(prefix="/me/courses", tags=["나만의 바당길"])


@router.get("", response_model=MyCourseList)
def list_courses(
    cursor: int | None = Query(default=None, ge=0, le=MAX_ROW_ID, description="앞 응답의 next_cursor"),
    size: int = Query(default=PAGE_SIZE, ge=1, le=MAX_PAGE_SIZE),
    user: User = Depends(get_current_user),
    repo=Depends(get_repo),
):
    items, next_cursor = cut_page(repo.list_my_courses(user.id, before_id=cursor, size=size + 1), size)
    return {"items": items, "next_cursor": next_cursor}


@router.post("", response_model=MyCourse, status_code=201)
def add_course(body: MyCourseIn, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    try:
        return save_course(repo, user.id, body.title, body.place_ids)
    except PlaceMissing as error:
        raise HTTPException(status_code=404, detail="해안·포구를 찾을 수 없습니다.") from error
    except TooMany as error:
        detail = {"code": "too_many", "message": f"바당길은 {MAX_COURSES}개까지 저장할 수 있어요. 안 쓰는 것을 지워 주세요."}
        raise HTTPException(status_code=400, detail=detail) from error


@router.delete("/{course_id}", status_code=204)
def delete_course(course_id: RowId, user: User = Depends(get_current_user), repo=Depends(get_repo)):
    if not repo.delete_my_course(user.id, course_id):
        raise HTTPException(status_code=404, detail="바당길을 찾을 수 없습니다.")
    return Response(status_code=204)
