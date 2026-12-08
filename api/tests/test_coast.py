"""해안·포구 주소(내 주제). docs/api.md 의 "해안·포구" 약속을 지키는지 확인합니다."""

from typing import get_args

from constants import COAST_AREAS, COAST_KINDS
from routers.coast import CoastArea, CoastKind


def test_coast_meta_matches_constants(client):
    assert client.get("/coast/meta").json() == {"kinds": COAST_KINDS, "areas": COAST_AREAS}
    # 주소가 받는 값(Literal)과 constants.py 목록이 어긋나지 않게
    assert list(get_args(CoastArea)) == COAST_AREAS
    assert list(get_args(CoastKind)) == COAST_KINDS


def test_coast_list_all(client):
    body = client.get("/coast").json()
    assert body["total"] == 6 and len(body["items"]) == 6
    assert set(body["items"][0]) == {
        "id", "title", "kind", "area", "address", "lat", "lng", "one_liner", "tags",
        "image_url", "image_credit", "image_source_url",
    }


def test_coast_filters_combine(client):
    ids = lambda params: [p["id"] for p in client.get("/coast", params=params).json()["items"]]  # noqa: E731
    assert ids({"area": "동부"}) == [1, 3]
    assert ids({"kind": "포구"}) == [4, 5]
    assert ids({"tag": "노을"}) == [2, 4]
    assert ids({"area": "서부", "tag": "노을"}) == [2, 4]
    assert ids({"area": "서부", "kind": "포구", "tag": "노을"}) == [4]
    # 맞는 곳이 없으면 빈 목록 (오류가 아님)
    assert client.get("/coast", params={"area": "제주시", "kind": "해변"}).json() == {"items": [], "total": 0}


def test_coast_bad_query_is_rejected(client):
    assert client.get("/coast", params={"area": "한라산"}).status_code == 422
    assert client.get("/coast", params={"kind": "호텔"}).status_code == 422
    assert client.get("/coast", params={"tag": ""}).status_code == 422


def test_coast_detail_and_404(client):
    place = client.get("/coast/1").json()
    assert place["title"] == "함덕해수욕장"
    assert place["image_credit"] == "찍은 사람 · CC0"
    assert client.get("/coast/2").json()["image_url"] is None
    missing = client.get("/coast/9999")
    assert missing.status_code == 404
    assert "detail" in missing.json()
