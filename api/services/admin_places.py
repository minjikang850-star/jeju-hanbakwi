"""관리자의 해안·포구 관리: 목록·검색(커서) · 한 곳 · 추가 · 수정 · 숨김(삭제 대신).

- 지우지 않고 숨깁니다(hidden). 사용자가 저장한 바당길 · 찜이 장소 번호를 가리키고 있어서입니다.
  숨긴 곳은 공개 목록 · 지도 · 챗봇 · 새 바당길/찜에서 빠지고, 수정으로 hidden=false 를 보내면 되살아납니다.
- 관리자가 손으로 넣은 곳은 source 를 "admin" 으로 적어, 받아 온 데이터(sample 등)와 구분합니다.
"""

import re
import uuid

from services.paging import cut_page

# PostgREST 의 or 거르기 글자(쉼표 · 괄호)와 like 의 특수 글자를 검색어에서 뺍니다.
# 그대로 두면 검색어가 거르기 문법으로 읽혀 엉뚱한 조건이 붙을 수 있습니다.
_UNSAFE = re.compile(r'[,()%*_\\"]')


class NotFound(Exception):
    """그 번호의 장소가 없음 → 404"""


class NothingToChange(Exception):
    """고칠 칸을 하나도 보내지 않음 → 400"""


def clean_query(q: str | None) -> str | None:
    """검색어 다듬기. 빈 글자가 되면 None (검색 안 함)."""
    if q is None:
        return None
    q = _UNSAFE.sub(" ", q).strip()
    return q or None


def list_places(repo, q=None, area=None, kind=None, hidden=None, cursor=None, size=20):
    rows = repo.admin_list_coast(q=clean_query(q), area=area, kind=kind, hidden=hidden, after_id=cursor, size=size + 1)
    items, next_cursor = cut_page(rows, size)
    return {"items": items, "next_cursor": next_cursor}


def get_place(repo, place_id: int) -> dict:
    place = repo.admin_get_coast(place_id)
    if place is None:
        raise NotFound
    return place


def add_place(repo, fields: dict) -> dict:
    row = {**fields, "source": "admin", "source_id": uuid.uuid4().hex}
    return repo.admin_add_coast(row)


def update_place(repo, place_id: int, changes: dict) -> dict:
    if not changes:
        raise NothingToChange
    # 출처를 빈 글자로 보냈으면 "없음"(null)으로. 화면은 null 이면 출처 줄을 그리지 않습니다.
    for key in ("image_url", "image_credit", "image_source_url"):
        if changes.get(key) == "":
            changes[key] = None
    place = repo.admin_update_coast(place_id, changes)
    if place is None:
        raise NotFound
    return place


def hide_place(repo, place_id: int) -> None:
    """DELETE 주소가 부르는 "지우기" = 숨기기. 이미 숨긴 곳이어도 그대로 성공."""
    update_place(repo, place_id, {"hidden": True})
