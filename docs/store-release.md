# 앱 스토어 출시 튜토리얼 (구글 플레이 · 앱 스토어)

Flutter 로 만든 바당올레 앱(`app/`)을 구글 플레이(안드로이드)와 앱 스토어(iOS)에 올리는 방법입니다.
스토어마다 **가입 조건 · 개발자 등록 비용 · 올리는 조건**이 있어서, 코드보다 준비할 것이 더 많습니다.

> 2026-12-04 에 공식 도움말을 보고 적었습니다. 금액 · 테스트 조건 · 요구 버전은 자주 바뀌니 올리기 전에 맨 아래 [공식 문서](#6-공식-문서)를 다시 확인하세요.

## 1. 한눈에 비교

| | 구글 플레이 (안드로이드) | 앱 스토어 (iOS) |
|---|---|---|
| 가입 | Google Play Console 개발자 계정 (개인 · 조직). 본인 인증(신분증) 필요, 조직은 D-U-N-S 번호 필요 | Apple Developer Program (개인 · 조직). Apple 계정에 2단계 인증 필요, 조직은 D-U-N-S 번호 필요 |
| 등록 비용 | 한 번만 25 USD (가입 화면에서 금액 확인) | **매년** 99 USD (나라별 현지 통화). 인증된 교육기관 · 비영리 단체는 면제 신청 가능 |
| 필요한 컴퓨터 | Windows 가능 (이 PC 에서 됨) | **Mac + Xcode 필수** (Windows 에서는 iOS 빌드 · 업로드 불가) |
| 올리는 파일 | `.aab` (Android App Bundle), 내 업로드 키로 서명 | `.ipa`, Xcode 의 인증서 · 프로비저닝으로 서명 |
| 요구 버전 | 새 앱은 Android 16 (API 36) 이상을 목표로 (지금 Flutter 기본값 36 → 충족) | 애플이 정한 최신 Xcode · iOS SDK 로 빌드 (해마다 올라감) |
| 출시 전 테스트 | **2023-11-13 뒤에 만든 개인 계정**은 비공개 테스트에 **12명 이상이 14일 연속** 참여해야 프로덕션(정식) 신청 가능 | TestFlight 테스트는 선택. 심사(App Review) 통과 필요 |
| 개인정보 | 처리방침 URL + "데이터 보안" 양식 | 처리방침 URL + "앱 개인정보 보호"(App Privacy) 항목 |
| 계정 삭제 | 앱에서 가입할 수 있으면 **앱 안과 웹에서 계정 삭제 요청** 방법 필요 | 앱에서 가입할 수 있으면 **앱 안에서 계정 삭제** 시작 가능해야 함 |

## 2. 두 스토어 공통 준비 (이 프로젝트 기준)

| 할 일 | 바당올레의 지금 상태 |
|---|---|
| 앱 이름 | 안드로이드 `android:label` 을 "바당올레" 로 바꿈 ✅ |
| 패키지 이름(앱 ID) — **한 번 올리면 못 바꿈** | `com.goldmagnet.jeju_hanbakwi` (바꾸려면 첫 업로드 전에) |
| 버전 | `app/pubspec.yaml` 의 `version: 1.0.0+1`. 올릴 때마다 `+` 뒤 숫자(빌드 번호)를 1씩 올림 |
| 앱 아이콘 | ⏳ 아직 Flutter 기본 아이콘. 512×512(플레이) · 1024×1024(앱 스토어) 그림을 만들어 바꿈 |
| 서버 주소 | `app/env.json` 의 `API_URL` 을 배포 서버(`https://jeju-hanbakwi-api-nine.vercel.app`)로. localhost 로 빌드하면 휴대폰에서 안 됨 |
| 구글 로그인 돌아오는 주소 | 안드로이드는 딥링크 `com.goldmagnet.jejuhanbakwi://login-callback` (Supabase 의 Redirect URLs 에 있어야 함) |
| 개인정보 처리방침 URL | `https://jeju-hanbakwi-web-five.vercel.app/privacy` (운영 배포 뒤) — 원문 [privacy.md](privacy.md) |
| 가입 전 동의 | ✅ 로그인 전에 수집·이용 동의 창 (웹 · 앱 같음) |
| 계정 삭제 | ✅ 앱 안(화면 아래 · 바당 도우미의 "계정 삭제")과 웹 `https://jeju-hanbakwi-web-five.vercel.app/account` (운영 배포 뒤)에서 직접 탈퇴 — 서버 `DELETE /me` |
| 스크린샷 · 소개 글 | 휴대폰 화면 2장 이상, 짧은 설명(80자) · 자세한 설명. "학습용 결과물(공식 안내 아님)"을 설명에도 적음 |
| 만 14세 미만 | 동의서에서 가입을 막았으므로, 스토어의 "대상 연령"도 만 14세 미만을 대상으로 하지 않는다고 적음 |

## 3. 구글 플레이에 올리기 (Windows 에서 가능)

### 3-1. 개발자 계정 만들기
1. <https://play.google.com/console> 에서 개발자 계정 만들기 → 개인/조직 고르기 → 등록비 결제 → 본인 인증.
2. 개인 계정이면 아래 3-5 의 **비공개 테스트 12명 · 14일**을 미리 계획합니다. (친구 · 같은 반 사람들의 구글 계정 이메일을 모아 둠)

### 3-2. 업로드 키 만들기 (처음 한 번)
스토어에 올리는 파일에 서명하는 키입니다. **잃어버리면 앱을 고칠 수 없으니** 저장소 밖에 두고 따로 백업합니다.

```powershell
New-Item -ItemType Directory -Force "$HOME\keys"
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$HOME\keys\badang-upload.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

비밀번호를 두 번 묻습니다. 그 비밀번호는 다른 곳에 적지 말고 아래 파일에만 넣습니다.

### 3-3. 키 정보 파일 (`app/android/key.properties`)
[`app/android/key.properties.example`](../app/android/key.properties.example) 을 `key.properties` 로 복사하고 값을 채웁니다.
이 파일과 `.jks` 는 `.gitignore` 에 있어 git 에 올라가지 않습니다.

```powershell
Copy-Item app\android\key.properties.example app\android\key.properties
notepad app\android\key.properties
```

`app/android/app/build.gradle.kts` 가 이 파일이 있으면 업로드 키로, 없으면 디버그 키로 서명합니다. (플레이는 디버그 키로 서명한 파일을 받지 않음)

### 3-4. 올릴 파일 만들기
`app/env.json` 이 배포 서버 주소인지 확인한 뒤:

```powershell
cd app
flutter build appbundle --release --dart-define-from-file=env.json
```

결과: `app/build/app/outputs/bundle/release/app-release.aab`

### 3-5. Play Console 에서
1. **앱 만들기**: 이름 "바당올레", 기본 언어 한국어, 앱(게임 아님), 무료.
2. **앱 설정** (대시보드의 할 일 목록을 차례대로):
   - 개인정보처리방침 URL
   - 앱 액세스 권한: 로그인해야 쓰는 기능(저장 · 찜 · 바당 도우미)이 있으니 심사용 안내를 적음
   - 광고: 없음
   - 콘텐츠 등급 설문
   - 타겟층: 만 14세 이상
   - **데이터 보안**: 수집 = 이메일 주소 · 이름 · 사용자 ID · 앱 활동(저장한 코스 · 찜 · 사용 횟수). 전송 중 암호화 = 예(HTTPS). 삭제 요청 방법 = 앱 안 "계정 삭제" + 웹 삭제 주소 `…/account` (플레이 콘솔의 "계정 삭제 URL" 칸에 이 주소)
3. **스토어 등록정보**: 앱 아이콘 512×512, 그래픽 이미지 1024×500, 휴대폰 스크린샷 2장 이상, 설명.
4. **비공개 테스트** 트랙을 만들고 `.aab` 를 올림 → 테스터 이메일 목록 추가 → 참여 링크를 테스터에게 보냄.
   - 개인 계정은 **12명 이상이 14일 동안 계속 참여** 해야 다음 단계가 열립니다. 중간에 나가면 기간이 다시 셀 수 있습니다.
5. 14일이 지나면 대시보드에서 **프로덕션 액세스 신청** → 테스트 때 받은 의견 등을 적음 → 승인 뒤 프로덕션 출시 → 심사 (며칠 걸릴 수 있음).
6. 고칠 때마다 `pubspec.yaml` 의 빌드 번호를 올리고 3-4 부터 다시.

## 4. 앱 스토어에 올리기 (Mac 필요)

이 저장소에는 아직 `app/ios/` 폴더가 없습니다. Mac 에서 시작합니다.

1. Mac 에 Xcode(App Store 에서 설치)와 Flutter 설치, 저장소 받기.
2. iOS 폴더 만들기: `cd app` → `flutter create --platforms=ios .` → `flutter pub get`
3. **Apple Developer Program 가입** (<https://developer.apple.com/programs/enroll/>, 매년 99 USD). 승인까지 하루~며칠.
4. Xcode 로 `app/ios/Runner.xcworkspace` 열기 → Runner → Signing & Capabilities → Team 고르기, Bundle Identifier 정하기 (예: `com.goldmagnet.jejuhanbakwi`, **한 번 올리면 못 바꿈**).
5. 구글 로그인 딥링크를 iOS 에도 등록: `ios/Runner/Info.plist` 의 URL Types 에 `com.goldmagnet.jejuhanbakwi` 스킴 추가.
6. **App Store Connect** (<https://appstoreconnect.apple.com>) → 나의 앱 → 새로운 앱 (같은 Bundle ID).
   - 앱 개인정보 보호: 3-5 의 데이터 보안과 같은 내용
   - 개인정보 처리방침 URL, 연령 등급, 스크린샷(필요한 화면 크기는 App Store Connect 안내대로), 설명
7. 빌드와 업로드:
   ```bash
   cd app
   flutter build ipa --release --dart-define-from-file=env.json
   ```
   나온 `build/ios/ipa/*.ipa` 를 Apple 의 **Transporter** 앱으로 올리거나, Xcode → Product → Archive → Distribute App.
8. **TestFlight** 로 내 아이폰에서 먼저 확인 → 심사 제출 → 통과하면 출시.

애플 심사에서 이 프로젝트가 걸릴 수 있는 것:
- **로그인 방식**: 구글 같은 다른 회사 로그인만 있으면, 애플이 정한 조건을 갖춘 로그인(예: "Apple 로 로그인")도 함께 넣어야 할 수 있습니다 (심사 지침 4.8).
- **계정 삭제**: 앱 안에서 계정 삭제를 시작할 수 있어야 합니다 (심사 지침 5.1.1(v)).
- **최소 기능**: 웹사이트를 감싼 것처럼 보이면 거절될 수 있습니다. 바당올레는 Flutter 로 직접 그린 화면이라 괜찮지만, 설명과 스크린샷에 앱 기능(지도 · 코스 · 저장)을 잘 보여 줍니다.

## 5. 이 저장소에서 해 둔 것 · 사람이 할 일

| 항목 | 상태 |
|---|---|
| 안드로이드 앱 이름 "바당올레" | ✅ |
| 업로드 키가 있으면 그 키로 서명하는 설정 (`build.gradle.kts`, `key.properties.example`) | ✅ 시험용 키로 `.aab` 를 만들어 그 키로 서명된 것을 확인 (시험 키는 지움) |
| `flutter build appbundle` | ✅ 이 PC 에서 성공 (54MB) |
| 목표 API 수준 36 | ✅ Flutter 기본값 |
| 앱 아이콘 · 스토어 그림 · 스크린샷 | ⏳ 사람이 만들기 |
| 앱 안 계정 삭제 · 웹 삭제 요청 페이지 | ✅ 코드 · 테스트 (2026-12-04) / ⏳ 로그인한 상태에서 실제로 지워 보기 · 운영 배포 |
| 개발자 계정 가입 · 결제 · 본인 인증 | ⏳ 사람이 직접 (결제 · 신분증) |
| 비공개 테스터 12명 · 14일 | ⏳ 사람이 모집 |
| iOS (`ios/` 폴더, 서명, 업로드) | ⏳ Mac 필요 |

## 6. 공식 문서

- 구글 플레이: [새 개인 개발자 계정의 테스트 요구사항](https://support.google.com/googleplay/android-developer/answer/14151465) · [목표 API 수준 요구사항](https://support.google.com/googleplay/android-developer/answer/11926878) · [Play Console](https://play.google.com/console)
- 애플: [Apple Developer Program](https://developer.apple.com/programs/) · [가입 도움말](https://developer.apple.com/support/enrollment/) · [App Review 심사 지침](https://developer.apple.com/app-store/review/guidelines/)
- Flutter: [Android 출시](https://docs.flutter.dev/deployment/android) · [iOS 출시](https://docs.flutter.dev/deployment/ios)
