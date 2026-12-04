"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

from typing import Literal

from pydantic import BaseModel, Field, field_validator


class Spot(BaseModel):
    id: int
    title: str
    category: str
    area: str
    address: str = ""
    lat: float | None = None
    lng: float | None = None
    image_url: str | None = None
    image_credit: str | None = None       # 사진 출처 표시 (저작자 · 라이선스)
    image_source_url: str | None = None   # 사진 원본 설명 쪽 주소
    overview: str = ""
    one_liner: str = ""
    theme_tags: list[str] = []
    indoor: bool = False


class SpotList(BaseModel):
    items: list[Spot]
    total: int
    page: int
    size: int


class Meta(BaseModel):
    themes: list[str]
    areas: list[str]
    categories: list[str]


class CoastPlace(BaseModel):
    """해안·포구 한 곳. 사진이 없으면 image_* 가 null 이고 화면이 대체 그림을 그립니다."""

    id: int
    title: str
    kind: str          # 해변 · 해안 명소 · 포구 · 맛집
    area: str          # 제주시 · 동부 · 서귀포시 · 서부
    address: str = ""
    lat: float | None = None
    lng: float | None = None
    one_liner: str = ""
    tags: list[str] = []
    image_url: str | None = None
    image_credit: str | None = None       # 사진 출처 표시 (저작자 · 라이선스)
    image_source_url: str | None = None   # 사진 원본 설명 쪽 주소


class CoastList(BaseModel):
    items: list[CoastPlace]
    total: int


class TravelFields(BaseModel):
    """공식 글 그대로(없으면 None). docs/api.md 의 GET /coast/{id}/info"""
    contact: str | None = None      # 문의
    hours: str | None = None        # 운영시간
    closed: str | None = None       # 쉬는 날
    fee: str | None = None          # 입장료·이용료
    parking: str | None = None      # 주차 (장애인 주차 포함)
    restroom: str | None = None     # 화장실
    pet: str | None = None          # 반려동물 동반
    stroller: str | None = None     # 유모차
    wheelchair: str | None = None   # 휠체어
    access: str | None = None       # 길·출입구 (경사로·턱)
    transit: str | None = None      # 대중교통
    family: str | None = None       # 수유실·유아 편의


class TravelInfo(BaseModel):
    place_id: int
    status: str                     # official · shops · none
    official_title: str | None
    fields: TravelFields
    source: str
    updated: str | None             # 공식 정보 수정일 "2026-11-24"


class User(BaseModel):
    """로그인한 사람. id 는 Supabase 가 토큰으로 확인해 준 값만 씁니다."""
    id: str
    email: str | None = None


class MyCourseIn(BaseModel):
    """docs/api.md 의 POST /me/courses 요청. 장소 번호는 들르는 순서대로."""
    title: str = Field(min_length=1, max_length=40)
    place_ids: list[int] = Field(min_length=1, max_length=10)

    @field_validator("title")
    @classmethod
    def strip_title(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("제목을 적어 주세요.")
        return value

    @field_validator("place_ids")
    @classmethod
    def no_repeat(cls, value: list[int]) -> list[int]:
        if len(set(value)) != len(value):
            raise ValueError("같은 장소를 두 번 넣을 수 없어요.")
        return value


class MyCourse(BaseModel):
    id: int
    title: str
    place_ids: list[int]
    created_at: str


class MyCourseList(BaseModel):
    items: list[MyCourse]


class SavedPlace(BaseModel):
    """docs/api.md 의 /me/saved-places 한 곳 (찜한 장소)"""
    place_id: int
    created_at: str


class SavedPlaceList(BaseModel):
    items: list[SavedPlace]


class ConsentState(BaseModel):
    """docs/api.md 의 GET · PUT /me/consent"""
    current: str              # 지금 동의서 버전
    version: str | None       # 내가 마지막으로 동의한 버전 (없으면 None)
    agreed_at: str | None


class ConsentRequest(BaseModel):
    version: str = Field(min_length=1, max_length=20)


class ChatQuota(BaseModel):
    """docs/api.md 의 GET /coast/chat/quota"""
    free_limit: int
    free_used: int
    free_left: int
    per_minute: int
    per_day: int
    today_used: int


class KeyCheck(BaseModel):
    """POST /coast/chat/key-check 응답. 키 값은 담지 않습니다."""
    ok: bool
    message: str


class ChatTurn(BaseModel):
    role: Literal["user", "model"]
    text: str = Field(min_length=1, max_length=2000)


class ChatRequest(BaseModel):
    """docs/api.md 의 POST /coast/chat"""
    message: str = Field(min_length=1, max_length=500)
    history: list[ChatTurn] = Field(default=[], max_length=12)


class ChatPlace(BaseModel):
    id: int
    title: str
    kind: str
    area: str


class ChatLink(BaseModel):
    label: str
    url: str


class ChatReply(BaseModel):
    reply: str
    places: list[ChatPlace]
    is_course: bool
    sources: list[str]
    links: list[ChatLink] = []   # 바뀌는 정보를 확인할 공식 링크 (서버가 정함)


class SunTimes(BaseModel):
    date: str           # "2026-12-01"
    location: str       # "제주" (한국천문연구원 지역 이름)
    sunrise: str        # "07:24"
    sunset: str         # "17:25"
    source: str
    source_url: str


class RouteLeg(BaseModel):
    from_id: int
    to_id: int
    km: float          # 도로 거리 (소수 첫째 자리)
    minutes: int       # 고른 이동수단으로 가는 시간 (올림한 분)


class CoastRoute(BaseModel):
    source: str                 # 어디서 계산했나 ("osrm")
    mode: str                   # 이동수단 car · transit · walk
    legs: list[RouteLeg]
    path: list[list[float]]     # 지도에 그릴 도로 선 [[위도, 경도], ...]
    total_km: float
    total_minutes: int
