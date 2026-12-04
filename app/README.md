# 바당올레 — 앱 (Flutter)

제주의 해변·해안 명소·포구·바닷가 맛집을 찾고, 섬을 도는 순서로 해안 코스를 짜는 Flutter 앱입니다.
웹(`web/`)과 같은 화면·문구·계산을 앱으로 옮겼습니다. 데이터는 모두 서버(`api/`)에서 받습니다.

| 화면 | 웹 주소 | 앱 파일 |
|---|---|---|
| 바다 둘러보기 (메인) | `/` | `screens/coast_screen.dart` |
| 장소 상세 | `/coast/[id]` | `screens/place_detail_screen.dart` |
| 나만의 코스 만들기 | `/coast/course` | `screens/course_screen.dart` |

## 실행 방법

먼저 서버(`api/`)를 켜 둡니다. (`http://localhost:8000/coast` 가 열리면 준비 끝)

```bash
flutter pub get
cp env.example.json env.json        # Windows PowerShell 은 copy 를 쓰세요
flutter run --dart-define-from-file=env.json                 # 안드로이드 에뮬레이터
flutter run -d chrome --dart-define-from-file=env.json       # 크롬
```

### 안드로이드 에뮬레이터로 실행하기 (Windows)

```bash
flutter emulators                                   # 만들어 둔 에뮬레이터 이름 보기
flutter emulators --launch Medium_Phone_API_37.0    # 에뮬레이터 켜기 (이름은 위에서 본 것)
flutter devices                                     # emulator-5554 가 보이면 준비 끝
flutter run -d emulator-5554 --dart-define-from-file=env.json
```

실행 중 터미널에서 `r` 은 바로 고친 것 반영(핫 리로드), `R` 은 처음부터 다시, `q` 는 끝내기입니다.

처음 한 번만 할 일 (안드로이드 빌드가 안 될 때):

- **Java 버전**: 이 앱의 Gradle 은 Java 25 를 지원하지 않습니다. JDK 21 을 설치한 뒤 `flutter config --jdk-dir=<JDK 21 폴더>`.
- **NDK·SDK**: Flutter 3.50 은 NDK `28.2.13676358` 과 Android SDK 36 을 씁니다. Android Studio → SDK Manager 에서 설치하거나, 첫 빌드 때 자동으로 받습니다.
- 빌드 중 "Could not parse POM" 같은 오류가 나면 내려받던 파일이 깨진 것입니다. `cd android && gradlew --stop` 후 `%USERPROFILE%\.gradle\caches` 폴더를 지우고 다시 빌드하세요.

## 설정 값 (`env.json`)

- `API_URL`: 서버(FastAPI) 주소. 안드로이드 에뮬레이터는 `http://10.0.2.2:8000`, 크롬은 `http://localhost:8000`.
- `WEB_URL`: 웹 사이트 주소. 나만의 바당길 공유 링크(`웹 주소/coast/my?ids=…`)에 씁니다. 비어 있으면 `http://localhost:3000`.
- 배포한 서버로 붙이려면 `API_URL` 을 Vercel 서버의 고정 주소(예: `https://jeju-hanbakwi-api-nine.vercel.app`)로 바꾸고 `flutter run` 을 다시 합니다.
  (값이 빌드 때 앱에 들어가므로 핫 리로드 `r` 로는 바뀌지 않습니다. 로컬 서버는 켜지 않아도 됩니다)
  (에뮬레이터용 주소로 크롬을 켜도 `config.dart` 가 `localhost` 로 바꿔 줍니다)

## 검사 명령

```bash
flutter analyze   # 정적 분석
flutter test      # 단위·위젯 테스트 (서버 없이 돕니다)
```

## 폴더 안내 (`lib/`)

화면은 "그리기"만, 상태와 데이터 불러오기는 "컨트롤러"가, 계산은 "순수 함수(logic)"가 맡습니다.

| 폴더·파일 | 하는 일 | 웹에서 같은 일을 하는 곳 |
|---|---|---|
| `main.dart`, `app.dart`, `app_scope.dart` | 앱 시작점, 테마, 화면 어디서든 api·탭 이동을 꺼내 쓰는 통로 | `app/layout.tsx` |
| `screens/` | 화면. `home_shell.dart` 가 하단 탭(넓은 화면은 왼쪽 메뉴) | `app/`, `components/Header.tsx` |
| `controllers/` | 화면 상태(`ChangeNotifier`): `coast_controller`(목록·거르기), `course_controller`(코스·도로 정보), `sun_controller`(일출·일몰) | `hooks/` |
| `logic/` | 순수 함수: `coast_filter`(거르기·묶기), `course`(코스 짜기·시각 계산), `place`(가까운 곳·카카오맵 링크), `official`(공식 안내 표) | `lib/coast.ts`, `course.ts`, `place.ts`, `official.ts` |
| `widgets/` | 여러 화면이 쓰는 작은 위젯: 카드, 사진, 지도, 코스 일정, 일출·일몰 상자, 공식 안내 | `components/` |
| `models/` | 서버 응답 모양 (`CoastPlace`, `SunTimes`, `CoastRoute`) | `lib/coast.ts`, `api.ts` 의 타입 |
| `api/api_client.dart` | 서버와 통하는 **유일한 문**. 화면과 컨트롤러는 http 를 직접 부르지 않음 | `lib/api.ts` |
| `brand.dart`, `theme.dart`, `config.dart` | 서비스 이름·문구 / 색·모서리 / 서버 주소 | `lib/brand.ts`, `globals.css` |

## 이걸 바꾸려면 어디를 고치나

| 바꾸고 싶은 것 | 고칠 곳 (웹도 함께 맞춥니다) |
|---|---|
| 서비스 이름, 화면 문구 | `lib/brand.dart` ↔ `web/src/lib/brand.ts` |
| 색, 모서리 둥글기 | `lib/theme.dart` 의 `AppColors` ↔ `web/src/app/globals.css` (`docs/design.md` 표) |
| 코스 짜는 규칙(틀·동행 태그·이동 시간) | `lib/logic/course.dart` ↔ `web/src/lib/course.ts` |
| 공식 안내 링크·주의를 붙일 장소 | `lib/logic/official.dart` ↔ `web/src/lib/official.ts` |
| 새 서버 주소 쓰기 | ① `docs/api.md` ② `lib/models/` ③ `lib/api/api_client.dart` ④ 컨트롤러 ⑤ `test/api_client_test.dart` |

## 테스트

- `test/fixtures/coast_sample.json` 은 웹의 `web/src/lib/coast-sample.json`(DB 시드 원본)을 복사한 시험용 데이터입니다.
  웹 테스트(`*.test.ts`)와 같은 데이터·같은 기대값으로 앱의 계산을 시험해, 웹과 앱이 같은 코스를 짜는지 확인합니다.
- `test/support.dart` 의 `FakeApi` 로 서버 없이 컨트롤러와 화면을 시험합니다.
