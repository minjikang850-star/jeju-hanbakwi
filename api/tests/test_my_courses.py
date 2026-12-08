"""나만의 바당길 (docs/api.md 의 GET · POST /me/courses, DELETE /me/courses/{id})"""

from services import my_courses

BODY = {"title": "  동쪽 바다 하루  ", "place_ids": [3, 1, 2]}


def test_login_required(client):
    assert client.get("/me/courses").status_code == 401
    assert client.post("/me/courses", json=BODY).status_code == 401
    assert client.delete("/me/courses/1").status_code == 401


def test_save_and_list_in_order(client, login, repo):
    saved = client.post("/me/courses", json=BODY)
    assert saved.status_code == 201
    body = saved.json()
    assert body["title"] == "동쪽 바다 하루"  # 앞뒤 빈칸은 지움
    assert body["place_ids"] == [3, 1, 2]  # 들르는 순서 그대로
    client.post("/me/courses", json={"title": "두 번째", "place_ids": [4]})
    items = client.get("/me/courses").json()["items"]
    assert [c["title"] for c in items] == ["두 번째", "동쪽 바다 하루"]  # 최근 순
    assert all(c["id"] and c["created_at"] for c in items)


def test_other_users_courses_are_hidden(client, login, repo):
    repo.add_my_course("someone-else", "남의 코스", [1, 2])
    assert client.get("/me/courses").json()["items"] == []
    assert client.delete("/me/courses/1").status_code == 404  # 남의 것은 못 지움
    assert len(repo.my_courses) == 1


def test_delete_mine(client, login):
    cid = client.post("/me/courses", json=BODY).json()["id"]
    assert client.delete(f"/me/courses/{cid}").status_code == 204
    assert client.get("/me/courses").json()["items"] == []
    assert client.delete(f"/me/courses/{cid}").status_code == 404


def test_bad_bodies(client, login):
    assert client.post("/me/courses", json={"title": "   ", "place_ids": [1]}).status_code == 422
    assert client.post("/me/courses", json={"title": "가" * 41, "place_ids": [1]}).status_code == 422
    assert client.post("/me/courses", json={"title": "코스", "place_ids": []}).status_code == 422
    assert client.post("/me/courses", json={"title": "코스", "place_ids": list(range(1, 12))}).status_code == 422
    assert client.post("/me/courses", json={"title": "코스", "place_ids": [1, 1]}).status_code == 422
    assert client.post("/me/courses", json={"title": "코스", "place_ids": [1, 999]}).status_code == 404


def test_too_many(client, login, monkeypatch):
    monkeypatch.setattr(my_courses, "MAX_COURSES", 2)
    for _ in range(2):
        assert client.post("/me/courses", json=BODY).status_code == 201
    res = client.post("/me/courses", json=BODY)
    assert res.status_code == 400 and res.json()["detail"]["code"] == "too_many"
