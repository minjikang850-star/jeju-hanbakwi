# API 명세 — 제주 한 바퀴

웹(Next.js)과 앱(Flutter)이 함께 쓰는 약속입니다. 서버(FastAPI)는 이 문서대로 응답합니다.

- 로컬 주소: `http://localhost:8000` (안드로이드 에뮬레이터에서는 `http://10.0.2.2:8000`)
- 직접 눌러 보기: `http://localhost:8000/docs` (개발에서만 — 운영(Vercel)에서는 `/docs` · `/openapi.json` 을 끕니다. 켜려면 환경변수 `SHOW_DOCS=1`)
- 모든 응답은 JSON, 오류는 `{ "detail": "설명" }`
- 로그인이 필요한 주소는 `Authorization: Bearer <Supabase 액세스 토큰>` 헤더가 있어야 하고, 없거나 틀리면 `401`
- 번호 칸(`/coast/{id}`, `/me/courses/{id}` 등)은 1 ~ 2147483647 만 받습니다. 벗어나면 `422`
- DB(Supabase)가 오류로 답하거나 닿지 않으면 `503` + `{ "detail": "자료를 지금 가져올 수 없습니다." }` (예전에는 500)
- 너무 자주 부르면 `429` + `Retry-After`(초). 정한 주소: `/coast/route` 같은 곳에서 1분 30번, `/coast/chat/key-check` 한 사람 1분 5번 (서버 한 대 안에서 세는 간단한 제한)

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
| GET | `/coast/sea` | - | 지금 바다 상태: 권역별 파도 높이 · 수온(기상청 관측) · 물때(Open-Meteo 추정) |
| GET | `/coast/today` | - | 오늘의 바당 추천: 지금 시각 · 계절 · 날씨 · 일출·일몰로 고른 주제와 장소 6곳 |
| GET | `/coast/route` | - | 코스의 실제 도로 거리·시간과 경로 선 (`?ids=12,9,41&mode=car`) |
| GET | `/coast/{id}` | - | 해안·포구 한 곳 (없으면 404) |
| GET | `/coast/{id}/info` | - | 여행 정보: 운영시간·쉬는 날·입장료·주차·화장실·샤워장·반려동물·유모차·휠체어 (한국관광공사) |
| GET | `/me/courses` | 필요 | 내가 만든 바당길(코스) 목록 |
| POST | `/me/courses` | 필요 | 바당길 저장 (장소 번호 순서대로 1~10곳) |
| DELETE | `/me/courses/{id}` | 필요 | 바당길 삭제 |
| GET | `/me/saved-places` | 필요 | 찜한 해안·포구·맛집 목록 |
| PUT | `/me/saved-places/{place_id}` | 필요 | 찜하기 (이미 찜했으면 그대로) |
| DELETE | `/me/saved-places/{place_id}` | 필요 | 찜 풀기 |
| GET | `/me/consent` | 필요 | 내가 동의한 개인정보 수집·이용 동의서 버전 |
| PUT | `/me/consent` | 필요 | 동의 기록 남기기 (`{"version": "2026-12-04"}`) |
| DELETE | `/me` | 필요 | 계정 삭제 (탈퇴): 내 기록과 로그인 계정을 모두 지움 |
| GET | `/admin/check` | 관리자 | 관리자인지 (204 / 403) — 화면이 관리자 메뉴를 보일지 정할 때 |
| GET | `/admin/places` | 관리자 | 해안·포구 목록 · 검색 (숨긴 곳 포함, 커서 페이징) |
| GET | `/admin/places/{id}` | 관리자 | 해안·포구 한 곳 (숨긴 곳 포함) |
| POST | `/admin/places` | 관리자 | 해안·포구 추가 |
| PATCH | `/admin/places/{id}` | 관리자 | 해안·포구 고치기 (보낸 칸만, `hidden: false` 면 되살리기) |
| DELETE | `/admin/places/{id}` | 관리자 | 해안·포구 숨기기 (진짜로 지우지 않음) |
| POST | `/coast/chat` | 필요 | 바당 도우미 챗봇: 바다 추천·공식 정보·일출·일몰·짧은 코스 (Gemini). 무료 3번, 그 뒤엔 내 키 |
| GET | `/coast/chat/quota` | 필요 | 바당 도우미 무료 남은 횟수 · 속도 제한 |
| POST | `/coast/chat/key-check` | 필요 | 내 Gemini 키를 쓸 수 있는지 확인 (저장하지 않음) |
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

### GET /coast/today

메인 배너 아래 **오늘의 바당 추천**. 서버가 지금 한국 시각 · 계절 · 제주 날씨(Open-Meteo, 키 없음, 10분 기억) · 일출·일몰(한국천문연구원)을 보고 주제 하나를 고릅니다.
날씨나 일출·일몰을 못 받으면 그 값 없이(일출·일몰은 달별 어림 시각으로) 추천합니다. 그래서 이 주소는 바깥 서비스가 꺼져도 `200` 입니다.

```json
{
  "date": "2026-12-07", "season": "겨울", "time_label": "낮",
  "situation": "지금 제주 · 겨울 낮 · 흐림 12℃ · 바람 6m/s · 파도 1.0~1.4m",
  "weather": { "summary": "흐림", "temp": 12, "wind": 6.2, "rain": false, "source": "Open-Meteo", "source_url": "https://open-meteo.com/" },
  "wave": { "min_m": 1.0, "max_m": 1.4, "level": "moderate" },
  "theme": { "key": "scenic", "title": "겨울 바다 절경 드라이브", "reason": "겨울 바다는 물빛이 더 짙어요. …", "tag": "지질·풍경" },
  "places": [ { "id": 7, "title": "성산일출봉", "...": "CoastPlace 모양" } ],
  "sources": ["바당올레 장소 데이터", "날씨: Open-Meteo", "일출·일몰: 한국천문연구원", "파도: 기상청 해수욕장 관측"]
}
```

- `wave`: 섬 둘레 파도 높이(권역 4곳의 가장 낮은 · 높은 값, m)와 가장 높은 곳의 단계(`GET /coast/sea` 의 `wave_level` 과 같음). `GET /coast/sea` 와 같은 값(30분 기억)이고, 못 받으면 `null`.
- `weather` 는 못 받으면 `null`. `places` 는 최대 6곳(태그가 맞는 곳이 없으면 빈 목록), 숨긴 곳은 빠짐.
- 주제(위에서부터 먼저 맞는 것): 비 · 눈 또는 바람 10m/s 이상 → `shelter` / 일몰 40분 뒤 ~ 일출 1시간 전 → `night` / 일출 1시간 전 ~ 1시간 반 뒤 → `sunrise` / 일몰 2시간 반 전부터 → `sunset` / 낮: 여름(6~9월, 23℃ 이상) `swim`, 봄 `boat`, 가을 · 쌀쌀한 여름 `walk`, 겨울 `scenic`
- 같은 날 같은 주제면 같은 곳이 나오고, 날마다 시작점을 돌려 다른 곳이 먼저 나옵니다.
- `theme.tag` 는 화면의 "더 보기"가 메인 목록을 거를 해시태그입니다.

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
    "shower": null,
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

- `source`: 값을 가져온 곳. 대부분 `"한국관광공사 관광정보(TourAPI)"` 이고, TourAPI 에 없는 맛집 7곳은 카카오맵 장소 정보에서 옮겨 적은 값이라 `"카카오맵 장소 정보 (2026-12-04 확인)"` 입니다 (`tour_info.py` 의 `KAKAO_PLACES`). 화면은 이 값을 그대로 출처로 보여 줍니다.
- 맛집 76곳의 `hours` · `closed` 는 TourAPI 글 대신 `api/services/food_hours.py` 의 표 값입니다 (카카오맵 요일별 영업시간을 보고 한 모양으로 옮겨 적음). `hours` 모양은 `"09:30~20:30 (마지막 주문 20:00)"` — 마지막 주문 시각을 모르면 괄호를 빼고, 요일마다 다르면 `"화~금 10:00~19:00 · 토·일 10:00~18:00"`. `closed` 는 정기 휴무(없으면 `"매일 영업"`). 이때 `source` 끝에 `" · 운영시간·쉬는 날: 카카오맵 (2026-12-04 확인)"` 이 붙습니다.
- `shower`(샤워장)는 TourAPI 에 없는 항목이라 비짓제주 공식 페이지에 샤워장 · 샤워실이 적힌 해수욕장(김녕 · 중문색달 · 이호테우 · 금능)만 `tour_info.py` 의 `SHOWERS` 표에서 넣습니다. 그 밖의 곳은 `null`(없다는 뜻이 아니라 확인 못 함). 넣은 곳은 `source` 끝에 `" · 샤워장: 비짓제주 (2026-12-07 확인)"` 이 붙습니다.
- 기본 정보 표(웹·앱)는 `access`(길·출입구) · `transit`(대중교통)을 보여 주지 않습니다. 응답에는 그대로 있습니다(바당 도우미가 공식 정보를 답할 때 씀).
- `status`: `official`(정보 있음) · `shops`(가게가 모인 거리라 가게마다 다름 — `fields` 는 모두 `null`) · `none`(공식 관광정보에 없는 곳).
- `fields` 의 값은 공식 글을 그대로(태그만 지움) 담고, 공식 자료에 없으면 `null` — 화면은 "정보 없음" 으로 보여 주고 지어내지 않습니다.
- 공공데이터포털 인증키가 필요합니다: `KASI_API_KEY` 와 같은 키(계정 키)로, "한국관광공사_국문 관광정보 서비스_GW" · "한국관광공사_무장애 여행 정보" 활용신청이 되어 있어야 합니다. 키가 없거나 응답이 이상하면 `503`, 없는 장소는 `404`.
- 같은 장소는 서버가 기억해 두었다가 다시 묻지 않습니다.

### 나만의 바당길 (GET · POST /me/courses, DELETE /me/courses/{id})

"나만의 바당길 만들기" 화면에서 사용자가 지도로 고른 장소를 들르는 순서대로 저장합니다. **로그인 필요** (`Authorization: Bearer <Supabase 로그인 토큰>`, 없거나 틀리면 `401`).
저장은 기존 `trips` 표에 `itinerary = {"kind": "badagil", "place_ids": [...]}` 로 합니다. (새 표를 만들지 않음, 사용자 ID 는 토큰으로 확인한 값만 씀)

- `GET /me/courses?cursor=&size=20` → 최근에 저장한 순, **커서 페이징**(아래 관리자 절의 규칙과 같음: `size` 기본 20 · 1~50, 응답 `next_cursor` 가 `null` 이면 끝)
  ```json
  { "items": [ { "id": 3, "title": "동쪽 바다 하루", "place_ids": [1, 7, 78], "created_at": "2026-12-04T03:00:00+00:00" } ], "next_cursor": null }
  ```
- `POST /me/courses` 요청 `{ "title": "동쪽 바다 하루", "place_ids": [1, 7, 78] }` → `201` 저장된 바당길 (모양은 위 items 하나)
  - `title`: 1~40자 (앞뒤 빈칸은 지움). `place_ids`: 1~10개, 같은 번호 두 번 안 됨 → 어기면 `422`.
  - 없는 장소 번호가 있으면 `404`. 한 사람이 30개까지 — 넘으면 `400` + `detail.code = "too_many"`.
- `DELETE /me/courses/3` → `204` (내 바당길이 아니면 `404`)

이동 거리·시간은 저장하지 않습니다. 화면이 `GET /coast/route?ids=…` 로 그때그때 묻습니다(못 받으면 직선 어림).
**공유**는 서버를 거치지 않고 링크로 합니다: 웹 `/coast/my?ids=1,7,78&title=동쪽%20바다%20하루` — 누구나 열면 같은 코스가 보입니다(로그인 없이).

### 찜한 곳 (GET /me/saved-places, PUT · DELETE /me/saved-places/{place_id})

장소 기본 정보의 하트(♥)로 마음에 드는 곳을 찜합니다. 찜한 곳은 "나만의 바당길 만들기" 지도에 하트로 보입니다. **로그인 필요** (없거나 틀리면 `401`).
저장은 나만의 바당길처럼 기존 `trips` 표에 `itinerary = {"kind": "saved_place", "place_id": 7}` 로 합니다. (예전 `favorites` 표는 관광지(spots) 용이라 해안·포구 번호를 넣을 수 없음)

- `GET /me/saved-places?cursor=&size=50` → 최근에 찜한 순, **커서 페이징**(`next_cursor` 는 줄 번호라 장소 번호와 다름). 하트를 그리려면 화면은 `next_cursor` 가 `null` 이 될 때까지 이어 받습니다(찜은 200곳까지라 50개씩 4번이면 끝)
  ```json
  { "items": [ { "place_id": 7, "created_at": "2026-12-04T03:00:00+00:00" } ], "next_cursor": null }
  ```
- `PUT /me/saved-places/7` → `200` 찜한 곳 하나 (모양은 위 items 하나). 이미 찜했으면 그 값을 그대로 돌려줌.
  - 없는 장소면 `404`. 한 사람이 200곳까지 — 넘으면 `400` + `detail.code = "too_many"`.
- `DELETE /me/saved-places/7` → `204` (찜하지 않은 곳이어도 `204`)

### 개인정보 수집·이용 동의 (GET · PUT /me/consent)

구글로 처음 로그인(가입)하기 전에 화면이 동의를 받고, 로그인한 뒤 이 주소로 **언제 어느 버전에 동의했는지** 서버에 남깁니다. 내용과 절차는 [privacy.md](privacy.md). **로그인 필요** (없거나 틀리면 `401`).
저장은 찜처럼 기존 `trips` 표에 `itinerary = {"kind": "consent", "version": "2026-12-04"}` 로 합니다. (새 표를 만들지 않으려고)

- `GET /me/consent` →
  ```json
  { "current": "2026-12-04", "version": "2026-12-04", "agreed_at": "2026-12-04T06:00:00+00:00" }
  ```
  - `current`: 지금 동의서 버전. `version`·`agreed_at`: 내가 마지막으로 동의한 것 (없으면 `null`).
  - 화면은 `version != current` 이면 동의 창을 다시 띄웁니다. (예: 동의 절차가 생기기 전에 가입한 사람, 동의서가 바뀐 경우)
- `PUT /me/consent` 본문 `{ "version": "2026-12-04" }` → `200` 위와 같은 모양.
  - 지금 버전이 아니면 `400` + `detail.code = "old_version"` (화면이 옛 동의서를 보여 준 것이라 다시 받아야 함).
  - 같은 버전에 다시 동의해도 새로 쌓지 않고 처음 기록을 돌려줍니다.
- 동의서 버전은 서버 `services/consent.py` 의 `CONSENT_VERSION` 과 웹 `brand.ts` · 앱 `brand.dart` 의 값이 같아야 합니다. 동의서 글을 바꾸면 세 곳을 함께 올립니다.

### 계정 삭제 (DELETE /me)

스토어 정책(구글 플레이 · 앱 스토어)에 따라 **앱과 웹 안에서 직접 탈퇴**할 수 있게 하는 주소입니다. **로그인 필요** (없거나 틀리면 `401`).

- `DELETE /me` → `204` (본문 없음)
  - 먼저 내 기록을 지웁니다: `trips` 표의 내 것(바당길 · 찜 · 동의 기록)과 `chat_usage` 표의 내 것.
  - 그다음 Supabase 의 로그인 계정(`auth.users`)을 지웁니다. 같은 구글 계정으로 다시 로그인하면 새 사람으로 가입됩니다(동의부터 다시).
  - 되돌릴 수 없습니다. 화면은 지우기 전에 한 번 더 묻고, 지운 뒤에는 로그아웃합니다.
  - 지우다 DB 가 실패하면 `502` + `detail.code = "delete_failed"` (다시 시도하면 남은 것을 마저 지움).
- 지우는 대상은 서버가 토큰으로 확인한 `user.id` 하나뿐입니다. 본문이나 주소로 다른 사람 ID 를 받지 않습니다.

### 관리자: 해안·포구 관리 (/admin)

관리자는 서버 환경변수 `ADMIN_EMAILS`(쉼표로 구분)에 적힌 이메일로 구글 로그인한 사람입니다. 서버가 토큰으로 확인한 이메일만 봅니다.
로그인하지 않았으면 `401`, 관리자가 아니면 `403`. 화면에서 메뉴를 숨기는 것은 편의일 뿐이고 막는 일은 서버가 합니다.

**커서 페이징** (목록 주소 공통)
- 요청: `cursor`(앞 응답의 `next_cursor`, 처음에는 안 보냄) · `size`(기본 20, 1~50)
- 응답: `{ "items": [...], "next_cursor": 20 }` — `next_cursor` 가 `null` 이면 끝. 쪽 번호(page)와 전체 개수는 없습니다.
- 서버는 `size + 1` 개를 가져와 하나 더 있으면 다음이 있다고 봅니다. "마지막으로 본 번호" 다음부터 읽으므로 그 사이에 장소가 더해지거나 숨겨져도 겹치거나 건너뛰지 않습니다.

- `GET /admin/places?q=해수욕장&area=동부&kind=해변&hidden=false&cursor=20&size=20` → `200`
  - `q`: 이름 · 주소 일부 (40글자까지, 쉼표 · 괄호 · `%` 같은 글자는 빼고 찾음), `area` · `kind`: `/coast/meta` 의 값만, `hidden`: `true` 숨긴 곳만 / `false` 보이는 곳만 / 안 보내면 모두
  - 순서는 장소 번호(id) 순. items 하나는 CoastPlace 칸 + `hidden` · `source`(`sample` · `admin` 등) · `updated_at`
- `GET /admin/places/7` → `200` 한 곳 (없으면 `404`)
- `POST /admin/places` 본문 → `201` 추가된 한 곳 (`source: "admin"`)
  ```json
  { "title": "김녕 성세기해변", "kind": "해변", "area": "동부", "address": "제주시 구좌읍 김녕리",
    "lat": 33.558, "lng": 126.759, "one_liner": "에메랄드빛 얕은 바다", "tags": ["해수욕", "가족"],
    "image_url": null, "image_credit": null, "image_source_url": null }
  ```
  - `title` 1~40글자 · `kind` · `area` 는 꼭 · 좌표는 제주 둘레(위도 33~34, 경도 126~127) · `one_liner` 80글자 · 태그 10개(각 1~20글자, `#` 은 떼고 겹치면 한 번) · 사진 주소는 `https://` 만. 틀리면 `422`
- `PATCH /admin/places/7` 본문(고칠 칸만) → `200` 고친 한 곳
  - 빈 본문 `400`, 이름 · 종류 · 권역 · 숨김 · 태그를 `null` 로 보내면 `422`, 없는 번호 `404`
  - 사진 · 출처 칸을 빈 글자 `""` 로 보내면 없음(`null`)으로 저장
  - `{ "hidden": false }` → 숨긴 곳 되살리기
- `DELETE /admin/places/7` → `204` **숨기기**. 이미 숨긴 곳이어도 `204`, 없는 번호 `404`
  - 진짜로 지우지 않는 이유: 사용자가 저장한 바당길 · 찜이 장소 번호를 가리키고 있어서입니다.
  - 숨긴 곳은 `GET /coast` · `/coast/{id}` · `/coast/route` · 바당 도우미 · 새 바당길 · 찜에서 빠집니다(이미 저장된 바당길 · 찜에서는 그 곳만 안 보임).
- DB: `supabase/migrations/005_coast_hidden.sql` 의 `coast_places.hidden` 칸이 있어야 합니다. **운영 DB 에 먼저 실행한 뒤 서버를 배포**합니다.

### POST /coast/chat

**바당 도우미** 챗봇. 제주 바다 여행 질문에 Gemini 가 답합니다. 키(`GEMINI_API_KEY`)는 서버에만 있고, 화면은 이 주소만 부릅니다.

**로그인 · 사용량** (서버 키 비용과 무분별한 호출을 막기 위해)

- 로그인이 필요합니다: `Authorization: Bearer <Supabase 로그인 토큰>`. 없거나 틀리면 `401`.
- **무료 3번**: 계정마다 서버 키로 평생 3번까지. 다 쓰면 `403` + `detail.code = "free_limit"`.
- **내 키**: `X-Gemini-Key: <Google AI Studio 키>` 를 보내면 그 키로 묻고 무료 횟수를 쓰지 않습니다.
  키는 화면(브라우저 · 폰)에만 보관하고, 서버는 그 요청에만 쓰며 저장 · 기록하지 않습니다. 키가 틀렸으면 `400` + `detail.code = "bad_key"`.
- **속도 제한** (내 키로 써도 똑같이): 1분 5번 · 하루(한국 날짜) 30번. 넘으면 `429` + `detail.code = "rate_limit"` + `Retry-After`(초).
- 성공한 답만 한 번으로 셉니다. (AI 가 답하지 못한 503 은 세지 않음)
- 오류 본문 모양: `{"detail": {"code": "free_limit", "message": "무료 3번을 다 썼어요. 내 Gemini 키를 넣으면 계속 쓸 수 있어요."}}`

챗봇이 하는 일 (이것만 합니다)

| 하는 일 | 예시 질문 | 근거 |
|---|---|---|
| 조건에 맞는 바다 추천 (2~4곳 + 이유) | "아이랑 물놀이하기 좋은 동쪽 해변 알려줘" | DB 의 해안·포구 장소 목록 (트윈쉽스 참고자료의 장소 포함) |
| 장소의 공식 정보 답하기 | "성산일출봉 몇 시에 열어? 주차돼?" | 한국관광공사 TourAPI (`GET /coast/{id}/info` 와 같은 값) |
| 오늘 일출·일몰 시각과 볼 곳 | "오늘 일몰 몇 시야? 어디서 보면 좋아?" | 한국천문연구원 (`GET /coast/sun` 과 같은 값) |
| 짧은 코스 제안 (2~4곳, 들를 순서) | "서쪽 노을 반나절 코스 짜줘" | DB 장소 목록. AI 가 장소를 고르고, 순서는 서버가 이동 거리가 가장 짧게 정함 |
| 앞 대화 이어 받기 | (앞에서 협재를 말한 뒤) "거기 주차는?" | `history` |
| 제주 해녀 이야기 (이야기 한 꼭지) | "제주 해녀가 뭐야? 어디서 볼 수 있어?" | 시스템 지시의 해녀 사실 + 해녀와 이어진 장소 |
| 운항 · 결항 · 요금은 추측하지 않고 공식 링크 | "우도에 오늘 배 떠요?" | `links` (한국해양교통안전공단 운항현황) |
| 주제 밖 질문은 정중히 거절하고 예시 질문 안내 | "비트코인 사도 돼?" | — |

지키는 것 (트윈쉽스 참고자료의 "챗봇 설정 3줄"을 시스템 지시 맨 위에 둠)
- 운항 시간 · 요금 · 결항 · 개방 여부는 추측하지 않고 "공식 링크에서 확인하세요" 라고 안내합니다. 링크는 `links` 로 붙습니다.
- 안전 · 건강(멀미약 포함) · 법규 질문에는 일반 정보만 주고 "현장 안내와 전문가 확인이 우선" 이라고 말합니다.
- 자료에 없는 장소나 사실은 "자료에 없어요" 라고 답합니다. 해녀 작업장 · 마을어장 · 보호구역은 "보기만 하고 들어가거나 채취하지 않기" 를 안내합니다.
- 이야기 한 꼭지 **제주 해녀**: 해녀 문화(2016 유네스코 인류무형문화유산) · 불턱을 물으면 시스템 지시에 넣은 사실만으로 답합니다.
- 추천·코스에는 **DB 에 있는 장소만** 넣습니다. AI 가 돌려준 장소 번호 중 DB 에 없는 것은 서버가 버립니다.
- 운영시간·주차 등은 공식 자료에 있는 것만 말하고, 없으면 "공식 정보 없음" 이라고 답합니다. (지어내지 않음)
  질문에 주차·운영시간·입장료 같은 낱말이 있으면, 서버가 질문에 나온 장소(없으면 바로 앞 답에 나온 장소, 최대 4곳)의 공식 값을 먼저 받아 질문에 붙여 AI 에게 넘깁니다. AI 가 도구를 부를지에 맡기지 않기 위해서입니다.
- 물때·운항·날씨처럼 자주 바뀌는 것은 공식 안내에서 확인하라고 덧붙입니다.

요청

```json
{
  "message": "아이랑 물놀이하기 좋은 동쪽 해변 알려줘",
  "history": [
    { "role": "user", "text": "안녕" },
    { "role": "model", "text": "안녕하세요! 어떤 바다를 찾으세요?" }
  ]
}
```

- `message`: 1~500자. `history`: 앞 대화(오래된 것부터), 최대 12개, 한 개 최대 2000자. `role` 은 `user` · `model`. 모양이 틀리면 `422`.

응답

```json
{
  "reply": "아이와 함께라면 함덕해수욕장을 추천해요. 물이 얕고 …",
  "places": [
    { "id": 1, "title": "함덕해수욕장", "kind": "해변", "area": "동부" }
  ],
  "is_course": false,
  "sources": ["바당올레 해안·포구 장소 목록"],
  "links": [
    { "label": "바다 날씨 (기상청)", "url": "https://www.weather.go.kr/w/ocean/forecast/sea-forecast.do" }
  ]
}
```

- `places`: 답에서 권한 장소(DB 에 있는 것만, 순서대로). `is_course` 가 `true` 면 들르는 순서이고, 서버가 모든 순서의 직선거리를 재서 가장 짧은 순서로 다시 놓은 것입니다(AI 의 첫 장소에서 출발할 수 있으면 그쪽). 화면은 카드로 보여 주고 상세(`/coast/{id}`)로 잇습니다.
- `links`: 바뀌는 정보를 확인할 공식 링크 (질문·답에 배 운항 · 바다 날씨 · 일출·일몰 · 해녀 · 운영 안내가 나오면 서버가 정해 붙임, 최대 3개). 화면은 단추로 보여 줍니다.
- `sources`: 답에 쓴 자료. `"한국관광공사 관광정보(TourAPI)"`, `"한국천문연구원 출몰시각"` 이 더해질 수 있습니다.
- 기본 모델(`GEMINI_MODEL`)이 붐비면(503·429) 예비 모델(`GEMINI_FALLBACK_MODEL`, 기본 `gemini-3.5-flash-lite`)로 한 번 더 묻습니다. 응답 모양은 같습니다.
- 키가 없거나 Gemini 가 답하지 못하면 `503`.

### GET /coast/chat/quota

로그인한 사람의 바당 도우미 사용 상황. 화면이 "무료 2번 남았어요" 를 보여 주는 데 씁니다.

```json
{ "free_limit": 3, "free_used": 1, "free_left": 2, "per_minute": 5, "per_day": 30, "today_used": 4 }
```

### POST /coast/chat/key-check

헤더 `X-Gemini-Key` 의 키로 Gemini 를 부를 수 있는지 확인합니다. 글을 만들지 않고 모델 목록만 한 줄 받아 봐서 요금이 들지 않습니다. 키는 저장하지 않습니다. 한 사람 1분 5번까지 — 넘으면 `429` + `detail.code = "rate_limit"` + `Retry-After`.

```json
{ "ok": true, "message": "쓸 수 있는 키예요." }
```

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

### GET /coast/sea

지금 제주 바다 상태(파도 높이 · 수온 · 물때)를 **권역 4곳**(제주시 · 동부 · 서귀포시 · 서부)별로 돌려줍니다. 오늘의 바당 카드와 장소 자세히 보기에서 씁니다.
파도 높이 · 수온은 **기상청 해수욕장 관측값**(공공데이터포털 "기상청_전국 해수욕장 날씨 조회서비스" 의 `getWhBuoyBeach` · `getTwBuoyBeach`, 키는 `KASI_API_KEY` 와 같은 계정 키)을 먼저 쓰고,
못 받은 권역은 **Open-Meteo Marine** 예측값을 씁니다. 물때(해수면 높이)는 Open-Meteo 예측에서만 찾습니다. (기상청 물때는 해수욕장 개장 기간에만 값이 있음)

응답:

```json
{
  "areas": [
    {
      "area": "제주시",
      "wave_height_m": 1.0,
      "wave_period_s": 4.9,
      "wave_level": "moderate",
      "water_temp_c": 17.2,
      "water_feel": "cold",
      "observed": true,
      "tide": { "now_m": 0.1, "trend": "rising", "next_high": "15:00", "next_low": "21:00" }
    }
  ],
  "updated": "2026-12-07T13:00",
  "source": "기상청 해수욕장 관측 · Open-Meteo Marine",
  "source_url": "https://open-meteo.com/en/docs/marine-weather-api",
  "tide_url": "https://www.khoa.go.kr/swtc/main.do"
}
```

- `observed`: `true` 면 파도 · 수온이 기상청 관측값(권역마다 해수욕장 2곳 중 높은 파도 · 평균 수온), `false` 면 Open-Meteo 예측값. `source` 는 실제로 쓴 곳만 적습니다.
- `wave_level`: 파도 높이로 나눈 단계. `calm`(0.5m 미만) · `moderate`(1.5m 미만) · `high`(2.5m 미만) · `rough`(2.5m 이상). 화면 문구는 `brand.ts` / `brand.dart` 에서 고릅니다.
- `water_feel`: 수온으로 나눈 느낌. `cold`(18℃ 미만) · `cool`(23℃ 미만) · `warm`(23℃ 이상).
- `tide`: 시간별 해수면 높이에서 다음 만조 · 간조를 찾은 **추정값**입니다. 시각은 `"HH:MM"` 이고, 내일 안에 없으면 `null`. 정확한 물때는 `tide_url`(국립해양조사원 바다누리)에서 확인합니다.
- 값을 받지 못한 권역은 목록에서 빠집니다. 한 곳도 받지 못하면 `503` — 화면은 바다 정보 칸을 숨깁니다.
- 서버가 30분 동안 기억해 두었다가 다시 묻지 않습니다.

### GET /coast/route

코스 순서대로 장소 번호를 주면, **실제 도로**를 따라 가는 거리·시간과 지도에 그릴 경로 선을 돌려줍니다. 이동수단(자차·대중교통·도보)을 고를 수 있습니다.
좌표는 화면이 보내지 않고 서버가 DB 에서 꺼내 씁니다. (아무 좌표나 넣어 남의 길찾기에 쓰지 못하게)

쿼리:

| 이름 | 예 | 뜻 |
|---|---|---|
| `ids` | `12,9,41` | 들르는 순서대로 장소 번호 2~10개 (쉼표로 구분). 모양이 틀리면 `422` |
| `mode` | `car` | 이동수단: `car`(자차, 기본) · `transit`(대중교통) · `walk`(도보). 다른 값이면 `422` |

응답:

```json
{
  "source": "osrm",
  "mode": "car",
  "legs": [ { "from_id": 12, "to_id": 9, "km": 24.5, "minutes": 28 } ],
  "path": [ [33.4, 126.3], [33.39, 126.31] ],
  "total_km": 24.5,
  "total_minutes": 28
}
```

- `legs`: 앞 장소 → 다음 장소 한 구간씩 (장소 수 - 1 개). `km` 는 소수 첫째 자리, `minutes` 는 올림한 분.
- `path`: 지도에 그릴 도로 선 `[위도, 경도]` 목록 (간단히 줄인 선).
- `mode` 에 따라 시간만 달라지고, 거리·경로 선은 같은 도로 경로를 씁니다.
  - `car`: 도로 길이와 제한 속도로 어림한 값이고 **막히는 길·신호·주차는 넣지 않은** 값입니다.
  - `walk`: 도로 길이를 시속 4km 로 걸은 시간.
  - `transit`: **어림값**입니다. (버스 시간표 API 는 무료로 쓸 수 없어서) 버스 평균 시속 20km + 구간마다 기다리기·정류장까지 걷기 10분. 1km 이하 구간은 걸어서.
- 화면은 대중교통·도보 시간이 어림값임을 알려 줍니다.
- 없는 장소 번호가 섞이면 `404`, 도로 경로 서비스가 응답하지 않으면 `503` — 화면은 이때 직선거리 어림값으로 보여 줍니다.
- 공개 길찾기 서버를 아끼려고 같은 곳(IP)에서 1분 30번까지. 넘으면 `429` — 화면은 503 때처럼 직선거리 어림값으로 보여 줍니다.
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
