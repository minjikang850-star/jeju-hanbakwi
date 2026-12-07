"""테스트용 가짜 DB. repo.SupabaseRepo 와 같은 함수를 메모리 안에서 흉내 냅니다."""

from datetime import datetime, timezone


def make_spot(spot_id: int, title: str, category: str, area: str, theme_tags: list[str], indoor: bool) -> dict:
    """필드는 schemas.Spot 과 같습니다."""
    return {
        "id": spot_id,
        "title": title,
        "category": category,
        "area": area,
        "address": f"제주특별자치도 {title}",
        "lat": 33.4,
        "lng": 126.5,
        "image_url": None,
        "image_credit": None,
        "image_source_url": None,
        "overview": f"{title} 소개 글입니다.",
        "one_liner": f"{title} 한 줄 소개입니다.",
        "theme_tags": theme_tags,
        "indoor": indoor,
    }


# 테스트 안에 직접 적은 관광지 12건
SPOTS = [
    make_spot(1, "성산일출봉", "관광지", "동부", ["바다", "오름", "사진"], False),
    make_spot(2, "만장굴", "관광지", "동부", [], True),
    make_spot(3, "협재해수욕장", "관광지", "서부", ["바다", "아이와"], False),
    make_spot(4, "천지연폭포", "관광지", "서귀포시", ["숲", "폭포"], False),
    make_spot(5, "오설록 티뮤지엄", "문화시설", "서부", ["박물관", "카페"], True),
    make_spot(6, "아쿠아플라넷 제주", "문화시설", "동부", ["아이와"], True),
    make_spot(7, "국립제주박물관", "문화시설", "제주시", ["박물관", "체험", "역사", "아이와"], True),
    make_spot(8, "사려니숲길", "관광지", "동부", ["숲"], False),
    make_spot(9, "새별오름", "관광지", "서부", ["오름"], False),
    make_spot(10, "카멜리아힐", "관광지", "서부", ["사진"], False),
    make_spot(11, "동문재래시장", "쇼핑", "제주시", ["시장"], False),
    make_spot(12, "흑돼지거리", "음식점", "제주시", [], False),
]


def make_coast(place_id: int, title: str, kind: str, area: str, tags: list[str], image: bool = False) -> dict:
    """필드는 schemas.CoastPlace 와 같습니다."""
    return {
        "id": place_id,
        "title": title,
        "kind": kind,
        "area": area,
        "address": f"제주 {title}",
        "lat": 33.4,
        "lng": 126.5,
        "one_liner": f"{title} 한 줄 소개입니다.",
        "tags": tags,
        "image_url": f"https://example.com/{place_id}.jpg" if image else None,
        "image_credit": "찍은 사람 · CC0" if image else None,
        "image_source_url": f"https://example.com/{place_id}" if image else None,
    }


# 테스트 안에 직접 적은 해안·포구 6곳
COAST = [
    make_coast(1, "함덕해수욕장", "해변", "동부", ["해수욕", "산책"], image=True),
    make_coast(2, "협재해수욕장", "해변", "서부", ["해수욕", "노을"]),
    make_coast(3, "성산일출봉", "해안 명소", "동부", ["일출", "지질"], image=True),
    make_coast(4, "한림항", "포구", "서부", ["노을"]),
    make_coast(5, "서귀포항 · 새연교", "포구", "서귀포시", ["산책", "야경"]),
    make_coast(6, "동문재래시장", "맛집", "제주시", ["시장"]),
]


class FakeRepo:
    def __init__(self):
        self.spots = [dict(spot) for spot in SPOTS]
        self.coast = [dict(place) for place in COAST]
        self.chat_usage: list[dict] = []  # {user_id, key_source, created_at(datetime)}
        self.my_courses: list[dict] = []  # {id, user_id, title, place_ids, created_at}
        self.saved_places: list[dict] = []  # {user_id, place_id, title, created_at}
        self.consents: list[dict] = []  # {user_id, version, agreed_at}
        self.deleted_users: list[str] = []  # 지운 로그인 계정
        self.fail_auth_delete = False  # True 면 로그인 계정 지우기가 실패하는 척

    def list_spots(self, page=1, size=20):
        start = (page - 1) * size
        return self.spots[start : start + size], len(self.spots)

    def get_spot(self, spot_id):
        return next((s for s in self.spots if s["id"] == spot_id), None)

    # 공개 질의는 숨긴 곳을 빼고, 관리자만 보는 칸(hidden · source · updated_at)도 내보내지 않습니다.
    PUBLIC = ("id", "title", "kind", "area", "address", "lat", "lng", "one_liner", "tags",
              "image_url", "image_credit", "image_source_url")

    def _public(self, place):
        return {k: place[k] for k in self.PUBLIC}

    def _shown(self):
        return [p for p in self.coast if not p.get("hidden")]

    def list_coast(self, area=None, kind=None, tag=None):
        return [
            self._public(p) for p in self._shown()
            if (area is None or p["area"] == area) and (kind is None or p["kind"] == kind) and (tag is None or tag in p["tags"])
        ]

    def get_coast_place(self, place_id):
        return next((self._public(p) for p in self._shown() if p["id"] == place_id), None)

    def get_coast_places(self, ids):
        return [self._public(p) for p in self._shown() if p["id"] in ids]

    # ---------- 관리자 ----------
    def _admin(self, place):
        return {**place, "hidden": place.get("hidden", False), "source": place.get("source", "sample"),
                "updated_at": place.get("updated_at")}

    def admin_list_coast(self, q=None, area=None, kind=None, hidden=None, after_id=None, size=21):
        self.last_admin_query = q   # 테스트에서 검색어가 어떻게 다듬어졌는지 보려고
        rows = [
            self._admin(p) for p in sorted(self.coast, key=lambda p: p["id"])
            if (q is None or q in p["title"] or q in p["address"])
            and (area is None or p["area"] == area) and (kind is None or p["kind"] == kind)
            and (hidden is None or p.get("hidden", False) == hidden)
            and (after_id is None or p["id"] > after_id)
        ]
        return rows[:size]

    def admin_get_coast(self, place_id):
        return next((self._admin(p) for p in self.coast if p["id"] == place_id), None)

    def admin_add_coast(self, row):
        place = {**row, "id": max(p["id"] for p in self.coast) + 1, "hidden": False,
                 "updated_at": datetime.now(timezone.utc).isoformat()}
        self.coast.append(place)
        return self._admin(place)

    def admin_update_coast(self, place_id, changes):
        place = next((p for p in self.coast if p["id"] == place_id), None)
        if place is None:
            return None
        place.update(changes, updated_at=datetime.now(timezone.utc).isoformat())
        return self._admin(place)

    def add_chat_usage(self, user_id, key_source, created_at=None):
        """created_at 을 주면 그 시각으로 (테스트에서 "1분 전" 같은 기록을 만들 때)"""
        self.chat_usage.append({"user_id": user_id, "key_source": key_source, "created_at": created_at or datetime.now(timezone.utc)})

    def count_chat_usage(self, user_id, since=None, key_source=None):
        start = datetime.fromisoformat(since) if since else None
        return sum(
            1 for row in self.chat_usage
            if row["user_id"] == user_id
            and (start is None or row["created_at"] >= start)
            and (key_source is None or row["key_source"] == key_source)
        )

    @staticmethod
    def _page(rows, before_id, size):
        """진짜 repo._page 처럼: id 큰 순, before_id 보다 작은 것만, size 개"""
        rows = sorted((r for r in rows if before_id is None or r["id"] < before_id), key=lambda r: r["id"], reverse=True)
        return rows[:size] if size else rows

    def list_my_courses(self, user_id, before_id=None, size=None):
        mine = [c for c in self.my_courses if c["user_id"] == user_id]
        return [{k: v for k, v in c.items() if k != "user_id"} for c in self._page(mine, before_id, size)]

    def add_my_course(self, user_id, title, place_ids):
        course = {"id": len(self.my_courses) + 1, "user_id": user_id, "title": title, "place_ids": place_ids,
                  "created_at": datetime.now(timezone.utc).isoformat()}
        self.my_courses.append(course)
        return {k: v for k, v in course.items() if k != "user_id"}

    def delete_my_course(self, user_id, course_id):
        before = len(self.my_courses)
        self.my_courses = [c for c in self.my_courses if not (c["id"] == course_id and c["user_id"] == user_id)]
        return len(self.my_courses) < before

    def list_saved_places(self, user_id, before_id=None, size=None):
        mine = [s for s in self.saved_places if s["user_id"] == user_id]
        return [{"id": s["id"], "place_id": s["place_id"], "created_at": s["created_at"]} for s in self._page(mine, before_id, size)]

    def add_saved_place(self, user_id, place_id, title):
        self.next_row_id = getattr(self, "next_row_id", 0) + 1   # trips 표의 줄 번호처럼 계속 커짐
        item = {"id": self.next_row_id, "user_id": user_id, "place_id": place_id, "title": title,
                "created_at": datetime.now(timezone.utc).isoformat()}
        self.saved_places.append(item)
        return {"place_id": place_id, "created_at": item["created_at"]}

    def delete_saved_place(self, user_id, place_id):
        self.saved_places = [s for s in self.saved_places if not (s["user_id"] == user_id and s["place_id"] == place_id)]

    def get_consent(self, user_id):
        mine = [c for c in self.consents if c["user_id"] == user_id]
        return {"version": mine[-1]["version"], "agreed_at": mine[-1]["agreed_at"]} if mine else None

    def add_consent(self, user_id, version):
        item = {"user_id": user_id, "version": version, "agreed_at": datetime.now(timezone.utc).isoformat()}
        self.consents.append(item)
        return {"version": version, "agreed_at": item["agreed_at"]}

    def delete_user_records(self, user_id):
        self.chat_usage = [r for r in self.chat_usage if r["user_id"] != user_id]
        self.my_courses = [c for c in self.my_courses if c["user_id"] != user_id]
        self.saved_places = [s for s in self.saved_places if s["user_id"] != user_id]
        self.consents = [c for c in self.consents if c["user_id"] != user_id]

    def delete_auth_user(self, user_id):
        if self.fail_auth_delete:
            raise RuntimeError("가짜 로그인 서버 오류")
        self.deleted_users.append(user_id)
