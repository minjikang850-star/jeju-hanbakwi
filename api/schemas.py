"""주고받는 자료의 모양. docs/api.md 와 같아야 합니다."""

from pydantic import BaseModel, Field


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
    minutes: int       # 차로 가는 시간 (올림한 분, 막힘·신호·주차 제외)


class CoastRoute(BaseModel):
    source: str                 # 어디서 계산했나 ("osrm")
    legs: list[RouteLeg]
    path: list[list[float]]     # 지도에 그릴 도로 선 [[위도, 경도], ...]
    total_km: float
    total_minutes: int
