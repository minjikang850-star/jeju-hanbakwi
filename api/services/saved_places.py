"""찜한 곳: 장소 기본 정보의 하트로 저장 (docs/api.md 의 /me/saved-places).

- 없는 장소는 찜할 수 없습니다 (지도에 그릴 수 없어서).
- 같은 곳을 두 번 찜하면 새로 쌓지 않고 처음 찜한 것을 돌려줍니다.
- 한 사람이 너무 많이 쌓지 않게 MAX_SAVED 곳까지만.
"""

MAX_SAVED = 200


class PlaceMissing(Exception):
    """DB 에 없는 장소 번호 → 404"""


class TooMany(Exception):
    """이미 MAX_SAVED 곳을 찜함 → 400 too_many"""


def save_place(repo, user_id: str, place_id: int) -> dict:
    place = repo.get_coast_place(place_id)
    if place is None:
        raise PlaceMissing
    saved = repo.list_saved_places(user_id)
    same = next((s for s in saved if s["place_id"] == place_id), None)
    if same:
        return same
    if len(saved) >= MAX_SAVED:
        raise TooMany
    return repo.add_saved_place(user_id, place_id, place["title"])
