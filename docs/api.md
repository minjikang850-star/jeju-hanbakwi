# API 명세 — 제주 한 바퀴

웹(Next.js)과 앱(Flutter)이 함께 쓰는 약속입니다. 서버(FastAPI)는 이 문서대로 응답합니다.

- 로컬 주소: `http://localhost:8000` (안드로이드 에뮬레이터에서는 `http://10.0.2.2:8000`)
- 직접 눌러 보기: `http://localhost:8000/docs`
- 모든 응답은 JSON, 오류는 `{ "detail": "설명" }`
- 로그인이 필요한 주소는 `Authorization: Bearer <Supabase 액세스 토큰>` 헤더가 있어야 하고, 없거나 틀리면 `401`

## 자료 모양

### Spot (관광지)

```json
{
  "id": 1,
  "title": "성산일출봉",
  "category": "관광지",
  "area": "동부",
  "address": "제주특별자치도 서귀포시 성산읍 일출로 284-12",
  "lat": 33.4581,
  "lng": 126.9426,
  "image_url": null,
  "image_credit": null,
  "image_source_url": null,
  "overview": "긴 소개 글",
  "one_liner": "한 줄 소개",
  "theme_tags": ["오름", "바다", "사진"],
  "indoor": false
}
```

- `image_url` 은 `null` 일 수 있습니다(화면은 대체 그림을 보여 줍니다). 값이 있으면 항상 `http` 로 시작하는 완성된 주소입니다. 우리 서버에 있는 사진은 요청이 들어온 서버 주소가 앞에 붙어 옵니다(예: `http://localhost:8000/photos/S001.jpg`, 에뮬레이터에서는 `http://10.0.2.2:8000/photos/S001.jpg`).
- `image_credit` 은 사진의 저작자와 라이선스입니다(예: `"홍길동 · CC BY-SA 4.0"`). 값이 있으면 **상세 화면의 사진 아래에 반드시 보여 줍니다.** `image_source_url` 이 있으면 그 글자를 원본 쪽으로 가는 링크로 만듭니다. 둘 다 `null` 일 수 있습니다.
- `category`: 관광지 · 문화시설 · 축제 · 레포츠 · 쇼핑 · 음식점
- `area`: 제주시 · 서귀포시 · 동부 · 서부

### Itinerary (일정)

```json
[
  {
    "day": 1,
    "date": "2026-12-01",
    "weather": "비",
    "items": [
      { "time": "오전", "spot_id": 12, "title": "아쿠아플라넷 제주", "reason": "비가 와도 즐길 수 있는 실내 코스" }
    ]
  }
]
```

- `time`: 오전 · 점심 · 오후 · 저녁
- `date`, `weather` 는 `null` 일 수 있습니다.

## 주소 목록

| 방법 | 주소 | 로그인 | 설명 |
|---|---|---|---|
| GET | `/health` | - | `{ "status": "ok" }` |
| GET | `/status` | - | 무엇이 연결됐는지 (운영 확인용) |
| GET | `/meta` | - | 화면에서 쓰는 선택지 |
| GET | `/spots` | - | 관광지 목록 |
| GET | `/spots/{id}` | - | 관광지 한 곳 (없으면 404) |
| GET | `/coast/meta` | - | 해안·포구 선택지(종류·권역) |
| GET | `/coast` | - | 해안·포구 목록 (권역·종류·태그로 거르기) |
| GET | `/coast/sun` | - | 제주의 그날 일출·일몰 시각 (한국천문연구원) |
| GET | `/coast/route` | - | 코스의 실제 도로 거리·시간과 경로 선 (`?ids=12,9,41`) |
| GET | `/coast/{id}` | - | 해안·포구 한 곳 (없으면 404) |
| GET | `/coast/{id}/info` | - | 여행 정보: 운영시간·쉬는 날·입장료·주차·화장실·반려동물·유모차·휠체어 (한국관광공사) |
| GET | `/weather` | - | 제주시·서귀포시 오늘부터 4일 날씨 |
| POST | `/agent/plan` | - | AI 일정 짜기 |
| GET | `/me` | 필요 | 로그인한 사용자 |
| GET | `/me/favorites` | 필요 | 찜한 관광지 목록 |
| POST | `/me/favorites` | 필요 | 찜 추가 |
| DELETE | `/me/favorites/{spot_id}` | 필요 | 찜 삭제 |
| GET | `/me/trips` | 필요 | 저장한 일정 목록 |
| POST | `/me/trips` | 필요 | 일정 저장 |
| DELETE | `/me/trips/{id}` | 필요 | 일정 삭제 |

### GET /status

배포한 뒤 문제가 생기면 가장 먼저 여는 주소입니다. 키 값은 나오지 않고 "있다/없다"만 나옵니다.

```json
{ "database": "ok", "spots": 68, "ai": "ai", "login": "on", "photos": 55 }
```

- `database`: `ok` 또는 `error`(DB 주소·키가 틀렸거나 테이블이 없음). `error` 면 `spots` 는 `null`.
- `spots`: 관광지 수. `0` 이면 데이터를 아직 넣지 않은 것.
- `ai`: `ai`(AI 키가 있어 AI 로 일정을 짬) 또는 `rule`(키가 없어 규칙으로만 짬).
- `login`: `on` 또는 `off`(Supabase 설정이 비어 있음).
- `photos`: 서버에 들어 있는 사진 수.

### GET /meta

```json
{
  "themes": ["바다", "오름", "숲", "폭포", "박물관", "체험", "카페", "시장", "역사", "아이와", "사진", "드라이브"],
  "areas": ["제주시", "서귀포시", "동부", "서부"],
  "categories": ["관광지", "문화시설", "축제", "레포츠", "쇼핑", "음식점"]
}
```

### GET /spots

쿼리(모두 선택):

| 이름 | 예 | 뜻 |
|---|---|---|
| `q` | `폭포` | 이름·한 줄 소개에서 찾기 |
| `theme` | `바다` | 테마 태그 하나 |
| `area` | `동부` | 지역 |
| `category` | `관광지` | 분류 |
| `indoor` | `true` / `false` | 실내 / 실외 |
| `page` | `1` | 쪽 번호(1부터) |
| `size` | `20` | 한 쪽 개수(1~50, 기본 20) |

응답:

```json
{ "items": [ Spot, ... ], "total": 42, "page": 1, "size": 20 }
```

### GET /coast/meta

```json
{ "kinds": ["해변", "해안 명소", "포구", "맛집"], "areas": ["제주시", "동부", "서귀포시", "서부"] }
```

### GET /coast

쿼리(모두 선택, 함께 쓰면 모두 만족하는 곳만):

| 이름 | 예 | 뜻 |
|---|---|---|
| `area` | `동부` | 권역. 위 네 값 밖이면 `422` |
| `kind` | `포구` | 종류. 위 네 값 밖이면 `422` |
| `tag` | `노을` | 해시태그 하나 (1~20자) |

응답 (50곳이 안 되어 쪽을 나누지 않고 id 순서로 모두 줍니다. 맞는 곳이 없으면 `items` 가 빈 목록):

```json
{ "items": [ CoastPlace, ... ], "total": 47 }
```

### GET /coast/{id}/info

장소 한 곳의 여행 정보를 **한국관광공사 관광정보(TourAPI)** 공식 값으로 돌려줍니다.
국문 관광정보(`detailCommon2` · `detailIntro2`)와 무장애 여행정보(`detailWithTour2`)를 합칩니다.
어떤 장소가 TourAPI 의 어느 곳(contentid)인지는 `api/services/tour_info.py` 의 `TOUR_PLACES` 표에 있습니다.

```json
{
  "place_id": 7,
  "status": "official",
  "official_title": "성산일출봉 [유네스코 세계자연유산]",
  "fields": {
    "contact": "064-783-0959",
    "hours": "[11월~2월] 06:00~18:00 …",
    "closed": "매월 첫째 주 월요일 …",
    "fee": null,
    "parking": "가능 · 장애인 전용 주차구역 8대 …",
    "restroom": "장애인 화장실 있음",
    "pet": null,
    "stroller": null,
    "wheelchair": "대여가능(1대/관리사무소)",
    "access": null,
    "transit": "대중교통 이용가능 : 성산일출봉입구[서] 정류장 …",
    "family": "수유실 있음 · 기저귀교환대 있음"
  },
  "source": "한국관광공사 관광정보(TourAPI)",
  "updated": "2026-11-24"
}
```

- `status`: `official`(공식 정보 있음) · `shops`(가게가 모인 거리라 가게마다 다름 — `fields` 는 모두 `null`) · `none`(공식 관광정보에 없는 곳).
- `fields` 의 값은 공식 글을 그대로(태그만 지움) 담고, 공식 자료에 없으면 `null` — 화면은 "정보 없음" 으로 보여 주고 지어내지 않습니다.
- 공공데이터포털 인증키가 필요합니다: `KASI_API_KEY` 와 같은 키(계정 키)로, "한국관광공사_국문 관광정보 서비스_GW" · "한국관광공사_무장애 여행 정보" 활용신청이 되어 있어야 합니다. 키가 없거나 응답이 이상하면 `503`, 없는 장소는 `404`.
- 같은 장소는 서버가 기억해 두었다가 다시 묻지 않습니다.

### GET /coast/sun

제주의 일출·일몰 시각을 **한국천문연구원(KASI)** 공식 값으로 돌려줍니다. (공공데이터포털 "한국천문연구원_출몰시각 정보" 의 `getAreaRiseSetInfo`, 지역 `제주`)

쿼리:

| 이름 | 예 | 뜻 |
|---|---|---|
| `date` | `2026-12-01` | 날짜 (선택, 없으면 한국 날짜로 오늘). 모양이 틀리면 `422` |

응답:

```json
{
  "date": "2026-12-01",
  "location": "제주",
  "sunrise": "07:24",
  "sunset": "17:25",
  "source": "한국천문연구원",
  "source_url": "https://astro.kasi.re.kr/life/pageView/9"
}
```

- 지역 `제주` 기준 값입니다. 섬의 동쪽 끝(성산)과 서쪽 끝(수월봉)은 몇 분 다를 수 있어, 정확한 장소 값은 `source_url` 의 일출일몰시각계산에서 확인합니다.
- 공공데이터포털 인증키가 필요합니다: `api/.env` 의 `KASI_API_KEY` (**Decoding** 인증키, 비밀 값). 키가 없거나 응답이 이상하면 `503` — 화면은 시각 대신 공식 사이트 링크를 보여 줍니다.
- 같은 날짜는 서버가 기억해 두었다가 다시 묻지 않습니다.

### GET /coast/route

코스 순서대로 장소 번호를 주면, **실제 도로**를 따라 차로 가는 거리·시간과 지도에 그릴 경로 선을 돌려줍니다.
좌표는 화면이 보내지 않고 서버가 DB 에서 꺼내 씁니다. (아무 좌표나 넣어 남의 길찾기에 쓰지 못하게)

쿼리:

| 이름 | 예 | 뜻 |
|---|---|---|
| `ids` | `12,9,41` | 들르는 순서대로 장소 번호 2~10개 (쉼표로 구분). 모양이 틀리면 `422` |

응답:

```json
{
  "source": "osrm",
  "legs": [ { "from_id": 12, "to_id": 9, "km": 24.5, "minutes": 28 } ],
  "path": [ [33.4, 126.3], [33.39, 126.31] ],
  "total_km": 24.5,
  "total_minutes": 28
}
```

- `legs`: 앞 장소 → 다음 장소 한 구간씩 (장소 수 - 1 개). `km` 는 소수 첫째 자리, `minutes` 는 올림한 분.
- `path`: 지도에 그릴 도로 선 `[위도, 경도]` 목록 (간단히 줄인 선).
- 시간은 도로 길이와 제한 속도로 어림한 값이고 **막히는 길·신호·주차는 넣지 않은** 값입니다.
- 없는 장소 번호가 섞이면 `404`, 도로 경로 서비스가 응답하지 않으면 `503` — 화면은 이때 직선거리 어림값으로 보여 줍니다.
- 길 계산은 OSRM(OpenStreetMap 도로 자료) 서버에 묻습니다. 주소는 `api/.env` 의 `OSRM_URL` (기본값: 공개 시험 서버 `https://router.project-osrm.org` — 학습용으로만 쓰고, 운영하려면 직접 띄운 서버나 유료 길찾기 API 로 바꿉니다). 같은 순서는 서버가 기억해 두었다가 다시 묻지 않습니다.

### GET /weather

```json
{
  "rainy_today": true,
  "message": "오늘 제주는 비 소식이 있어요. 실내 코스를 추천해요.",
  "areas": [
    {
      "area": "제주시",
      "days": [
        { "date": "2026-12-01", "label": "비", "icon": "rain", "temp_min": 8.1, "temp_max": 12.4, "rain_prob": 80 }
      ]
    },
    { "area": "서귀포시", "days": [ ... ] }
  ]
}
```

- `icon`: `sun` · `cloud` · `rain` · `snow` · `fog`
- `days` 는 오늘부터 4일. 날씨 서비스가 응답하지 않으면 `503`.

### POST /agent/plan

요청:

```json
{ "message": "부모님과 2박 3일, 많이 걷지 않는 코스", "days": 2, "companions": "부모님", "start_date": "2026-12-01" }
```

- `message` 필수(1~500자). `days` 1~3(기본 2). `companions`, `start_date` 는 선택.

응답:

```json
{
  "mode": "ai",
  "answer": "짧은 설명 글",
  "itinerary": [ ... Itinerary ... ],
  "sources": [ Spot, ... ]
}
```

- `mode`: `ai`(AI 가 짠 일정) 또는 `rule`(AI 를 쓸 수 없을 때 규칙으로 짠 일정). 화면은 `rule` 일 때 "간단 추천" 표시를 붙입니다.
- `sources` 는 일정에 나온 관광지입니다. 일정의 `spot_id` 는 항상 `sources` 안에 있습니다.
- 하루 안의 항목은 오전 → 점심 → 오후 → 저녁 순으로 옵니다.
- 글에서 말한 관광지는 먼저 넣습니다(규칙 방식은 하루 3곳까지). 다 넣지 못하면 `answer` 에 넣지 못한 곳을 적어 줍니다.

### GET /me

```json
{ "id": "사용자 UUID", "email": "user@example.com" }
```

### 찜

- `GET /me/favorites` → `[ Spot, ... ]` (최근에 찜한 순)
- `POST /me/favorites` 요청 `{ "spot_id": 12 }` → `201` `{ "spot_id": 12 }` (이미 찜했어도 201, 없는 관광지면 404)
- `DELETE /me/favorites/12` → `204` (본문 없음)

### 저장한 일정

- `GET /me/trips` → `[ { "id": 3, "title": "부모님과 제주", "itinerary": [ ... ], "created_at": "2026-12-01T03:00:00+00:00" } ]`
- `POST /me/trips` 요청 `{ "title": "부모님과 제주", "itinerary": [ ... ] }` → `201` 저장된 일정
- `DELETE /me/trips/3` → `204` (내 일정이 아니면 404)
