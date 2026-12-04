"""나만의 바당길: 사용자가 고른 장소를 순서대로 저장 (docs/api.md 의 /me/courses).

- 없는 장소 번호는 받지 않습니다 (지도에 그릴 수 없어서).
- 한 사람이 너무 많이 쌓지 않게 MAX_COURSES 개까지만.
- 이동 거리·시간은 저장하지 않고, 화면이 GET /coast/route 로 그때그때 묻습니다.
"""

MAX_COURSES = 30


class PlaceMissing(Exception):
    """DB 에 없는 장소 번호가 있음 → 404"""


class TooMany(Exception):
    """이미 MAX_COURSES 개를 저장함 → 400 too_many"""


def save_course(repo, user_id: str, title: str, place_ids: list[int]) -> dict:
    found = {p["id"] for p in repo.get_coast_places(place_ids)}
    if found != set(place_ids):
        raise PlaceMissing
    if len(repo.list_my_courses(user_id)) >= MAX_COURSES:
        raise TooMany
    return repo.add_my_course(user_id, title, place_ids)
