// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  // 바당 = 바다, 올레 = 큰길에서 집으로 드는 좁은 길(제주어). "바닷길을 따라 걷고 도는 제주" 라는 뜻.
  // 로고는 components/BrandLogo.tsx (제주 섬 + 한라산 + 바닷길).
  name: "바당올레",
  tagline: "바당길 따라 걷는 제주",
  description: "제주의 해변, 해안 명소, 포구와 바닷가 맛집을 찾고 해안 코스를 짜 보세요.",
  // 모든 화면 아래에 보이는 문구. 이 서비스는 수업에서 만든 결과물이라 공식 관광 안내가 아닙니다.
  disclaimer: "학습용 결과물(공식 안내 아님)",
  disclaimerDetail: "운항 시간·요금·개방 여부는 자주 바뀌니 각 장소의 공식 안내 링크에서 확인하세요.",
  // 참고자료 출처 (트윈쉽스 · 2026 제주대 콘텐츠AI 부트캠프 기업 과제)
  reference: "참고: 트윈쉽스 「제주 해안 관광, 미리 보고 즐기기」 참고자료(학습용)",
};

// 계정 삭제 · 탈퇴 (/account, docs/api.md 의 DELETE /me). 스토어 정책상 앱 · 웹 안에서 직접 탈퇴할 수 있어야 합니다.
export const ACCOUNT_TEXT = {
  link: "계정 삭제",
  pageTitle: "계정 삭제 (탈퇴)",
  intro: "바당올레 계정을 지우면 아래 기록이 모두 바로 지워지고 되돌릴 수 없어요.",
  deletes: [
    "구글 로그인으로 만든 바당올레 계정 (이메일 · 이름 · 프로필 사진 주소 · 구글 계정 식별자)",
    "저장한 바당길과 찜한 장소",
    "바당 도우미 사용 기록과 개인정보 동의 기록",
    "이 브라우저에 둔 동의 여부와 내 Gemini 키",
  ],
  keeps: "구글 계정 자체는 지워지지 않아요. 같은 구글 계정으로 다시 로그인하면 새로 가입돼요 (동의부터 다시).",
  signedInAs: (email: string) => `${email} 계정을 지워요`,
  // 실수로 누르지 않게 이 낱말을 직접 써야 버튼이 눌립니다.
  confirmWord: "탈퇴",
  confirmLabel: "확인을 위해 아래 칸에 '탈퇴' 라고 써 주세요.",
  button: "계정 지우기",
  busy: "지우는 중이에요...",
  error: "계정을 지우지 못했어요. 잠시 뒤 다시 시도해 주세요.",
  doneTitle: "계정을 지웠어요",
  doneBody: "그동안 바당올레를 써 주셔서 고마워요. 둘러보기와 코스 짜기는 로그인 없이 계속 쓸 수 있어요.",
  home: "처음 화면으로",
  loginTitle: "로그인하면 여기서 바로 지울 수 있어요",
  loginBody: "지울 계정을 확인하려고 구글로 로그인해요. 로그인한 뒤 이 화면으로 돌아와요.",
  loginButton: "구글로 로그인",
  notConfigured: "로그인 설정이 없어 이 화면에서는 지울 수 없어요.",
};

// 개인정보 처리방침 · 수집·이용 동의 (원문은 docs/privacy.md — 글을 바꾸면 그 문서와 version 을 함께 고칩니다)
// version 은 서버 api/services/consent.py 의 CONSENT_VERSION, 앱 brand.dart 의 PrivacyText.version 과 같아야 합니다.
type PrivacyTable = { head: string[]; rows: string[][] };
type PrivacySection = { heading: string; paragraphs?: string[]; table?: PrivacyTable };

const CONSENT_TABLE: PrivacyTable = {
  head: ["항목", "목적", "보유 기간"],
  rows: [
    ["이메일, 이름, 프로필 사진 주소, 구글 계정 식별자", "본인 확인, 로그인 유지", "탈퇴(삭제 요청) 때까지"],
    ["저장한 바당길, 찜한 장소, 바당 도우미 사용 시각·횟수, 동의 기록", "저장·찜·챗봇 기능 제공, 사용 횟수 제한", "탈퇴(삭제 요청) 때까지"],
  ],
};

export const PRIVACY_TEXT = {
  version: "2026-12-04",
  link: "개인정보 처리방침",
  // 로그인 전 동의 창
  dialogTitle: "가입 · 로그인 전에 확인해 주세요",
  dialogIntro: "바당올레는 구글 로그인으로 가입할 때 아래와 같이 개인정보를 수집·이용합니다.",
  afterIntro: "개인정보 수집·이용 동의 기록이 아직 없어요. 계속 쓰려면 아래 내용을 확인하고 동의해 주세요.",
  consentTable: CONSENT_TABLE,
  refuse:
    "동의를 거부할 수 있어요. 거부하면 가입(로그인)할 수 없고 저장 · 찜 · 바당 도우미를 쓸 수 없지만, 둘러보기와 코스 짜기는 그대로 쓸 수 있어요.",
  overseas: "데이터는 Supabase · Vercel · Google(미국 회사)에 맡겨 처리하며, 바당 도우미 질문은 Google Gemini 로 보내져요.",
  checks: { collect: "[필수] 개인정보 수집·이용에 동의합니다.", age14: "[필수] 만 14세 이상입니다." },
  full: "처리방침 전문 보기",
  agreeLogin: "동의하고 구글로 계속",
  agreeAfter: "동의하고 계속",
  cancel: "취소",
  declineAfter: "동의하지 않고 로그아웃",
  saveError: "동의를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.",
  // /privacy 화면
  pageTitle: "개인정보 처리방침",
  effective: "시행일 2026년 12월 4일 · 동의서 버전 2026-12-04",
  notice: "학습 프로젝트용으로 간단히 만든 문서이며 법률 검토를 받지 않았습니다.",
  sections: [
    {
      heading: "1. 처리하는 개인정보와 목적",
      table: {
        head: ["구분", "항목", "목적", "보유 기간"],
        rows: [
          ["회원 가입·로그인 (필수)", "구글 계정의 이메일, 이름(닉네임), 프로필 사진 주소, 구글 계정 식별자", "본인 확인, 로그인 유지, 내 기록 구분", "회원 탈퇴(삭제 요청) 때까지"],
          ["서비스 이용 기록 (필수)", "저장한 바당길(이름 · 장소 순서), 찜한 장소, 바당 도우미 사용 시각·횟수, 동의 기록(버전 · 시각)", "저장·찜 기능 제공, 무료 사용 횟수와 과다 호출 제한, 동의 사실 확인", "회원 탈퇴(삭제 요청) 때까지"],
          ["바당 도우미 대화 (쓸 때만)", "입력한 질문과 앞 대화", "답 만들기 (Google Gemini 에 보냄)", "서비스 서버에는 저장하지 않음"],
          ["기기에만 저장", "동의 여부, 이용자가 넣은 자기 Gemini 키", "다시 묻지 않기, 내 키로 챗봇 쓰기", "이용자가 지울 때까지"],
        ],
      },
      paragraphs: ["로그인 없이 둘러보기 · 추천코스 · 나만의 바당길 만들기(저장 제외)는 개인정보를 받지 않습니다."],
    },
    { heading: "2. 만 14세 미만", paragraphs: ["만 14세 미만은 가입할 수 없습니다. (법정대리인 동의 절차를 두지 않았기 때문)"] },
    { heading: "3. 제3자 제공", paragraphs: ["이용자의 개인정보를 제3자에게 제공하지 않습니다. 법령에 따른 요구가 있을 때는 예외로 합니다."] },
    {
      heading: "4. 처리 위탁과 국외 이전",
      paragraphs: [
        "서비스를 운영하려고 아래 회사의 서비스를 씁니다. 모두 국외(미국) 회사이며, 서비스 이용 중 네트워크로 그때그때 전송됩니다.",
        "국외 이전을 원하지 않으면 가입하지 않거나 탈퇴할 수 있습니다. 이 경우 저장 · 찜 · 바당 도우미를 쓸 수 없습니다.",
        "지도 그림은 OpenStreetMap 서버에서 받아 오므로, 그 과정에서 그 서버가 접속 IP 를 볼 수 있습니다.",
      ],
      table: {
        head: ["받는 자", "나라", "이전 항목", "목적"],
        rows: [
          ["Supabase Inc.", "미국 (데이터는 서울 지역 서버에 저장)", "1.의 회원 정보와 이용 기록", "데이터베이스 · 로그인"],
          ["Vercel Inc.", "미국 (서버는 서울 지역에서 실행)", "접속 기록(IP, 요청 시각), 요청 내용", "웹·서버 호스팅"],
          ["Google LLC", "미국", "구글 로그인 정보 / 바당 도우미 질문과 앞 대화", "로그인 인증 / AI 답 만들기"],
        ],
      },
    },
    { heading: "5. 파기", paragraphs: ["보유 기간이 끝나거나 탈퇴(삭제 요청)하면 지체 없이 데이터베이스에서 지웁니다. 학습 프로젝트가 끝나면 모든 개인정보를 지웁니다."] },
    {
      heading: "6. 이용자의 권리",
      paragraphs: [
        "언제든지 자기 개인정보의 열람 · 정정 · 삭제 · 처리 정지와 동의 철회를 요청할 수 있습니다.",
        "저장한 바당길과 찜은 화면에서 바로 지울 수 있고, 계정 전체 삭제(탈퇴)는 웹 · 앱 화면 아래의 “계정 삭제”에서 직접 할 수 있습니다 (웹 주소 /account). 탈퇴하면 계정과 모든 이용 기록을 바로 지웁니다.",
      ],
    },
    {
      heading: "7. 안전성 확보 조치",
      paragraphs: [
        "비밀 키는 서버에만 두고, 화면은 서버를 거쳐서만 데이터를 읽고 씁니다.",
        "서버는 로그인 토큰으로 확인한 본인 기록만 읽고 씁니다. 통신은 HTTPS 로 암호화합니다.",
      ],
    },
    {
      heading: "8. 개인정보 보호책임자 · 문의",
      paragraphs: [
        "책임자: 바당올레 운영자 (학습 프로젝트)",
        "문의: https://github.com/minjikang850-star/jeju-hanbakwi/issues",
        "개인정보 침해 신고: 개인정보침해신고센터 (국번 없이 118, https://privacy.kisa.or.kr)",
      ],
    },
    { heading: "9. 바뀌는 경우", paragraphs: ["이 방침이 바뀌면 화면에 알리고, 수집 항목이나 목적이 바뀌면 다시 동의를 받습니다."] },
  ] as PrivacySection[],
} as const;

// 공식 안내·주의 문구 (lib/official.ts 의 표와 함께 씀)
export const GUIDE_TEXT = {
  // "요금은/시간은" 처럼 받침에 따라 조사가 바뀌지 않도록, 조사 없이 "앞말: 목록" 모양으로 씁니다.
  needsPrefix: "공식 안내에서 확인하세요:",
  cautions: {
    해녀: "해녀 작업장·마을어장이에요. 바다 체험은 눈으로! 전복·소라 등은 주인이 있어 따면 안 돼요. 보기만 하고 들어가지 마세요.",
    보호구역: "보호구역이에요. 정해진 길로만 다니고, 돌·화석을 만지거나 가져가지 말고 보기만 해 주세요.",
  },
} as const;

// 바뀌는 정보를 확인하는 공식 링크 (트윈쉽스 참고자료 1절). 모든 화면 아래와 챗봇 답에 씁니다.
export const OFFICIAL_LINKS = {
  heading: "바뀌는 정보는 여기서 확인",
  items: [
    { label: "배 운항현황 (한국해양교통안전공단)", url: "https://komsa.or.kr/prog/pssgCurState/kor/sub03_0202/list.do?jbcd=G" },
    { label: "바다 날씨 (기상청)", url: "https://www.weather.go.kr/w/ocean/forecast/sea-forecast.do" },
    { label: "관광지 운영 안내 (비짓제주)", url: "https://www.visitjeju.net/" },
    { label: "일출·일몰 시각 (한국천문연구원)", url: "https://astro.kasi.re.kr/life/pageView/9" },
  ],
} as const;

// 장소 상세에 붙이는 안전 문구 (트윈쉽스 참고자료 3.7 "꼭 넣어 줄 안전 문구"). 어디에 붙일지는 lib/official.ts 의 safetyFor
export const SAFETY_TEXT = {
  결항: {
    body: "배는 날씨 때문에 갑자기 안 뜰 수 있어요. 신분증을 챙기고, 운항은 공식 링크에서 확인하세요.",
    link: OFFICIAL_LINKS.items[0],
  },
  물가: {
    body: "갯바위·포구에 가기 전에 물때와 바다 날씨를 확인하고, 카약·스노클링은 구명조끼 필수. 위급하면 119.",
    link: OFFICIAL_LINKS.items[1],
  },
} as const;

// 이야기 한 꼭지: 제주 해녀 (트윈쉽스 참고자료 3.6). 이어지는 장소와 한 줄은 lib/story.ts
export const STORY_TEXT = {
  eyebrow: "바당 이야기 한 꼭지",
  title: "바당을 일구는 사람들, 제주 해녀",
  body: [
    "산소통 없이 바다에 들어가 해산물을 캐는 제주 해녀 문화는 2016년 유네스코 인류무형문화유산에 올랐어요.",
    "물질을 마친 해녀들은 해안의 돌울타리 '불턱'에서 몸을 녹이고 쉬었어요. 바당올레를 걷다 포구에서 해녀를 만나면, 그 바다가 누군가의 일터라는 걸 떠올려 주세요.",
  ],
  rules: [
    "해녀의 일은 생업이에요. 작업을 찍을 때는 먼저 동의를 받아 주세요.",
    "해녀 작업장·마을어장·불턱은 보기만 하고 들어가거나 채취하지 않아요.",
  ],
  placeNoteTitle: "해녀 이야기",
  sourceLabel: "출처:",
  sources: [
    { label: "UNESCO 제주 해녀 문화", url: "https://ich.unesco.org/en/RL/culture-of-jeju-haenyo-women-divers-01068" },
    { label: "제주특별자치도 해녀", url: "https://www.jeju.go.kr/haenyeo/index.htm" },
  ],
} as const;

// 메인(해안·포구) 화면 문구
export const COAST_TEXT = {
  menu: "바다 둘러보기",
  eyebrow: "바당길 따라 걷는 제주",
  // 제주어(제주 방언): 바당 = 바다, 가젠 = 가려고, 마씸 = 요(높임). 아래 titleMeaning 으로 표준어 뜻을 함께 보여 줍니다.
  title: "오늘은 어느 바당 가젠 마씸?",
  titleMeaning: "제주어로 “오늘은 어느 바다로 갈까요?”",
  subtitle: "제주의 바다를 발견하고, 나만의 바당길을 만들어 보세요",
  searchLabel: "해안·포구 검색",
  searchPlaceholder: "어디로 떠나고 싶으세요?",
  searchButton: "검색하기",
  themesHeading: "테마로 떠나는 바다",
  // 테마 배너. tag 는 데이터에 있는 해시태그여야 합니다 (coast.test.ts 가 검사).
  themes: [
    // 트윈쉽스 참고자료 3절의 분류 7가지 + 일출·일몰 = 8개(4개씩 2줄). tag 는 모든 장소에 붙인 테마 태그와 같아야 합니다 (coast.test.ts 가 검사).
    { tag: "배·물 체험", title: "배 타고 보는 바다", body: "도항선·유람선·잠수함·요트", tone: "primary" },
    { tag: "물가 체험", title: "바다에 발 담그기", body: "해수욕·카약·스노클링", tone: "secondary" },
    { tag: "해녀", title: "해녀가 일구는 바다", body: "물질하는 포구와 해녀 밥상", tone: "haenyeo" },
    { tag: "지질·풍경", title: "화산이 빚은 해안", body: "절벽·주상절리·해안길 풍경", tone: "ink" },
    // 일출·일몰: 참고자료 분류 밖이지만 바당올레가 원래 보여 주던 테마 (태그 "일출"·"노을" 이 있는 곳)
    { tag: "일출·일몰", title: "일출·일몰 예쁜 바다", body: "해 뜨는 동쪽, 노을 지는 서쪽", tone: "sunset" },
    { tag: "이야기", title: "바다에 깃든 이야기", body: "신화·테우·도대불·원담", tone: "stone" },
    { tag: "생태", title: "바다 생명 만나기", body: "철새·문주란·돌고래·산호", tone: "sea" },
    { tag: "포구·맛집", title: "포구와 바다 밥상", body: "한식·회·중식·일식·카페", tone: "sand" },
  ],
  themeCta: "보러 가기",
  areasHeading: "권역별로 둘러보기",
  resultsHeading: "제주 바다 모아 보기",
  tagsHeading: "이런 바다는 어때요?",
  // 메인 아래 섹션 제목 (lib/coast.ts 의 sectionOf 로 나눔). 카드 왼쪽 위 작은 표시는 키 이름(물놀이 · 배 타기 …)
  sections: {
    물놀이: "물놀이하기 좋은 해변",
    "배 타기": "배 타고 나가는 바다",
    "해안 절경": "걸으며 보는 해안 절경",
    "포구·이야기": "포구 마을과 바다 이야기",
    맛집: "바닷가 맛집과 카페",
  },
  // 섹션 오른쪽 "전체보기": 가로 줄 ↔ 모든 곳을 바둑판으로
  viewAll: "전체보기",
  viewLess: "접기",
  courseLink: "이 바다들로 코스 짜기",
  empty: "고른 조건에 맞는 곳이 없어요.",
  loading: "바다 정보를 불러오는 중이에요...",
  error: "해안 정보를 불러오지 못했어요.",
  errorHint: "서버가 꺼져 있거나 인터넷 연결이 끊겼을 수 있어요.",
} as const;

// 메인 배너 사진: 에메랄드 물빛 제주 바다에서 노는 사람들. 사용자가 후보 20장 중 고름(9번).
// Unsplash 라이선스: 허락·출처 표시 없이 무료로 쓸 수 있음(원본 그대로 되파는 것만 금지). 그래도 출처를 배너에 적습니다.
// 바꾸려면 여기만 고치세요. (주소는 next.config.ts 가 허용한 위키미디어·Unsplash 주소여야 함 — coast.test.ts 가 검사)
// 메인 배너 아래 "오늘의 바당 추천" (docs/api.md 의 GET /coast/today). 주제 제목 · 이유 글은 서버가 정합니다.
export const TODAY_TEXT = {
  eyebrow: "오늘의 바당 추천",
  heading: "오늘 어울리는 바다",
  situationLabel: "지금 제주 상황",
  open: (count: number) => `추천 장소 ${count}곳 보기`,
  back: "메인으로",
  loading: "지금 제주 날씨와 시간에 맞는 바다를 고르는 중이에요...",
  error: "오늘의 추천을 불러오지 못했어요.",
  retry: "다시 시도",
  empty: "지금 추천할 곳이 없어요. 아래에서 둘러보세요.",
  sourcePrefix: "추천 근거:",
} as const;

// 지금 바다 상태 (GET /coast/sea). 단계 코드 → 문구
export const SEA_TEXT = {
  placeHeading: (area: string) => `${area} 바다 지금`,
  wave: "파도",
  temp: "수온",
  tide: "물때",
  level: { calm: "잔잔", moderate: "보통", high: "높음", rough: "거침" },
  levelTip: {
    calm: "물놀이 · 스노클링하기 좋은 바다예요.",
    moderate: "가벼운 물놀이는 괜찮아요. 아이와는 얕은 곳에서.",
    high: "파도가 높아요. 물놀이는 피하고 바다 구경 위주로.",
    rough: "바다가 거칠어요. 갯바위 · 방파제 · 물놀이는 피하세요.",
  },
  feel: { cold: "차가움", cool: "선선", warm: "따뜻" },
  tideTrend: { rising: "물 들어오는 중", falling: "물 빠지는 중" },
  high: "만조",
  low: "간조",
  tideUnknown: "물때는 국립해양조사원 바다누리에서 확인하세요.",
  source: (time: string, from: string) => `${time} 기준 · ${from} (물때는 예측 추정)`,
  tideLink: "공식 물때 보기",
} as const;

export const HERO_IMAGE = {
  src: "https://images.unsplash.com/photo-1654784229968-b57e492882b4?w=2000&q=80",
  caption: "에메랄드빛 제주 바다",
  author: "Jieun Lim",
  license: "Unsplash",
  page: "https://unsplash.com/photos/Jk5gUfIaiu4",
} as const;

// 장소 상세 화면(/coast/[id]) 문구
export const PLACE_TEXT = {
  back: "바다 둘러보기로 돌아가기",
  basicHeading: "기본 정보",
  travelHeading: "여행할 때 알아 두세요",
  mapHeading: "지도",
  nearbyHeading: "가까운 곳",
  nearbyNote: "직선거리",
  openMap: "카카오맵에서 보기",
  directions: "여기까지 길찾기",
  course: "나만의 바당길에 추가하기",
  notFound: "이 장소를 찾을 수 없어요.",
  // 여행 정보 (서버 GET /coast/{id}/info → 한국관광공사). 순서는 lib/place.ts 의 TRAVEL_FIELD_KEYS
  infoLabels: {
    hours: "운영시간",
    closed: "쉬는 날",
    fee: "입장료",
    parking: "주차",
    restroom: "화장실",
    shower: "샤워장",
    pet: "반려동물",
    stroller: "유모차",
    wheelchair: "휠체어",
    family: "아이 편의",
    contact: "문의",
  },
  infoShops: "여러 가게가 모인 곳이라 운영시간·주차·반려동물 동반 등은 가게마다 달라요.",
  infoNone: "한국관광공사 공식 관광정보에 등록되지 않은 곳이라 주차·운영시간 등은 아직 없어요.",
  infoLoading: "공식 여행 정보를 불러오는 중이에요...",
  infoError: "공식 여행 정보를 지금 불러오지 못했어요.",
  infoSource: "출처: ", // 뒤에 서버가 준 source (한국관광공사 TourAPI 또는 카카오맵) 를 붙입니다
  // 일출·일몰 (서버 GET /coast/sun → 한국천문연구원)
  sunHeading: { 일출: "일출 명소", 일몰: "일몰 명소" },
  sunTimeLabel: { 일출: "오늘 일출", 일몰: "오늘 일몰" },
  sunSource: "한국천문연구원 공식 값 · 제주 기준 (동·서 끝은 몇 분 다를 수 있어요)",
  sunLoading: "공식 일출·일몰 시각을 불러오는 중이에요...",
  sunError: "공식 일출·일몰 시각을 지금 불러오지 못했어요. 한국천문연구원 사이트에서 확인하세요.",
  sunLink: "한국천문연구원에서 장소별 시각 확인",
} as const;

// 찜한 곳(♥) 문구. 장소 상세 기본 정보의 하트, 나만의 바당길 지도. 저장은 docs/api.md 의 /me/saved-places
export const SAVED_TEXT = {
  save: "찜하기",
  saved: "찜했어요",
  loginToSave: "로그인하고 찜하기",
  error: "찜을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.",
  heading: "찜한 곳",
  mapLegend: "♥ 찜한 곳은 지도에 하트로 보여요.",
  empty: "아직 찜한 곳이 없어요. 장소 기본 정보의 ♥ 로 찜해 보세요.",
  loginHint: "로그인하면 장소 기본 정보에서 찜한 곳(♥)이 이 지도에 보여요.",
  loading: "찜한 곳을 불러오는 중이에요...",
  loadError: "찜한 곳을 불러오지 못했어요.",
} as const;

// 이동수단(자차 · 대중교통 · 도보). 추천코스와 나만의 바당길이 함께 씁니다. 시간 계산은 lib/course.ts · 서버 GET /coast/route
export const TRAVEL_TEXT = {
  label: "어떻게 이동해요?",
  modes: { car: "자차", transit: "대중교통", walk: "도보" },
  move: { car: "차로", transit: "대중교통으로", walk: "걸어서" }, // "차로 약 12분"
  note: {
    car: "자차 시간에는 막히는 길·신호·주차가 빠져 있어요.",
    transit: "대중교통 시간은 어림값이에요. 버스 평균 시속 20km에 구간마다 기다리기 10분을 더했고, 1km 이하는 걸어서 잡았어요. 실제 배차는 길찾기에서 확인하세요.",
    walk: "걷는 시간은 시속 4km로 어림했어요.",
  },
} as const;

// 추천 코스 화면(/coast/course) 문구
export const COURSE_TEXT = {
  menu: "바당올레 추천코스",
  short: "추천코스", // 좁은 화면 하단 탭
  eyebrow: "바당길 따라 걷는 제주",
  title: "바당올레 추천코스",
  subtitle: "시간과 권역, 함께 가는 사람을 고르면 해안 명소, 포구, 맛집을 섬을 도는 순서로 이어 드려요.",
  companionLabel: "누구와 가요? (골라도 되고 안 골라도 돼요)",
  tasteLabel: "어떤 여행이 좋아요? (여러 개 골라도 돼요)",
  tasteHint: "취향을 고르면 아래에 자세한 해시태그가 나와요.",
  tagLabel: (taste: string) => `${taste} — 더 자세히 (여러 개, 안 골라도 돼요)`,
  clearTastes: "취향 모두 풀기",
  // 동행을 골랐을 때 코스 위에 보여 주는 안내. lib/course.ts 의 COMPANION_PREFS 와 뜻이 맞아야 합니다.
  companionHints: {
    혼자: "혼자 걷기 좋은 산책길·일출·바위 해안을 먼저 골랐어요.",
    친구와: "서핑·배 타기·해수욕처럼 함께 즐길 거리를 먼저 골랐어요.",
    연인과: "노을 보기 좋은 곳과 산책길, 바닷가 카페를 먼저 골랐어요.",
    "아이와 가족": "물놀이·배 타기·해녀 구경처럼 아이가 좋아할 곳과 버거·분식·해산물 식당을 먼저 골랐어요.",
    부모님과: "편하게 걷는 산책길·배 타기·노을과 회·해산물 식당을 먼저 골랐어요.",
  },
  reshuffle: "다른 코스 보기",
  share: "공유하기",
  shareTitle: "제주 바당길 추천 코스",
  copied: "코스 링크를 복사했어요. 받은 사람도 같은 조건의 코스를 볼 수 있어요.",
  copyFail: "링크를 복사하지 못했어요. 주소창의 주소를 복사해 보내 주세요.",
  mapLabel: "코스 지도",
  // 거리·시간의 근거 안내 (hooks/useRoadRoute 의 상태별)
  roadNote: {
    idle: "",
    loading: "실제 도로 거리를 확인하는 중이에요. 잠깐 직선거리로 어림한 값을 보여 드려요.",
    ready: "실제 도로 기준 거리·시간이에요(OpenStreetMap 도로 자료). 5분 단위로 넉넉히 잡았어요.",
    error: "실제 도로 정보를 불러오지 못해 직선거리로 어림했어요. 실제 거리는 더 길 수 있으니 각 구간의 길찾기로 확인하세요.",
  },
  empty: "이 조건으로는 코스를 만들 곳이 없어요. 권역을 바꿔 보세요.",
  notice: "학습용 임시 데이터로 만든 예시 일정입니다. 영업시간·물때는 방문 전에 꼭 확인하세요.",
} as const;

// 나만의 바당길 만들기 화면(/coast/my) 문구. 저장·공유는 docs/api.md 의 /me/courses
export const MY_COURSE_TEXT = {
  menu: "나만의 바당길 만들기",
  short: "나만의 바당길",
  eyebrow: "내가 고른 바다로 잇는 하루",
  title: "나만의 바당길 만들기",
  subtitle: "지도나 검색에서 가고 싶은 곳을 골라 코스에 넣고, 순서를 바꿔 보세요. 이동거리와 예상 소요시간을 바로 계산해 드려요.",
  mapLabel: "장소 고르는 지도",
  mapHint: "점을 누르면 장소 정보와 '코스에 넣기' 버튼이 나와요. 점 색은 장소 종류예요. 마우스 휠로 확대·축소해요.",
  legendLabel: "지도 점 색",
  detail: "자세히 보기",
  searchLabel: "장소 찾기",
  searchPlaceholder: "이름이나 동네로 찾기 (예: 함덕, 포구, 횟집)",
  add: "코스에 넣기",
  remove: "코스에서 빼기",
  added: "코스에 있음",
  full: "코스는 10곳까지 넣을 수 있어요.",
  noResult: "찾는 장소가 없어요. 다른 말로 찾아 보세요.",
  listTitle: "내 코스",
  emptyCourse: "아직 고른 곳이 없어요. 지도나 검색에서 가고 싶은 곳을 넣어 보세요.",
  up: "앞으로",
  sortNear: "가까운 순서로 정리",
  sortHint: "첫 장소는 그대로 두고, 나머지를 동선이 짧아지게 바꿔요.",
  sorted: (before: number, after: number) => `직선 거리 ${before}km → ${after}km 로 줄였어요.`,
  alreadySorted: "이미 가까운 순서예요.",
  down: "뒤로",
  summary: { distance: "총 이동거리", drive: "이동 시간", stay: "머무는 시간", total: "예상 소요시간" },
  stayNote: "처음에는 오전 9시 출발, 해변·명소·맛집 1시간 · 포구 40분 머무는 것으로 어림했어요. 출발 시각과 머무는 시간은 바꿀 수 있어요.",
  startLabel: "출발 시각",
  stayLabel: (title: string) => `${title} 머무는 시간`,
  stayUnit: (minutes: number) => (minutes >= 60 && minutes % 60 === 0 ? `${minutes / 60}시간` : minutes > 60 ? `${Math.floor(minutes / 60)}시간 ${minutes % 60}분` : `${minutes}분`),
  resetTimetable: "시간표 처음대로",
  titleLabel: "코스 이름",
  titlePlaceholder: "예: 동쪽 바다 하루",
  defaultTitle: "나만의 바당길",
  save: "저장하기",
  saving: "저장하는 중...",
  saved: "저장했어요. 아래 '저장한 바당길'에서 다시 열 수 있어요.",
  loginToSave: "구글로 로그인하고 저장하기",
  share: "공유하기",
  copied: "공유 링크를 복사했어요. 받은 사람은 로그인 없이 볼 수 있어요.",
  copyFail: "링크를 복사하지 못했어요. 주소창의 주소를 복사해 보내 주세요.",
  clear: "모두 비우기",
  savedTitle: "저장한 바당길",
  savedEmpty: "아직 저장한 바당길이 없어요.",
  savedLoading: "저장한 바당길을 불러오는 중이에요...",
  savedError: "저장한 바당길을 불러오지 못했어요.",
  savedMore: "더 보기",
  savedMoreLoading: "불러오는 중...",
  open: "열기",
  delete: "지우기",
  places: (n: number) => `${n}곳`,
  sharedNote: "공유받은 바당길이에요. 고쳐서 내 코스로 저장할 수 있어요.",
} as const;

// 바당 도우미 챗봇 화면(/chat) 문구. 챗봇이 하는 일은 docs/api.md 의 POST /coast/chat 표와 같습니다.
export const CHAT_TEXT = {
  menu: "바당 도우미",
  eyebrow: "제주 바다 여행 챗봇",
  title: "바당 도우미에게 물어보세요",
  subtitle: "바다 추천, 운영시간·주차 같은 공식 정보, 오늘 일출·일몰, 짧은 해안 코스까지 대화로 찾아 드려요.",
  // 챗봇이 하는 일마다 예시 하나. 누르면 바로 보냅니다.
  examples: [
    "아이랑 물놀이하기 좋은 동쪽 해변 알려줘",
    "성산일출봉 몇 시에 열어? 주차돼?",
    "오늘 일몰 몇 시야? 어디서 보면 좋아?",
    "서쪽 노을 반나절 코스 짜줘",
    "제주 해녀 이야기 들려줘. 어디서 만날 수 있어?",
  ],
  examplesLabel: "이렇게 물어보세요",
  followUpHint: "앞에서 말한 곳을 “거기 주차는?” 처럼 이어서 물어도 돼요.",
  inputLabel: "바당 도우미에게 보낼 말",
  placeholder: "예: 노을 보기 좋은 포구 알려줘",
  send: "보내기",
  sending: "바당 도우미가 답을 찾는 중이에요...",
  error: "바당 도우미가 지금 답하지 못했어요.",
  errorHint: "서버가 꺼져 있거나 AI 키가 없을 수 있어요. 잠시 뒤 다시 보내 주세요.",
  retry: "다시 보내기",
  reset: "새 대화",
  courseLabel: "추천 코스 (들르는 순서)",
  placesLabel: "답에 나온 곳",
  linksLabel: "공식 링크에서 확인하세요",
  sourcesLabel: "참고한 자료",
  tooLong: "500자까지 보낼 수 있어요.",
  // AI 답은 틀릴 수 있어서 늘 보여 주는 안내
  notice: "AI 가 만든 답이라 틀릴 수 있어요. 운영시간·물때·배 운항은 방문 전에 공식 안내에서 확인하세요.",
  // 로그인 · 무료 횟수 · 내 키 (docs/api.md 의 POST /coast/chat "로그인 · 사용량")
  loginTitle: "로그인하고 물어보세요",
  loginBody: "계정마다 무료로 3번 물어볼 수 있어요. 그 뒤에는 내 Gemini 키를 넣으면 계속 쓸 수 있어요.",
  loginNotConfigured: "로그인 설정이 아직 없어요. web/.env.local 에 Supabase 주소와 공개 키를 넣으면 로그인할 수 있어요.",
  loginButton: "구글로 로그인",
  signedInAs: (email: string) => `${email} 로 로그인함`,
  signOut: "로그아웃",
  quota: {
    today: (used: number, perDay: number) => `오늘 ${used}/${perDay}번`,
    ownKey: "내 키로 묻는 중",
    freeLeft: (left: number, limit: number) => `무료 ${left}번 남았어요 (전체 ${limit}번)`,
    freeUsedUp: (limit: number) => `무료 ${limit}번을 다 썼어요 · 내 키를 넣으면 계속 쓸 수 있어요`,
  },
  // 실패한 말풍선 문구 (lib/chat.ts 의 ChatFailure 마다)
  failures: {
    login: { title: "로그인이 필요해요.", hint: "로그인이 끝났거나 풀렸어요. 다시 로그인해 주세요." },
    free_limit: { title: "무료 3번을 다 썼어요.", hint: "아래 \"내 Gemini 키\" 에 키를 넣으면 계속 물어볼 수 있어요." },
    rate_limit: { title: "조금 천천히 물어봐 주세요.", hint: "1분에 5번, 하루 30번까지 물어볼 수 있어요." },
    bad_key: { title: "넣은 키를 쓸 수 없어요.", hint: "Google AI Studio 에서 키를 다시 확인하거나, 키를 지우고 다시 넣어 주세요." },
    down: { title: "바당 도우미가 지금 답하지 못했어요.", hint: "서버가 꺼져 있거나 AI 가 바빠요. 잠시 뒤 다시 보내 주세요." },
  },
  key: {
    title: "내 Gemini 키",
    body: "무료 3번을 다 쓴 뒤에는 내 키로 물어볼 수 있어요. 키는 Google AI Studio 의 API keys 화면에서 만들 수 있어요.",
    privacy: "키는 이 브라우저에만 저장되고, 물어볼 때만 서버로 보내져요. 서버는 키를 저장하지 않아요.",
    shared: "여럿이 쓰는 PC 에서는 넣지 마세요. 넣었다면 다 쓴 뒤 꼭 지워 주세요.",
    label: "Gemini API 키",
    save: "저장",
    saved: (masked: string) => `저장된 키: ${masked}`,
    savedNow: "저장했어요. 키 확인을 누르면 쓸 수 있는 키인지 볼 수 있어요.",
    check: "키 확인",
    checking: "확인하는 중...",
    clear: "키 지우기",
  },
} as const;

// 상단 메뉴·하단 탭에서 함께 쓰는 메뉴 목록. 메인(/)이 해안·포구 화면입니다.
// 관리자 화면(/admin) 문구. 관리자는 서버 환경변수 ADMIN_EMAILS 에 적힌 구글 계정입니다. (docs/api.md)
export const ADMIN_TEXT = {
  link: "관리자",
  pageTitle: "관리자 · 장소 관리",
  intro: "해안·포구·맛집 장소를 찾고, 더하고, 고치고, 숨길 수 있어요. 숨긴 곳은 지도 · 목록 · 바당 도우미에서 빠지고 언제든 되살릴 수 있어요.",
  loginTitle: "관리자 계정으로 로그인해 주세요",
  loginButton: "구글로 로그인",
  notConfigured: "이 환경에는 로그인 설정이 없어요. (web/.env.local)",
  checking: "관리자인지 확인하는 중이에요...",
  denied: "관리자만 쓸 수 있는 화면이에요.",
  deniedHint: (email: string | null) => `${email ?? "이 계정"} 은(는) 관리자로 등록되어 있지 않아요. 서버의 ADMIN_EMAILS 에 이메일을 넣어야 해요.`,
  checkError: "관리자인지 확인하지 못했어요.",
  searchLabel: "이름 · 주소로 찾기",
  searchPlaceholder: "예: 함덕, 해수욕장, 애월읍",
  search: "찾기",
  reset: "처음으로",
  all: "전체",
  area: "권역",
  kind: "종류",
  hiddenFilter: "보이기",
  hiddenOptions: { "": "전체", false: "보이는 곳", true: "숨긴 곳" },
  add: "새 장소 더하기",
  loading: "장소를 불러오는 중이에요...",
  loadError: "장소를 불러오지 못했어요.",
  empty: "조건에 맞는 장소가 없어요.",
  emptyHint: "검색어나 거르기를 바꿔 보세요.",
  more: "더 보기",
  moreLoading: "불러오는 중...",
  end: "마지막 장소까지 다 봤어요.",
  hiddenBadge: "숨김",
  sourceAdmin: "관리자가 더함",
  edit: "고치기",
  hide: "숨기기",
  restore: "되살리기",
  hideConfirm: (title: string) => `"${title}" 을(를) 숨길까요? 지도 · 목록 · 바당 도우미에서 빠지고, 저장된 바당길 · 찜에서도 안 보여요. 나중에 되살릴 수 있어요.`,
  hidden: (title: string) => `"${title}" 을(를) 숨겼어요.`,
  restored: (title: string) => `"${title}" 을(를) 되살렸어요.`,
  saved: (title: string) => `"${title}" 을(를) 저장했어요.`,
  added: (title: string) => `"${title}" 을(를) 더했어요.`,
  noChange: "바뀐 내용이 없어요.",
  actionError: "저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.",
  formNew: "새 장소",
  formEdit: (title: string) => `고치기 · ${title}`,
  fields: {
    title: "이름",
    kind: "종류",
    area: "권역",
    address: "주소",
    lat: "위도",
    lng: "경도",
    one_liner: "한 줄 소개",
    tags: "해시태그 (쉼표로)",
    image_url: "사진 주소 (https)",
    image_credit: "사진 출처 (저작자 · 라이선스)",
    image_source_url: "사진 원본 쪽 주소 (https)",
  },
  placeholders: { lat: "33.5431", lng: "126.6694", tags: "노을, 산책, 해수욕" },
  save: "저장하기",
  saving: "저장하는 중...",
  cancel: "닫기",
} as const;

export const NAV_ITEMS = [
  { href: "/", label: COAST_TEXT.menu, short: COAST_TEXT.menu, icon: "waves" },
  { href: "/coast/course", label: COURSE_TEXT.menu, short: COURSE_TEXT.short, icon: "route" },
  { href: "/coast/my", label: MY_COURSE_TEXT.menu, short: MY_COURSE_TEXT.short, icon: "pin" },
  { href: "/chat", label: CHAT_TEXT.menu, short: CHAT_TEXT.menu, icon: "chat" },
] as const;
