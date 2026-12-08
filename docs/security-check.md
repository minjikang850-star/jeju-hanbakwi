# 보안 점검 (OWASP 기준, 2026-12-08)

웹 · 앱 · 서버를 OWASP Top 10(2021, 웹)과 OWASP Mobile Top 10(2024, 앱) 항목에 맞춰 간단히 점검한 결과입니다.
코드를 읽어 보고, 운영 서버 · 운영 DB 에 실제로 공격 모양의 요청을 보내 확인했습니다. (고치기 전 진단 — 고친 것은 아래 표에 따로 적습니다)

## 한눈에

| 등급 | 개수 | 내용 |
|---|---|---|
| 높음 | 0 | 다른 사람 자료를 보거나 바꿀 수 있는 문제는 찾지 못함 |
| 중간 | 1 | 웹에 보안 헤더(CSP · 클릭재킹 막기 등)가 없음 |
| 낮음 | 5 | 서버 설명 화면 공개, 큰 숫자 · 위쪽 오류가 500 으로, 운영에서도 localhost 허용, 공개 주소 속도 제한 없음, 키 확인 주소 속도 제한 없음 |
| 참고 | 3 | 관리자 검색 필터를 글자로 만듦(다듬어서 안전), 웹의 내 Gemini 키는 브라우저 저장소에(안내문 있음), 앱의 일부 운영처 링크가 http |

## 점검한 방법

- **코드 읽기**: `api/`(auth · routers · repo · schemas), `web/src`, `app/lib`, `supabase/migrations`
- **운영 서버에 직접 요청** (`jeju-hanbakwi-api-nine.vercel.app`)
  - 로그인 없이 · 가짜 토큰으로 `/me/courses`, `DELETE /me`, `/admin/check`, `POST /coast/chat` → 모두 **401**
  - 이상한 값: `/coast/route?ids=1,2;drop` · `/coast/abc` → **422** (값 검사에서 막힘)
  - 다른 사이트(`https://evil.example`)에서 부르기 → CORS 허용 헤더 없음
- **운영 DB 에 공개 키로 직접 요청**: 웹 · 앱에 들어 있는 공개 키(anon)로 `trips` · `chat_usage` · `coast_places` · `spots` · `favorites` 를 읽기 · 쓰기 → 모두 **401** (RLS · 권한 회수가 실제로 동작)
- **비밀 값**: 저장소 파일과 git 기록 전체에서 Gemini 키 · Supabase 비밀 키 모양을 찾음 → 문서의 예시 글자(`sb_secret_…`)뿐
- **의존성**: 웹 `npm audit --omit=dev` → 취약점 0건

## OWASP Top 10 (웹 · 서버)

| 항목 | 결과 | 근거 |
|---|---|---|
| A01 접근 제어 | ✅ | 로그인은 서버가 Supabase 에 토큰을 물어 확인(`auth.py`), 사용자 ID 는 토큰에서만. 바당길 · 찜 · 동의 질의에 모두 `user_id` 조건(`repo.py`). 관리자는 서버 환경변수 `ADMIN_EMAILS` 로 판단(화면에서 숨기는 것은 편의일 뿐). DB 는 공개 키로 접근 불가(위 실측) |
| A02 암호화 | ✅ | 운영은 모두 https, 웹에 HSTS(`max-age=63072000; preload`). 비밀 키는 서버 환경변수에만 |
| A03 인젝션 | ✅ (참고 1) | DB 는 Supabase 클라이언트의 `.eq` · `.contains` 등으로만 질의(글자를 이어 붙인 SQL 없음). 숫자 · 목록 값은 정규식 · 범위로 검사. 관리자 검색만 `or_(f"title.ilike.%{q}%…")` 처럼 글자로 만들지만, `clean_query` 가 위험 글자를 지우고 관리자만 쓸 수 있음 → **참고** |
| A03 XSS | ✅ | `dangerouslySetInnerHTML` · `innerHTML` 없음. AI 답은 글자로만 그림. 답에 붙는 링크는 서버에 적힌 고정 목록(`services/chat.py`), AI 가 고른 장소는 DB 에 있는 곳만. 관리자가 넣는 사진 주소는 https 만 허용(`schemas.py`) |
| A04 설계 | ✅ | 바당 도우미: 질문 500자 · 이전 대화 12개 제한, 무료 3번 · 1분 5번 · 하루 30번(`chat_limits.py`). 사용자 키는 그 요청에만 쓰고 저장하지 않음 |
| A05 보안 설정 | ⚠️ **중간 1 · 낮음 3** | ① 웹에 CSP · `X-Frame-Options`(또는 `frame-ancestors`) · `X-Content-Type-Options` · `Referrer-Policy` 헤더가 없음 → 다른 사이트가 우리 화면을 투명하게 겹쳐 누르게 하는 클릭재킹이 가능 (**중간**) ② 운영 서버의 `/docs` · `/openapi.json` 이 공개 → 관리자 주소까지 목록이 보임 (**낮음**, 막는 것은 서버가 하므로 정보 노출만) ③ 운영에서도 `http://localhost:아무포트` 를 CORS 로 허용 (**낮음** — 토큰을 쿠키가 아니라 헤더로 보내서 자동으로 실리지 않음) ④ 아래 A09 의 500 |
| A06 오래된 부품 | ✅ / ⏳ | 웹 `npm audit` 0건. 서버(pip) · 앱(pub) 의존성 검사는 검사 도구(`pip-audit`)를 새로 깔아야 해서 아직 |
| A07 인증 | ✅ | 구글 로그인(Supabase)만, 비밀번호를 직접 다루지 않음. 만료 · 틀린 토큰은 401 |
| A08 무결성 | ✅ | 서버가 받은 값은 Pydantic 모양 검사 뒤에만 사용. 관리자 수정은 보낸 칸만, 필수 칸은 비울 수 없음 |
| A09 기록 · 오류 | ⚠️ **낮음** | 아주 큰 번호(`/coast/9223372036854775808`) → DB 오류가 그대로 **500**. `/coast?tag=' or 1=1--` → Supabase 앞단 방화벽(Cloudflare)이 SQL 공격 모양을 403 으로 막고, 그 오류가 우리 서버에서 **500** 으로 나감. 실제 인젝션은 아니고 오류 내용도 노출되지 않지만, 4xx 로 돌려주는 게 맞음. 키 · 질문은 기록에 남기지 않음(✅) |
| A10 SSRF | ✅ | 서버가 부르는 외부 주소(Supabase · Gemini · 기상청 · 천문연 · OSRM)는 모두 환경변수 · 코드에 고정, 사용자가 주소를 넣을 수 없음 |

### 그 밖에 (낮음)

- **공개 주소 속도 제한 없음**: 바당 도우미 말고는 Vercel 기본 보호만 있음. 특히 `/coast/route` 는 학습용 공개 OSRM 서버를 부르므로, 누가 많이 부르면 그쪽 한도에 걸려 길찾기가 직선 어림값으로 바뀔 수 있음 (화면은 죽지 않음 — 이미 처리됨)
- **키 확인 주소(`POST /coast/chat/key-check`) 속도 제한 없음**: 로그인한 사람이 남의 Gemini 키가 쓸 수 있는지 반복해 확인하는 데 쓸 수 있음

### 참고

- 웹의 "내 Gemini 키"는 브라우저 저장소(localStorage)에 둠 → XSS 가 생기면 읽힐 수 있는 자리. 지금은 XSS 가 없고, 화면에 "여럿이 쓰는 PC 에서는 넣지 마세요" 안내가 있음. 위 CSP 를 넣으면 더 안전해짐

## OWASP Mobile Top 10 (앱)

| 항목 | 결과 | 근거 |
|---|---|---|
| M1 자격 증명 | ✅ | 앱 코드 · 저장소에 비밀 키 없음(`env.json` 은 git 제외, 공개 키만 빌드 때 넣음) |
| M3 인증 · 권한 | ✅ | 서버와 같은 규칙(토큰 → 서버 확인) |
| M5 통신 | ✅ | 운영 서버 https. `http://` 는 개발용 기본값(localhost · 에뮬레이터 10.0.2.2)뿐, 안드로이드는 평문 통신을 따로 켜지 않음 |
| M6 개인정보 | ✅ | 동의 기록 · 탈퇴 시 기록 삭제(`DELETE /me`) |
| M9 저장 | ✅ | 내 Gemini 키는 `flutter_secure_storage`(기기 보안 저장소). 로그인 세션은 Supabase 기본 저장소 |
| 참고 | — | 일부 운영처 링크(성산포유람선 등)가 그 사이트 사정으로 `http://` — 바깥 브라우저로 열림 |

## 고칠 것 (제안 순서)

| 순서 | 등급 | 고칠 곳 | 방법 |
|---|---|---|---|
| 1 | 중간 | `web/next.config.ts` | `headers()` 로 `X-Frame-Options: DENY`(또는 CSP `frame-ancestors 'none'`) · `X-Content-Type-Options: nosniff` · `Referrer-Policy: strict-origin-when-cross-origin` 추가, CSP 는 사진 · Supabase · 서버 주소를 허용 목록으로 |
| 2 | 낮음 | `api/routers/coast.py` 등 | 번호 칸에 `Path(ge=1, le=2147483647)`, Supabase 오류는 503(또는 400)으로 바꿔 돌려주기 |
| 3 | 낮음 | `api/main.py` | 운영에서는 `/docs` · `/openapi.json` 끄기(환경변수로), localhost CORS 는 개발에서만 |
| 4 | 낮음 | `api/services/chat_limits.py` | 키 확인 주소에도 1분 몇 번 제한 |
| 5 | ⏳ | 의존성 | `pip-audit`(서버) · `flutter pub outdated`(앱) 로 확인 — `pip-audit` 는 새로 설치해야 함 |

## 고친 것 (2026-12-08)

| 문제 | 고친 곳 | 확인 |
|---|---|---|
| 큰 번호 → 500 | `routers/params.py` 의 `RowId`(1 ~ 2147483647)를 장소 · 바당길 · 찜 · 관리자 번호 칸에, 커서에도 같은 상한, `/coast/route` 의 번호는 9자리까지 | pytest(`test_security.py`) · 로컬 서버에서 `/coast/9223372036854775808` → 422 |
| DB · 앞단 오류 → 500 | `main.py` 에서 Supabase 오류(`APIError` · 연결 오류)를 503 + 짧은 안내로, 내용은 로그에만 | pytest · 로컬 서버에서 `/coast?tag=' or 1=1--` → 503 |
| 운영 `/docs` 공개 · 운영 localhost CORS | `config.py` 의 `show_docs` · `allow_localhost` — Vercel(`VERCEL=1`)에서는 기본으로 끔, 필요하면 `SHOW_DOCS=1` · `ALLOW_LOCALHOST=1` | pytest · `VERCEL=1` 로 켠 로컬 서버에서 `/docs` · `/openapi.json` 404, `localhost:5050` 허용 헤더 없음 |
| 키 확인 · 길찾기 속도 제한 없음 | `services/rate_limit.py` (서버 메모리에서 셈): 키 확인 한 사람 1분 5번, `/coast/route` 같은 IP 1분 30번 → 429 + `Retry-After` | pytest (6번째 키 확인 429, 31번째 길찾기 429, 다른 IP 는 따로) |
| 웹 보안 헤더 없음 (중간) | `web/src/lib/securityHeaders.ts`(순수 함수) → `next.config.ts` 의 `headers()`: CSP(스크립트 · 글꼴 · 연결 허용 목록, `frame-ancestors 'none'`, `object-src 'none'`) · `X-Frame-Options: DENY` · `X-Content-Type-Options: nosniff` · `Referrer-Policy` · `Permissions-Policy` | vitest 4건, 운영 빌드(`next start`)에서 헤더 확인, 메인 · 장소 정보 · 추천코스 · 나만의 바당길 · 바당 도우미 · 오늘의 추천에서 콘솔 오류 0 · 깨진 사진 0 · 지도 타일 · Pretendard 글꼴 정상 |

> 2026-12-08 저녁 main 푸시(5830593) 때 Vercel 자동 배포로 운영에 반영됨 — 운영에서 `/docs` 404 · 큰 번호 422 · 웹 CSP 헤더 확인. 이제 운영 서버가 localhost 를 허용하지 않으므로, 앱 웹 빌드(localhost:5050)로 운영 서버를 확인하던 방식은 로컬 서버로 확인하거나 잠깐 `ALLOW_LOCALHOST=1` 을 넣어야 합니다. (휴대폰 앱은 CORS 와 상관없음)

## 확인하지 못한 것

- 자동 취약점 스캐너(OWASP ZAP 등)로 전체 훑기 — 이번에는 손으로 요청을 보내 확인
- 실제 휴대폰에서 앱 저장소 · 통신 확인 (에뮬레이터 · 코드 기준)
- 서버 · 앱 의존성 취약점 (도구 설치 필요)
