"""DB(Supabase)에 묻고 답을 받아 오는 곳. (저장소 패턴)

서버의 다른 파일은 DB 를 직접 만지지 않고 여기 있는 함수만 부릅니다.
=> DB 가 바뀌어도 이 파일만 고치면 되고, 테스트에서는 가짜(tests/fakes.py)로 바꿔 끼울 수 있습니다.

다른 파일이 기대하는 함수는 아래가 전부입니다. 가짜 DB 도 이 이름과 모양만 맞추면 됩니다.
  list_spots(page, size) → (목록, 전체 개수)
  get_spot(spot_id) → 한 곳 또는 None
  list_coast(area, kind, tag) → 해안·포구 목록 (조건이 None 이면 거르지 않음)
  get_coast_place(place_id) → 해안·포구 한 곳 또는 None
  get_coast_places(ids) → 그 번호들의 해안·포구 (순서는 상관없음, 없는 번호는 빠짐)
  add_chat_usage(user_id, key_source) → 바당 도우미 답 하나를 기록 (키·질문은 적지 않음)
  count_chat_usage(user_id, since=None, key_source=None) → 그 사람의 기록 수 (since: 시각 글자 이후만)
  list_my_courses(user_id, before_id=None, size=None) → 그 사람의 바당길 [{id, title, place_ids, created_at}] (최근 순 = id 큰 순)
  add_my_course(user_id, title, place_ids) → 저장한 바당길 하나
  delete_my_course(user_id, course_id) → 지웠으면 True, 내 것이 아니거나 없으면 False
  list_saved_places(user_id, before_id=None, size=None) → 그 사람이 찜한 곳 [{id, place_id, created_at}] (최근 순, id 는 커서용 줄 번호)
    (before_id: 커서 — 이 번호보다 작은 것만, size: 몇 개까지. 둘 다 None 이면 전부)
  add_saved_place(user_id, place_id, title) → 찜한 곳 {place_id, created_at}
  delete_saved_place(user_id, place_id) → 찜 풀기 (없어도 그대로)
  get_consent(user_id) / add_consent(user_id, version) → 개인정보 동의 기록
  delete_user_records(user_id) → 그 사람의 trips · chat_usage 기록을 모두 지움
  delete_auth_user(user_id) → Supabase 로그인 계정을 지움 (탈퇴)
  (관리자) admin_list_coast(q, area, kind, hidden, after_id, size) → 숨긴 곳까지 id 순서로, after_id 다음부터 size 개
  (관리자) admin_get_coast(id) / admin_add_coast(row) / admin_update_coast(id, changes) → 한 곳 (없으면 None)

공개 질의(list_coast · get_coast_place · get_coast_places)는 숨긴 곳(hidden)을 뺍니다.
"""

from functools import lru_cache

from supabase import Client, create_client

from config import settings


@lru_cache
def get_client() -> Client:
    """Supabase 연결은 한 번만 만들어 계속 씁니다."""
    if not settings.supabase_url or not settings.supabase_service_role_key:
        raise RuntimeError("api/.env 에 SUPABASE_URL 과 SUPABASE_SERVICE_ROLE_KEY 를 넣어 주세요.")
    return create_client(settings.supabase_url, settings.supabase_service_role_key)


class SupabaseRepo:
    def __init__(self, client: Client):
        self.db = client

    # ---------- 관광지 ----------
    def list_spots(self, page=1, size=20):
        """관광지를 id 순서로 쪽을 나눠 돌려줍니다. → (목록, 전체 개수)"""
        query = self.db.table("spots").select("*", count="exact")
        start = (page - 1) * size
        result = query.order("id").range(start, start + size - 1).execute()
        return result.data, result.count or 0

    def get_spot(self, spot_id: int):
        result = self.db.table("spots").select("*").eq("id", spot_id).limit(1).execute()
        return result.data[0] if result.data else None

    # ---------- 해안·포구 (내 주제) ----------
    # 화면에 꼭 필요한 칸만 고릅니다. (source·updated_at 은 관리용이라 내보내지 않음)
    COAST_COLUMNS = "id,title,kind,area,address,lat,lng,one_liner,tags,image_url,image_credit,image_source_url"

    def list_coast(self, area=None, kind=None, tag=None):
        """해안·포구를 id 순서로 돌려줍니다. 50곳이 안 되어 쪽을 나누지 않습니다."""
        query = self.db.table("coast_places").select(self.COAST_COLUMNS).eq("hidden", False)
        if area:
            query = query.eq("area", area)
        if kind:
            query = query.eq("kind", kind)
        if tag:
            query = query.contains("tags", [tag])   # tags 배열에 이 태그가 들어 있는 곳
        return query.order("id").execute().data

    def get_coast_place(self, place_id: int):
        result = (
            self.db.table("coast_places").select(self.COAST_COLUMNS)
            .eq("id", place_id).eq("hidden", False).limit(1).execute()
        )
        return result.data[0] if result.data else None

    def get_coast_places(self, ids: list[int]):
        return self.db.table("coast_places").select(self.COAST_COLUMNS).in_("id", ids).eq("hidden", False).execute().data

    # ---------- 관리자: 해안·포구 관리 (숨긴 곳까지 봄) ----------
    ADMIN_COLUMNS = COAST_COLUMNS + ",hidden,source,updated_at"

    def admin_list_coast(self, q=None, area=None, kind=None, hidden=None, after_id=None, size=21):
        """커서 페이징: id 가 after_id 보다 큰 곳을 id 순서로 size 개. q 는 이름·주소 일부 (services 가 다듬은 값)"""
        query = self.db.table("coast_places").select(self.ADMIN_COLUMNS)
        if q:
            query = query.or_(f"title.ilike.%{q}%,address.ilike.%{q}%")
        if area:
            query = query.eq("area", area)
        if kind:
            query = query.eq("kind", kind)
        if hidden is not None:
            query = query.eq("hidden", hidden)
        if after_id is not None:
            query = query.gt("id", after_id)
        return query.order("id").limit(size).execute().data

    def admin_get_coast(self, place_id: int):
        result = self.db.table("coast_places").select(self.ADMIN_COLUMNS).eq("id", place_id).limit(1).execute()
        return result.data[0] if result.data else None

    def admin_add_coast(self, row: dict):
        saved = self.db.table("coast_places").insert(row).execute().data[0]
        return self.admin_get_coast(saved["id"])

    def admin_update_coast(self, place_id: int, changes: dict):
        changes = {**changes, "updated_at": "now()"}
        result = self.db.table("coast_places").update(changes).eq("id", place_id).execute()
        return self.admin_get_coast(place_id) if result.data else None

    # ---------- 바당 도우미 사용 기록 (무료 3번 · 속도 제한) ----------
    # user_id 는 언제나 서버가 토큰으로 확인한 값입니다. (서버는 비밀 키로 접속해 RLS 를 건너뛰므로 꼭 조건을 붙임)
    def add_chat_usage(self, user_id: str, key_source: str) -> None:
        self.db.table("chat_usage").insert({"user_id": user_id, "key_source": key_source}).execute()

    def count_chat_usage(self, user_id: str, since: str | None = None, key_source: str | None = None) -> int:
        query = self.db.table("chat_usage").select("id", count="exact", head=True).eq("user_id", user_id)
        if since:
            query = query.gte("created_at", since)
        if key_source:
            query = query.eq("key_source", key_source)
        return query.execute().count or 0


    # ---------- 나만의 바당길 (trips 표, itinerary = {"kind": "badagil", "place_ids": [...]}) ----------
    # 서버는 비밀 키로 RLS 를 건너뛰므로 모든 질의에 user_id 조건을 붙입니다.
    MY_COURSE_KIND = "badagil"

    @staticmethod
    def _to_course(row: dict) -> dict:
        return {"id": row["id"], "title": row["title"], "place_ids": row["itinerary"]["place_ids"], "created_at": row["created_at"]}

    def _page(self, query, before_id, size):
        """커서 페이징: 최근 것(id 큰 것)부터, before_id 보다 작은 것만 size 개. (id 는 넣은 순서대로 커짐)"""
        if before_id is not None:
            query = query.lt("id", before_id)
        query = query.order("id", desc=True)
        return (query.limit(size) if size else query).execute().data

    def list_my_courses(self, user_id: str, before_id=None, size=None):
        query = (
            self.db.table("trips").select("id,title,itinerary,created_at")
            .eq("user_id", user_id).eq("itinerary->>kind", self.MY_COURSE_KIND)
        )
        return [self._to_course(r) for r in self._page(query, before_id, size)]

    def add_my_course(self, user_id: str, title: str, place_ids: list[int]):
        row = {"user_id": user_id, "title": title, "itinerary": {"kind": self.MY_COURSE_KIND, "place_ids": place_ids}}
        return self._to_course(self.db.table("trips").insert(row).execute().data[0])

    def delete_my_course(self, user_id: str, course_id: int) -> bool:
        result = (
            self.db.table("trips").delete()
            .eq("id", course_id).eq("user_id", user_id).eq("itinerary->>kind", self.MY_COURSE_KIND).execute()
        )
        return bool(result.data)

    # ---------- 찜한 곳 (trips 표, itinerary = {"kind": "saved_place", "place_id": 7}) ----------
    SAVED_PLACE_KIND = "saved_place"

    def list_saved_places(self, user_id: str, before_id=None, size=None):
        query = (
            self.db.table("trips").select("id,itinerary,created_at")
            .eq("user_id", user_id).eq("itinerary->>kind", self.SAVED_PLACE_KIND)
        )
        rows = self._page(query, before_id, size)
        return [{"id": r["id"], "place_id": r["itinerary"]["place_id"], "created_at": r["created_at"]} for r in rows]

    def add_saved_place(self, user_id: str, place_id: int, title: str):
        row = {"user_id": user_id, "title": title, "itinerary": {"kind": self.SAVED_PLACE_KIND, "place_id": place_id}}
        saved = self.db.table("trips").insert(row).execute().data[0]
        return {"place_id": place_id, "created_at": saved["created_at"]}

    def delete_saved_place(self, user_id: str, place_id: int) -> None:
        (
            self.db.table("trips").delete()
            .eq("user_id", user_id).eq("itinerary->>kind", self.SAVED_PLACE_KIND)
            .eq("itinerary->>place_id", str(place_id)).execute()
        )


    # ---------- 개인정보 동의 기록 (trips 표, itinerary = {"kind": "consent", "version": "2026-12-04"}) ----------
    CONSENT_KIND = "consent"

    def get_consent(self, user_id: str):
        """가장 최근 동의 기록 {version, agreed_at} (없으면 None)"""
        rows = (
            self.db.table("trips").select("itinerary,created_at")
            .eq("user_id", user_id).eq("itinerary->>kind", self.CONSENT_KIND)
            .order("created_at", desc=True).limit(1).execute().data
        )
        if not rows:
            return None
        return {"version": rows[0]["itinerary"]["version"], "agreed_at": rows[0]["created_at"]}

    def add_consent(self, user_id: str, version: str):
        row = {"user_id": user_id, "title": "개인정보 수집·이용 동의", "itinerary": {"kind": self.CONSENT_KIND, "version": version}}
        saved = self.db.table("trips").insert(row).execute().data[0]
        return {"version": version, "agreed_at": saved["created_at"]}

    # ---------- 계정 삭제 (탈퇴) ----------
    def delete_user_records(self, user_id: str) -> None:
        """표마다 on delete cascade 가 있지만, 로그인 계정을 지우기 전에 user_id 로 직접 지워 둡니다."""
        self.db.table("trips").delete().eq("user_id", user_id).execute()
        self.db.table("chat_usage").delete().eq("user_id", user_id).execute()

    def delete_auth_user(self, user_id: str) -> None:
        self.db.auth.admin.delete_user(user_id)


def get_repo() -> SupabaseRepo:
    return SupabaseRepo(get_client())
