"""찜한 곳 (docs/api.md 의 GET /me/saved-places, PUT · DELETE /me/saved-places/{place_id})"""

from services import saved_places


def test_login_required(client):
    assert client.get("/me/saved-places").status_code == 401
    assert client.put("/me/saved-places/1").status_code == 401
    assert client.delete("/me/saved-places/1").status_code == 401


def test_save_list_and_unsave(client, login, repo):
    assert client.put("/me/saved-places/3").status_code == 200
    first = client.put("/me/saved-places/1").json()
    assert first["place_id"] == 1 and first["created_at"]
    again = client.put("/me/saved-places/1")  # 두 번 찜해도 한 줄
    assert again.status_code == 200 and again.json() == first
    assert [s["place_id"] for s in client.get("/me/saved-places").json()["items"]] == [1, 3]  # 최근 순
    assert client.delete("/me/saved-places/1").status_code == 204
    assert client.delete("/me/saved-places/1").status_code == 204  # 이미 풀었어도 204
    assert [s["place_id"] for s in client.get("/me/saved-places").json()["items"]] == [3]


def test_other_users_are_separate(client, login, repo):
    repo.add_saved_place("someone-else", 2, "남의 찜")
    assert client.get("/me/saved-places").json()["items"] == []
    client.delete("/me/saved-places/2")  # 남의 찜은 지워지지 않음
    assert len(repo.saved_places) == 1


def test_missing_place_and_limit(client, login, repo, monkeypatch):
    assert client.put("/me/saved-places/99999").status_code == 404
    monkeypatch.setattr(saved_places, "MAX_SAVED", 1)
    client.put("/me/saved-places/1")
    over = client.put("/me/saved-places/2")
    assert over.status_code == 400
    assert over.json()["detail"]["code"] == "too_many"
