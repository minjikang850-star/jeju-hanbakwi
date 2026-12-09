# 포트폴리오 — 「바당올레」 (웹 · 앱)

main 브랜치의 `portfolio/jeju_portfolio.pdf`(수업 샘플 「제주 한 바퀴」)와 같은 목차 구성으로 만든 바당올레의 포트폴리오입니다.

| 파일 | 설명 |
|---|---|
| [badang_7slides.pptx](badang_7slides.pptx) | **발표용 7장 요약** (2026-12-08) — ① 한 줄 소개 · ② 풀려는 문제 · ③ 시연 · ④ 구조 · ⑤ 내가 한 일 · ⑥ 막힌 것과 해결 · ⑦ 다음 계획(물때 코스 · 영어 화면 · 경로 안정화). 장마다 슬라이드 노트에 3분 대본. 글꼴은 웹과 같은 Pretendard(파일 안에 넣어 둠 — 글꼴 없는 PC 에서도 같게 보임), 앱 화면은 현재 앱. 같은 내용 [PDF](badang_7slides.pdf) |
| [presentation.md](presentation.md) | 발표 대본(약 5분) · 시연 순서 · AI 가 만든 부분과 내가 한 부분 · 예상 질문 3개 · 노션 한 장 초안 · 링크 모음 |
| [badang_portfolio.pptx](badang_portfolio.pptx) | 발표용 PPT 17장 — 브라우저 · 휴대폰 틀에 넣은 화면, 큰 숫자 카드 (**2026-12-09 고침**: 테스트 599건 = 서버 222 · 웹 164 · 앱 213, 오늘의 바당 추천 · 바다 상태 · 공공데이터, OWASP 점검, 다음 단계 = 물때 코스 · 영어 화면, 웹 · 앱 화면 새로 캡처) |
| [notion.md](notion.md) | 노션 프로젝트 한 장 — 왜 만들었나 · 무엇 · 어떻게 · 결과 · 배운 점 · 링크 모음 (노션에 붙여 넣기용) · 공개 주소 <https://flashy-balmoral-c4d.notion.site/430c0183651080bab1abd1da1e099731> |
| [badang_talk.mp4](badang_talk.mp4) | **발표 영상 2분 58초** (2026-12-08, 1920×1080, 약 18MB — 영상 780kbps · 소리 64kbps 로 다시 압축, 목소리 = edge-tts 한국어 SunHi, Pretendard 자막 — 화면 아래쪽에 작게) — PPT 7장 흐름 그대로. 시연은 운영 웹을 실제로 누르며 녹화: 메인 첫 화면 → 오늘의 바당 추천 카드 → 추천 장소, 메인 장소 카드(테마 · 권역 · 물놀이 → 카드를 눌러 상세 정보), 추천코스(서부 · 연인과 · 풍경 → 카드 → 장소 정보), 식당(로맨틱새우)에서 찜하기 → 나만의 바당길에서 찜한 곳(한담 산책로 · 곽지 · 식당) 넣기 · 검색으로 넣기 · 출발 시각, 바당 도우미 질문 → 답의 장소 카드 → 장소 정보 (로그인한 Chrome 전체 화면, 이메일 · 키 표시는 가림). 자막 파일 [badang_talk.srt](badang_talk.srt) |
| [badang_intro.mp4](badang_intro.mp4) | 기능 소개 영상 1분 6초 (2026-12-08, 1920×1080, 소리 없음, Pretendard 자막 — 화면 아래쪽에 작게) — 운영 웹(메인 · 추천코스 · 장소 정보 · 나만의 바당길 · 바당 도우미), 태블릿 가로 1024×600, 현재 앱 3화면. 새로 고친 장면은 NEW 표시 |
| [qr_web.png](qr_web.png) | 배포 웹 주소 QR |
| [badang_portfolio.pdf](badang_portfolio.pdf) | **A4 20쪽 (2026-12-08 다시 만듦)**. 개요 · 목적 · 도입 배경 · 아키텍처 · 도구 · 유스케이스 · 흐름도 · 기능 명세 · 화면 명세 · DB · API · 주요 기능 · 테스트 · 품질 · 보안 · 배포 · 한계와 다음 단계. 장소 135곳 · API 26개 · 테스트 599건(서버 222 · 웹 164 · 앱 213), 오늘의 바당 추천 · 여행 정보 · 바다 상태 · 나만의 바당길 · 찜 · 바당 도우미 · 로그인 · 관리자 · OWASP 점검 · 막힌 것과 해결 반영 |
| [badang_portfolio.html](badang_portfolio.html) | PDF 의 원본. 글을 고치려면 이 파일을 고친 뒤 아래 방법으로 PDF 를 다시 만듭니다 |
| `img/` | 화면 캡처 (모두 2026-12-08) — `readme-*` 운영 웹(1280px, README 에 씀), `web2-*` 운영 웹(1280px, PDF), `m2-*` 운영 웹(휴대폰 폭 390px, PDF), `app-now-*` 현재 앱(PDF) |

- 배포 주소: 웹 <https://jeju-hanbakwi-web-five.vercel.app> · 서버 <https://jeju-hanbakwi-api-nine.vercel.app/docs>
- PDF 의 웹 화면은 2026-12-08 에 운영 주소에서 캡처했고(바당 도우미는 발표 영상 녹화 때 로그인한 화면), 숫자도 그날 기준입니다. 17장 PPT(`badang_portfolio.pptx`)는 2026-12-09 에 같은 기준으로 고쳤습니다.

## PDF 다시 만들기 (Windows, 크롬)

이 폴더에서 실행합니다. 글꼴(Pretendard)을 인터넷에서 받아 오므로 인터넷이 연결된 상태에서 만듭니다.

```powershell
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --no-pdf-header-footer --virtual-time-budget=15000 `
  --print-to-pdf="$PWD\badang_portfolio.pdf" "file:///$($PWD -replace '\\','/')/badang_portfolio.html"
```

한 쪽의 내용이 A4 한 장보다 길어지면 PDF 에 반쯤 빈 쪽이 생깁니다. 그때는 그 쪽의 표나 그림을 줄이거나 `<section class="page">` 로 쪽을 나눕니다.
