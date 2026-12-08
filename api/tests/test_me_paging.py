"""/me/courses · /me/saved-places 커서 페이징. (docs/api.md)"""


def walk(client, path, size):
    """next_cursor 가 null 이 될 때까지 이어 받아 모든 items 를 모읍니다."""
    items, cursor, calls = [], None, 0
    while True:
        params = {"size": size} | ({"cursor": cursor} if cursor is not None else {})
        body = client.get(path, params=params).json()
        items += body["items"]
        cursor, calls = body["next_cursor"], calls + 1
        if cursor is None:
            return items, calls


def test_courses_cursor_newest_first_without_overlap(client, login):
    for n in range(5):
        client.post("/me/courses", json={"title": f"바당길 {n}", "place_ids": [1, 2]})
    first = client.get("/me/courses", params={"size": 2}).json()
    assert [c["title"] for c in first["items"]] == ["바당길 4", "바당길 3"]
    assert first["next_cursor"] == first["items"][-1]["id"]
    items, calls = walk(client, "/me/courses", 2)
    assert [c["title"] for c in items] == [f"바당길 {n}" for n in (4, 3, 2, 1, 0)] and calls == 3


def test_courses_default_size_returns_all_small_lists(client, login):
    client.post("/me/courses", json={"title": "하나", "place_ids": [1]})
    body = client.get("/me/courses").json()
    assert len(body["items"]) == 1 and body["next_cursor"] is None


def test_saved_places_cursor(client, login):
    for place_id in (1, 3, 5, 2):
        client.put(f"/me/saved-places/{place_id}")
    items, calls = walk(client, "/me/saved-places", 3)
    assert [s["place_id"] for s in items] == [2, 5, 3, 1] and calls == 2
    assert "id" not in items[0]   # 줄 번호는 커서로만 쓰고 내보내지 않음


def test_cursor_is_stable_when_item_removed_between_pages(client, login):
    for place_id in (1, 2, 3, 4):
        client.put(f"/me/saved-places/{place_id}")
    first = client.get("/me/saved-places", params={"size": 2}).json()
    assert [s["place_id"] for s in first["items"]] == [4, 3]
    client.delete("/me/saved-places/4")   # 이미 본 것을 지워도
    second = client.get("/me/saved-places", params={"size": 2, "cursor": first["next_cursor"]}).json()
    assert [s["place_id"] for s in second["items"]] == [2, 1]   # 겹치거나 건너뛰지 않음


def test_only_my_items_in_pages(client, login, repo):
    repo.add_my_course("someone-else", "남의 것", [1])
    client.post("/me/courses", json={"title": "내 것", "place_ids": [1]})
    assert [c["title"] for c in client.get("/me/courses", params={"size": 1}).json()["items"]] == ["내 것"]


def test_bad_paging_values(client, login):
    for path in ("/me/courses", "/me/saved-places"):
        assert client.get(path, params={"size": 0}).status_code == 422
        assert client.get(path, params={"size": 51}).status_code == 422
        assert client.get(path, params={"cursor": -1}).status_code == 422
