"""관리자: 해안·포구 목록·검색(커서) · 추가 · 수정 · 숨김. (docs/api.md 의 /admin)"""

import pytest

import main
from auth import get_current_user
from config import settings
from schemas import PlaceArea, PlaceKind, User
from constants import COAST_AREAS, COAST_KINDS
from services.paging import cut_page

ADMIN = User(id="00000000-0000-0000-0000-0000000000aa", email="Boss@Example.com")


@pytest.fixture
def as_admin(monkeypatch):
    """ADMIN_EMAILS 에 적힌 이메일로 로그인한 것으로 (대소문자는 가리지 않음)"""
    monkeypatch.setattr(settings, "admin_emails", ["boss@example.com"])
    main.app.dependency_overrides[get_current_user] = lambda: ADMIN
    yield ADMIN
    main.app.dependency_overrides.pop(get_current_user, None)


NEW_PLACE = {"title": "  김녕 성세기해변 ", "kind": "해변", "area": "동부", "address": "제주시 구좌읍 김녕리",
             "lat": 33.558, "lng": 126.759, "one_liner": "에메랄드빛 얕은 바다", "tags": ["#해수욕", "가족", "해수욕"]}


# ---------- 문지기 ----------

def test_needs_login(client):
    assert client.get("/admin/places").status_code == 401
    assert client.get("/admin/check").status_code == 401


def test_not_admin_is_403(client, login, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", ["boss@example.com"])
    for method, path in [("get", "/admin/check"), ("get", "/admin/places"), ("post", "/admin/places"),
                         ("patch", "/admin/places/1"), ("delete", "/admin/places/1")]:
        assert getattr(client, method)(path).status_code == 403, path


def test_no_admin_emails_means_nobody(client, login, monkeypatch):
    monkeypatch.setattr(settings, "admin_emails", [])
    assert client.get("/admin/check").status_code == 403


def test_admin_check(client, as_admin):
    assert client.get("/admin/check").status_code == 204


# ---------- 목록 · 검색 (커서) ----------

def test_cursor_walks_to_the_end_without_overlap(client, as_admin):
    seen, cursor = [], None
    while True:
        params = {"size": 4} | ({"cursor": cursor} if cursor is not None else {})
        body = client.get("/admin/places", params=params).json()
        seen += [p["id"] for p in body["items"]]
        cursor = body["next_cursor"]
        if cursor is None:
            break
    assert seen == [1, 2, 3, 4, 5, 6]


def test_first_page_has_next_cursor(client, as_admin):
    body = client.get("/admin/places", params={"size": 4}).json()
    assert [p["id"] for p in body["items"]] == [1, 2, 3, 4]
    assert body["next_cursor"] == 4
    assert body["items"][0]["hidden"] is False and body["items"][0]["source"] == "sample"


def test_exact_size_has_no_next(client, as_admin):
    assert client.get("/admin/places", params={"size": 6}).json()["next_cursor"] is None


def test_search_and_filters(client, as_admin):
    assert [p["id"] for p in client.get("/admin/places", params={"q": "해수욕장"}).json()["items"]] == [1, 2]
    assert [p["id"] for p in client.get("/admin/places", params={"area": "서부"}).json()["items"]] == [2, 4]
    assert [p["id"] for p in client.get("/admin/places", params={"kind": "포구", "area": "서부"}).json()["items"]] == [4]


def test_search_with_cursor(client, as_admin):
    first = client.get("/admin/places", params={"q": "해수욕장", "size": 1}).json()
    assert [p["id"] for p in first["items"]] == [1] and first["next_cursor"] == 1
    second = client.get("/admin/places", params={"q": "해수욕장", "size": 1, "cursor": 1}).json()
    assert [p["id"] for p in second["items"]] == [2] and second["next_cursor"] is None


def test_search_strips_filter_characters(client, as_admin, repo):
    # 쉼표 · 괄호 · % 는 DB 거르기 문법이라 검색어에서 뺍니다.
    client.get("/admin/places", params={"q": "함덕,title.eq.x)%"})
    assert repo.last_admin_query == "함덕 title.eq.x"
    client.get("/admin/places", params={"q": " ,() "})
    assert repo.last_admin_query is None


def test_bad_query_values(client, as_admin):
    assert client.get("/admin/places", params={"size": 51}).status_code == 422
    assert client.get("/admin/places", params={"cursor": -1}).status_code == 422
    assert client.get("/admin/places", params={"area": "우도"}).status_code == 422


def test_get_one(client, as_admin):
    assert client.get("/admin/places/3").json()["title"] == "성산일출봉"
    assert client.get("/admin/places/999").status_code == 404


# ---------- 추가 ----------

def test_add_place(client, as_admin):
    response = client.post("/admin/places", json=NEW_PLACE)
    assert response.status_code == 201
    place = response.json()
    assert place["id"] == 7 and place["title"] == "김녕 성세기해변"
    assert place["tags"] == ["해수욕", "가족"]          # # 를 떼고 겹치는 것은 한 번만
    assert place["source"] == "admin" and place["hidden"] is False
    # 공개 목록에도 바로 보임
    assert 7 in [p["id"] for p in client.get("/coast").json()["items"]]


@pytest.mark.parametrize("change", [
    {"title": "   "}, {"kind": "카페"}, {"area": "우도"}, {"lat": 37.5}, {"lng": 127.5},
    {"image_url": "http://not-https.com/a.jpg"}, {"tags": ["x" * 21]}, {"tags": ["t"] * 11},
])
def test_add_rejects_bad_values(client, as_admin, change):
    assert client.post("/admin/places", json=NEW_PLACE | change).status_code == 422


def test_add_needs_required_fields(client, as_admin):
    assert client.post("/admin/places", json={"title": "이름만"}).status_code == 422


# ---------- 수정 ----------

def test_update_only_sent_fields(client, as_admin):
    response = client.patch("/admin/places/4", json={"one_liner": "노을 맛집 포구", "tags": ["노을", "산책"]})
    assert response.status_code == 200
    place = response.json()
    assert place["one_liner"] == "노을 맛집 포구" and place["tags"] == ["노을", "산책"]
    assert place["title"] == "한림항" and place["updated_at"]


def test_update_empty_credit_becomes_null(client, as_admin):
    place = client.patch("/admin/places/1", json={"image_credit": "", "image_source_url": ""}).json()
    assert place["image_credit"] is None and place["image_source_url"] is None


def test_update_errors(client, as_admin):
    assert client.patch("/admin/places/1", json={}).status_code == 400
    assert client.patch("/admin/places/1", json={"title": None}).status_code == 422
    assert client.patch("/admin/places/1", json={"kind": "카페"}).status_code == 422
    assert client.patch("/admin/places/999", json={"one_liner": "x"}).status_code == 404


# ---------- 숨김 (삭제 대신) · 되살리기 ----------

def test_delete_hides_and_patch_restores(client, as_admin):
    assert client.delete("/admin/places/3").status_code == 204
    # 공개 쪽에서는 사라짐: 목록 · 한 곳 · 경로
    assert 3 not in [p["id"] for p in client.get("/coast").json()["items"]]
    assert client.get("/coast/3").status_code == 404
    # 관리자 쪽에서는 보이고, 숨긴 곳만 거를 수 있음
    assert client.get("/admin/places/3").json()["hidden"] is True
    assert [p["id"] for p in client.get("/admin/places", params={"hidden": True}).json()["items"]] == [3]
    assert 3 not in [p["id"] for p in client.get("/admin/places", params={"hidden": False}).json()["items"]]
    # 다시 지워도 그대로 204, 되살리면 공개 목록에 돌아옴
    assert client.delete("/admin/places/3").status_code == 204
    assert client.patch("/admin/places/3", json={"hidden": False}).json()["hidden"] is False
    assert client.get("/coast/3").status_code == 200


def test_delete_missing_is_404(client, as_admin):
    assert client.delete("/admin/places/999").status_code == 404


def test_hidden_place_cannot_be_saved_or_used_in_course(client, as_admin, repo):
    client.delete("/admin/places/2")
    assert client.put("/me/saved-places/2").status_code == 404
    assert client.post("/me/courses", json={"title": "서쪽", "place_ids": [2, 4]}).status_code == 404


def test_public_list_does_not_show_admin_fields(client):
    place = client.get("/coast").json()["items"][0]
    assert "hidden" not in place and "source" not in place


# ---------- 같아야 하는 것 · 순수 계산 ----------

def test_choices_match_constants():
    assert list(PlaceArea.__args__) == COAST_AREAS
    assert list(PlaceKind.__args__) == COAST_KINDS


def test_cut_page():
    rows = [{"id": i} for i in range(1, 6)]
    assert cut_page(rows, 5) == (rows, None)
    assert cut_page(rows, 4) == (rows[:4], 4)
    assert cut_page([], 3) == ([], None)
