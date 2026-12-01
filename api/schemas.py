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
