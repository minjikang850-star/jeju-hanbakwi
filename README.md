# 바당올레

> **제주 바다 135곳을 모아 보고, 오늘의 바다 상태를 보며 하루 바닷길 여행을 짜는 웹 · 앱 서비스**

**배포 주소** — 웹 <https://jeju-hanbakwi-web-five.vercel.app> · 서버 <https://jeju-hanbakwi-api-nine.vercel.app/docs>

## 목차

- [화면](#화면)
- [쓴 기술](#쓴-기술)
- [내가 직접 한 일](#내가-직접-한-일)
- [막혔던 것과 해결한 방법](#막혔던-것과-해결한-방법)

1. [제출물 — 영상 · 포트폴리오 · 배포 주소 · QR](#1-제출물--영상--포트폴리오--배포-주소--qr)
2. [주요 기능](#2-주요-기능)
3. [폴더 구성](#3-폴더-구성)
4. [다시 열었을 때 — 로컬에서 켜고 끄기](#4-다시-열었을-때--로컬에서-켜고-끄기)
5. [처음 설치 튜토리얼](#5-처음-설치-튜토리얼)
6. [앱(Flutter) 실행](#6-앱flutter-실행)
7. [검사 명령](#7-검사-명령)
8. [배포 (Vercel)](#8-배포-vercel)
9. [개인정보 처리방침 · 동의](#9-개인정보-처리방침--동의)
10. [앱 스토어 출시](#10-앱-스토어-출시)
11. [문서](#11-문서)
12. [지키는 규칙](#12-지키는-규칙)
13. [쓰는 외부 서비스](#13-쓰는-외부-서비스)

## 화면

| 바다 둘러보기 — 오늘의 바당 추천(날씨 · 바람 · 파도), 일출 · 일몰 |
|---|
| <img src="portfolio/img/readme-main.png" alt="바다 둘러보기 메인 화면: 검색창, 오늘의 바당 추천 카드에 바람 4.8m/s · 파도 0.7~1.4m, 일출 07:25 · 일몰 17:26" width="720"> |

| 바당올레 추천코스 — 시간 · 권역 · 동행 · 취향으로 코스, 실제 도로 시간 | 나만의 바당길 — 지도에서 골라 순서 정하기, 출발 시각 |
|---|---|
| <img src="portfolio/img/readme-course.png" alt="추천코스 화면: 왼쪽 조건 고르기, 오른쪽 동부 하루 코스 지도와 시간표" width="400"> | <img src="portfolio/img/readme-my.png" alt="나만의 바당길 화면: 지도에 고른 5곳과 경로, 오른쪽 내 코스 목록과 예상 소요시간" width="400"> |

(2026-12-08 배포 웹 캡처. 앱 화면은 [portfolio/img](portfolio/img) 의 `app-*`)

## 쓴 기술

웹과 앱이 **같은 서버, 같은 DB** 를 씁니다. 화면은 DB · AI · 외부 API 를 직접 부르지 않고 반드시 서버를 거칩니다.

```
[web  Next.js] ─┐                     ┌─ Supabase (PostgreSQL · 구글 로그인)
                ├─→ [api  FastAPI] ───┼─ Gemini (바당 도우미 챗봇)
[app  Flutter] ─┘                     ├─ OSRM (실제 도로 거리·시간)
                                      ├─ 기상청 해수욕장 관측 · Open-Meteo (파도 · 수온)
                                      └─ 한국천문연구원 (일출·일몰)
```

| 부분 | 기술 | 테스트 |
|---|---|---|
| 웹 | Next.js 16 · React 19 · TypeScript · Tailwind CSS 4 · Leaflet(지도) | Vitest 160건 · ESLint |
| 앱 | Flutter (Android · iOS) · flutter_map · supabase_flutter | flutter test 211건 |
| 서버 | Python FastAPI · httpx · google-genai | pytest 207건 |
| DB · 로그인 | Supabase (PostgreSQL · RLS · 구글 로그인) | |
| 배포 | Vercel (웹 · 서버 따로) | 배포 뒤 운영 화면 점검 |
| 자료 | 한국관광공사 TourAPI · 기상청 해수욕장 날씨 · 한국천문연구원 출몰시각 · Open-Meteo Marine · OSRM · OpenStreetMap | |
| 개발 도구 | Claude Code (AI 코딩 도구) — 규칙은 [AGENTS.md](AGENTS.md) | |

## 내가 직접 한 일

AI 코딩 도구(Claude Code)로 코드를 만들었고, **무엇을 만들지 정하고 · 맞는지 확인하고 · 고칠 곳을 찾는 일**을 직접 했습니다.

| 내가 정하고 확인한 것 | AI 가 만든 것 |
|---|---|
| 주제를 수업 샘플 「제주 한 바퀴」에서 **제주 바다(바당)** 로 바꾸고, 기능 5가지(둘러보기 · 추천코스 · 나만의 바당길 · 바당 도우미 · 장소 상세)를 정함 | 정한 기능의 화면 · 서버 코드, 테스트 코드 |
| 웹과 앱이 같은 서버를 쓰는 구조, 화면은 서버만 부른다는 규칙([AGENTS.md](AGENTS.md))을 정함 | 규칙에 맞춘 층 나누기(화면 → 상태 → 서버 호출) |
| 공공데이터포털 활용신청(기상청 해수욕장 날씨 · 천문연구원), Supabase · Vercel · 구글 로그인 설정 | 받은 자료를 화면용으로 바꾸는 코드 |
| 화면을 직접 써 보며 고칠 곳을 찾음 — 메인 배너 빼기, 추천에 파도 넣기, 샤워장 정보, 시간표가 복잡해 머무는 시간 고르기 빼기, **태블릿에서 고르는 칸이 잘리는 문제**, 추천코스 카드 → 장소 정보 | 찾은 문제를 고친 코드 |
| 기능마다 로컬에서 켜서 확인한 뒤 커밋, 확인한 것과 못 한 것을 [체크리스트](docs/CHECKLIST.md)에 ✅ · ⏳ 로 기록 | 테스트 실행 결과 요약 |

## 막혔던 것과 해결한 방법

| 막혔던 것 | 해결한 방법 |
|---|---|
| **AI 가 없는 장소를 지어낼 수 있음** — 챗봇 · 일정에 실제로 없는 곳이 섞일 위험 | 서버에서 DB 에 있는 장소 번호만 남기고 나머지는 버림 (단위 테스트로 확인). 공식 정보 · 일출 시각도 받아 온 값만 씀 |
| **기상청 해수욕장 자료가 403 오류** | 공공데이터포털에서 해당 서비스를 따로 활용신청. 기상청이 안 될 때는 Open-Meteo 예측값으로 대신 보여 줌 |
| **샤워장 정보가 관광공사 자료에 없음** (해변 12곳 모두 빈칸) | 비짓제주에 샤워장이 적힌 4곳만 표로 넣고 화면에 출처와 확인 날짜를 적음. 나머지는 지어내지 않고 비워 둠 |
| **대중교통 시간을 알려 주는 무료 API 가 없음** | 같은 도로 경로로 어림(버스 시속 20km + 구간마다 10분)하고, 화면에 "어림값"이라고 밝힘 |
| **시간표 기능이 너무 복잡해 보임** — 장소마다 머무는 시간까지 고르게 함 | 써 보고 판단해 출발 시각만 남기고 머무는 시간은 종류별 어림으로 되돌림 |
| **태블릿 가로 화면에서 추천코스 조건 칸 아래가 잘림** — 칸이 화면에 붙어 따라오는데 화면보다 김 | 넓은 화면에서는 칸 높이를 화면 높이까지로 하고 칸 안에서 따로 스크롤되게 함 |
| **Vercel 무료 요금제 하루 배포 100번 한도에 걸림** | 기능마다 배포하지 않고 로컬(내 컴퓨터 서버)에서 확인한 뒤, 여러 기능을 모아 가끔 배포하는 방식으로 바꿈 |

## 1. 제출물 — 영상 · 포트폴리오 · 배포 주소 · QR

파일은 [portfolio/](portfolio/README.md) 폴더에 있습니다.

| 번호 | 무엇 | 어디 |
|---|---|---|
| 0 | **발표용 PPT (7장)** · 대본 | [portfolio/badang_7slides.pptx](portfolio/badang_7slides.pptx) ([PDF](portfolio/badang_7slides.pdf)) · [portfolio/presentation.md](portfolio/presentation.md) — 3분 대본 · 예상 질문 · 노션 한 장([notion.md](portfolio/notion.md)) (글꼴: 웹과 같은 Pretendard, PPT 안에 넣어 둠) |
| 1 | 포트폴리오 PPT (17장) | [portfolio/badang_portfolio.pptx](portfolio/badang_portfolio.pptx) — 소개 · 문제와 답 · 구조 · 주요 기능 5가지 · 앱 · 개인정보 동의 · 기술 · 테스트 · 배포와 켜는 법 · 다음 단계 |
| 2 | 포트폴리오 PDF (A4 19쪽) | [portfolio/badang_portfolio.pdf](portfolio/badang_portfolio.pdf) · 원본 [badang_portfolio.html](portfolio/badang_portfolio.html) |
| 3-1 | **발표 영상 (2분 58초, 목소리 · 자막)** | [portfolio/badang_talk.mp4](portfolio/badang_talk.mp4) — 발표 대본을 목소리로 읽고, 메인 첫 화면 · 오늘의 바당 추천 · 메인 장소 카드 · 추천코스 조건 고르기 · 찜한 곳을 나만의 바당길에 넣기 · 바당 도우미에게 묻기를 실제로 누르는 장면으로 보여 줌. 자막 파일 [badang_talk.srt](portfolio/badang_talk.srt) |
| 3 | 기능 소개 영상 (1분 6초, 2026-12-08) | [portfolio/badang_intro.mp4](portfolio/badang_intro.mp4) — 운영 웹 · 태블릿 · 앱 화면을 천천히 확대하며 자막으로 기능 설명. 새로 고친 것(장소 카드 → 장소 정보, 태블릿 고르는 칸 스크롤)은 NEW 표시 (1920×1080, 소리 없음) |
| 4 | Vercel 배포 주소 | 웹 <https://jeju-hanbakwi-web-five.vercel.app> · 서버 <https://jeju-hanbakwi-api-nine.vercel.app/docs> |
| 5 | 웹 주소 QR 코드 | [portfolio/qr_web.png](portfolio/qr_web.png) |
| 6 | 노션 프로젝트 한 장 (공개) | <https://flashy-balmoral-c4d.notion.site/430c0183651080bab1abd1da1e099731> · 원본 글 [portfolio/notion.md](portfolio/notion.md) |

<img src="portfolio/qr_web.png" alt="바당올레 웹(https://jeju-hanbakwi-web-five.vercel.app/)으로 가는 QR 코드" width="180">

QR 코드를 다시 만들 때 (주소가 바뀌었을 때):

```powershell
python -m pip install segno
python -c "import segno; segno.make('https://jeju-hanbakwi-web-five.vercel.app/', error='m').save('portfolio/qr_web.png', scale=10, border=2)"
```

영상 순서: 표지 → 문제 세 가지 → 숫자로 보기(135곳 · 이동수단 3가지 · 테스트 418건) → 바다 둘러보기(해시태그 누르기) → 장소 상세(성산일출봉) → 추천코스(대중교통으로 바꾸기) → 나만의 바당길 → 바당 도우미 → 가입 전 개인정보 동의 → 앱 네 탭 → QR.
목소리를 넣은 시연 영상을 따로 찍고 싶으면 Windows 의 `Win + Alt + R`(Xbox Game Bar)로 화면을 녹화해 같은 이름으로 바꿔 넣으면 됩니다.

## 2. 주요 기능

| 기능 | 웹 | 앱 |
|---|---|---|
| 바다 둘러보기 — 권역 · 테마 · 해시태그(옆으로 넘기기)로 135곳 모아 보기, 오늘 일출·일몰 | `/` | 바다 둘러보기 탭 |
| 장소 상세 — 기본 정보(운영시간 · 주차 등, 출처 표시), ♥ 찜, 지도, "코스 짜기로 가기" | `/coast/{id}` | 상세 화면 |
| 바당올레 추천코스 — 시간 · 권역 · 동행 · 해시태그로 코스, **자차 · 대중교통 · 도보** 시간 | `/coast/course` | 추천코스 탭 |
| 나만의 바당길 만들기 — 지도에서 골라 순서 바꾸기, 거리 · 시간, 저장(로그인) · 공유 링크, 찜한 곳 하트 | `/coast/my` | 나만의 바당길 탭 |
| 바당 도우미 — 바다 추천 · 공식 정보 · 일출일몰 · 짧은 코스를 대화로 (로그인) | `/chat` | 바당 도우미 탭 |

## 3. 폴더 구성

| 폴더 | 내용 |
|---|---|
| `web/` | 웹 화면 (Next.js, Tailwind) |
| `app/` | 앱 화면 (Flutter — 안드로이드 · 웹). 자세한 실행은 [app/README.md](app/README.md) |
| `api/` | 서버 (FastAPI) · 테스트 |
| `supabase/` | DB 테이블 정의(SQL)와 해안·포구 데이터 |
| `scripts/` | 설치 · 켜기 · 끄기 명령 (PowerShell) |
| `portfolio/` | 포트폴리오 · QR · 화면 캡처 |
| `docs/` | 문서 (아래 "문서" 표) |
| `dev/` | Docker 로 띄우는 로컬 DB (선택) |

## 4. 다시 열었을 때 — 로컬에서 켜고 끄기

처음이면 먼저 [5. 처음 설치 튜토리얼](#5-처음-설치-튜토리얼)을 한 번 합니다. 그다음부터는 **저장소 맨 위 폴더**에서 이 두 줄이면 됩니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1
```

| 명령 | 하는 일 |
|---|---|
| `scripts\start.ps1` | 서버(`http://localhost:8000/docs`)와 웹(`http://localhost:3000`)을 뒤에서 켜고, 켜질 때까지 기다렸다가 알려 줌. 이미 켜져 있으면 또 켜지 않음 |
| `scripts\start.ps1 -App` | 위 + 앱을 웹으로 빌드(1분쯤)해서 `http://localhost:5050` 으로 |
| `scripts\stop.ps1` | 켠 것을 모두 끔 (8000 · 3000 · 5050 포트를 쓰는 프로그램도 함께) |
| `dev-start.cmd` · `dev-stop.cmd` | 탐색기에서 **두 번 눌러** 켜기 · 끄기 (위 명령과 같음) |

- 켜는 동안의 기록은 `.run\api.log`, `.run\web.log` 에 남습니다. "아직 안 켜짐" 이 나오면 이 파일을 봅니다.
- `-ExecutionPolicy Bypass` 는 이번 한 번만 스크립트 실행을 허용합니다. (컴퓨터 설정은 바꾸지 않음)

## 5. 처음 설치 튜토리얼

### 준비물

| 프로그램 | 버전 (이 PC 에서 확인한 것) | 받는 곳 |
|---|---|---|
| Git | 아무 버전 | <https://git-scm.com> |
| Node.js | 22 이상 (확인: 26.13) | <https://nodejs.org> |
| Python | 3.12 이상 (확인: 3.15) | <https://www.python.org> — 설치 때 "Add python.exe to PATH" 체크 |
| Flutter | 3.35 이상 (확인: 3.50) — 앱을 볼 때만 | <https://docs.flutter.dev/get-started/install> |
| Supabase 프로젝트 | 무료 등급 | <https://supabase.com> |

폴더는 `C:\work\jeju\jeju-hanbakwi` 처럼 **영문 경로**에 둡니다. (한글 경로에서는 Flutter 빌드가 깨질 수 있음)

### ① 코드 받기

```powershell
git clone https://github.com/minjikang850-star/jeju-hanbakwi.git
```

```powershell
cd jeju-hanbakwi; git switch my-jeju
```

### ② 설치 한 번에

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

서버 가상환경(`api\.venv`)과 패키지, 웹 패키지(`web\node_modules`), 앱 패키지를 설치하고 설정 파일을 예시에서 복사해 둡니다. (이미 있는 설정 파일은 덮어쓰지 않음)

### ③ DB 만들기 (Supabase)

1. Supabase 에서 새 프로젝트를 만듭니다. 지역은 **Northeast Asia (Seoul)**.
2. SQL Editor 에 [`supabase/migrations/`](supabase/migrations) 의 파일을 **번호 순서대로**(001 → 002 → 003 → 004) 붙여 넣고 실행합니다.
3. 이어서 [`supabase/seed_coast.sql`](supabase/seed_coast.sql) 을 실행하면 해안·포구·맛집 데이터가 들어갑니다.

### ④ 설정 값 채우기

값은 각 서비스 대시보드에서 복사합니다. **비밀 키는 `api\.env` 에만** 넣고, 화면 쪽 파일에는 공개 값만 넣습니다.

| 파일 | 채울 이름 | 어디서 |
|---|---|---|
| `api\.env` | `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`(비밀) | Supabase → Project Settings → API |
| `api\.env` | `GEMINI_API_KEY`(비밀, 없으면 챗봇만 안 됨) | Google AI Studio |
| `api\.env` | `KASI_API_KEY`(비밀, 없으면 일출·일몰 대신 공식 링크) | 공공데이터포털 "한국천문연구원 출몰시각 정보" |
| `web\.env.local` | `NEXT_PUBLIC_API_URL`(`http://localhost:8000`), `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`(공개 키) | Supabase |
| `app\env.json` | `API_URL`, `WEB_URL`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`(공개 키) | Supabase |

`.env`, `.env.local`, `env.json` 은 git 에 올라가지 않습니다.

### ⑤ 구글 로그인 켜기 (찜 · 코스 저장 · 챗봇에 필요)

1. Google Cloud Console 에서 OAuth 클라이언트(웹 애플리케이션)를 만들고, 승인된 리디렉션 URI 에 `https://<프로젝트>.supabase.co/auth/v1/callback` 을 넣습니다.
2. Supabase → Authentication → Sign In / Providers → Google 을 켜고 클라이언트 ID 와 비밀을 넣습니다.
3. Supabase → Authentication → URL Configuration 의 Redirect URLs 에 `http://localhost:3000/**` 와 배포 웹 주소, 앱의 `com.goldmagnet.jejuhanbakwi://login-callback` 을 넣습니다.

자세한 화면 순서는 [docs/deploy.md](docs/deploy.md) 4단계.

### ⑥ 켜서 확인

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1
```

| 주소 | 기대하는 결과 |
|---|---|
| <http://localhost:8000/health> | `{"status":"ok"}` |
| <http://localhost:8000/coast> | 해안·포구 목록(JSON) |
| <http://localhost:3000> | 바당올레 메인 화면 |

## 6. 앱(Flutter) 실행

가장 쉬운 방법은 `scripts\start.ps1 -App` (브라우저로 `http://localhost:5050`). 개발하면서 저장할 때마다 바로 보려면:

```powershell
cd app; flutter run -d chrome --dart-define-from-file=env.json --dart-define=API_URL=http://localhost:8000
```

안드로이드 에뮬레이터 · 실제 폰은 [app/README.md](app/README.md) 를 봅니다. 에뮬레이터에서는 `env.json` 의 `API_URL` 을 `http://10.0.2.2:8000` (에뮬레이터 안에서 본 내 PC)로 둡니다.

## 7. 검사 명령

고친 뒤 모두 통과해야 커밋합니다.

| 어디 | 명령 (그 폴더에서) |
|---|---|
| 서버 | `.venv\Scripts\python.exe -m pytest -q` |
| 웹 | `npm run lint` · `npx tsc --noEmit` · `npm test` · `npm run build` |
| 앱 | `flutter analyze` · `flutter test` |

VS Code 에서 이 폴더를 열면 `Ctrl+Shift+P` → `Tasks: Run Task` 에도 같은 검사가 있습니다.

## 8. 배포 (Vercel)

| 무엇 | Vercel 프로젝트 | 고정 주소 |
|---|---|---|
| 서버 | `jeju-hanbakwi-api` (Root Directory `api`, 서울 `icn1`) | <https://jeju-hanbakwi-api-nine.vercel.app> |
| 웹 | `jeju-hanbakwi-web` (Root Directory `web`) | <https://jeju-hanbakwi-web-five.vercel.app> |

다시 올릴 때는 **저장소 맨 위**에서 프로젝트 번호를 주고 올립니다. (api 폴더에서 올리면 "Root Directory api 가 없음" 으로 실패) 맨 위의 `.vercelignore` 가 `.env` 같은 비밀 파일과 앱 폴더를 뺍니다.

```powershell
$env:VERCEL_ORG_ID = (Get-Content api\.vercel\project.json | ConvertFrom-Json).orgId; $env:VERCEL_PROJECT_ID = (Get-Content api\.vercel\project.json | ConvertFrom-Json).projectId; npx vercel deploy --prod --yes
```

이어서 **같은 창에서** 웹:

```powershell
$env:VERCEL_PROJECT_ID = (Get-Content web\.vercel\project.json | ConvertFrom-Json).projectId; npx vercel deploy --prod --yes
```

`api\.vercel`, `web\.vercel` 은 `npx vercel link` 로 만들어지는 연결 정보입니다(git 에 올리지 않음). 다른 PC 라면 `cd api; npx vercel link` 로 기존 프로젝트를 고릅니다.

처음부터 올리는 순서(환경변수, CORS, 구글 로그인 주소)는 [docs/deploy.md](docs/deploy.md).

## 9. 개인정보 처리방침 · 동의

구글로 처음 로그인(가입)하기 전에 **개인정보 수집·이용 동의**를 받습니다. 문서와 절차는 [docs/privacy.md](docs/privacy.md), 화면은 웹 `/privacy` · 앱의 모든 화면 아래 "개인정보 처리방침" 링크 (로그인 동의 창의 "처리방침 전문 보기" 도 같은 화면).

## 10. 앱 스토어 출시

구글 플레이 · 앱 스토어의 가입 조건, 개발자 등록 비용, 올리는 조건과 순서는 [docs/store-release.md](docs/store-release.md).

## 11. 문서

| 문서 | 내용 |
|---|---|
| [API 명세](docs/api.md) | 서버 주소와 응답 모양 (웹·앱이 함께 쓰는 약속) |
| [구조와 설계](docs/architecture.md) | 층 나누기, 자료가 흐르는 길, 테스트 전략 |
| [화면·디자인 기준](docs/design.md) | 디자인 토큰, 화면 구성 |
| [배포 안내](docs/deploy.md) | Supabase + Vercel 무료 등급에 올리는 순서 |
| [운영과 수정](docs/operations.md) | 올린 뒤 살펴보기, "이걸 바꾸려면 어디를" |
| [개인정보 처리방침 · 동의 절차](docs/privacy.md) | 무엇을 왜 모으는지, 동의 받는 흐름 |
| [앱 스토어 출시](docs/store-release.md) | 구글 플레이 · 앱 스토어 올리기 |
| [보안 점검](docs/security-check.md) | OWASP Top 10 · Mobile Top 10 기준 진단 결과와 고칠 것 |
| [인수인계](docs/HANDOFF.md) | 지금 상태 · 2026-12-08 한 일 · 남은 일 · 알아 둘 것 |
| [체크리스트](docs/CHECKLIST.md) | 무엇을 확인했고 무엇이 남았는지 |
| [사진 출처](docs/photo-credits.md) | 사진의 저작자와 라이선스 |
| [앱 실행 · 구조](app/README.md) | Flutter 앱 실행, 폴더 안내 |

## 12. 지키는 규칙

1. 화면(web, app)은 DB·AI·외부 API 를 직접 부르지 않고 **반드시 서버(api)를 거칩니다.**
2. **로그인만 예외**입니다. 화면이 Supabase 로 구글 로그인을 하고, 받은 토큰을 서버에 보내 확인받습니다.
3. **비밀 키는 `api\.env` 에만** 둡니다. `.env` 파일은 git 에 올라가지 않습니다.
4. 자세한 규칙은 [AGENTS.md](AGENTS.md).

## 13. 쓰는 외부 서비스

모두 무료 등급(학습용)입니다.

Supabase · Vercel · Google Gemini · OSRM 공개 서버(도로 경로, 학습용) · OpenStreetMap(지도) · 한국천문연구원 출몰시각(공공데이터포털) · 한국관광공사 관광정보(TourAPI, 미리 받아 둔 값) · 카카오맵(길찾기 링크)
