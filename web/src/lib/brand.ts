// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  // 바당 = 바다, 올레 = 큰길에서 집으로 드는 좁은 길(제주어). "바닷길을 따라 걷고 도는 제주" 라는 뜻.
  // 로고 아이콘은 Header.tsx 의 발자국.
  name: "바당올레",
  tagline: "바당길 따라 걷는 제주",
  description: "제주의 해변, 해안 명소, 포구와 바닷가 맛집을 찾고 해안 코스를 짜 보세요.",
  // 모든 화면 아래에 보이는 문구. 이 서비스는 수업에서 만든 결과물이라 공식 관광 안내가 아닙니다.
  disclaimer: "학습용 결과물(공식 안내 아님)",
  disclaimerDetail: "운항 시간·요금·개방 여부는 자주 바뀌니 각 장소의 공식 안내 링크에서 확인하세요.",
  // 참고자료 출처 (트윈쉽스 · 2026 제주대 콘텐츠AI 부트캠프 기업 과제)
  reference: "참고: 트윈쉽스 「제주 해안 관광, 미리 보고 즐기기」 참고자료(학습용)",
};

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
  course: "코스 짜기로 가기",
  notFound: "이 장소를 찾을 수 없어요.",
  // 여행 정보 (서버 GET /coast/{id}/info → 한국관광공사). 순서는 lib/place.ts 의 TRAVEL_FIELD_KEYS
  infoLabels: {
    hours: "운영시간",
    closed: "쉬는 날",
    fee: "입장료",
    parking: "주차",
    restroom: "화장실",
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

// 코스 짜기 화면(/coast/course) 문구
export const COURSE_TEXT = {
  menu: "나만의 코스 만들기",
  eyebrow: "바당길 따라 걷는 제주",
  title: "나만의 해안 코스 만들기",
  subtitle: "시간과 권역, 함께 가는 사람을 고르면 해안 명소, 포구, 맛집을 섬을 도는 순서로 이어 드려요.",
  companionLabel: "누구와 가요? (골라도 되고 안 골라도 돼요)",
  // 동행을 골랐을 때 코스 위에 보여 주는 안내. lib/course.ts 의 COMPANION_PREFS 와 뜻이 맞아야 합니다.
  companionHints: {
    혼자: "혼자 걷기 좋은 산책길·일출·바위 해안을 먼저 골랐어요.",
    친구와: "서핑·배 타기·해수욕처럼 함께 즐길 거리를 먼저 골랐어요.",
    연인과: "노을 보기 좋은 곳과 산책길, 바닷가 카페를 먼저 골랐어요.",
    "아이와 가족": "물놀이·배 타기·해녀 구경처럼 아이가 좋아할 곳과 버거·분식·해산물 식당을 먼저 골랐어요.",
    부모님과: "편하게 걷는 산책길·배 타기·노을과 회·해산물 식당을 먼저 골랐어요.",
  },
  reshuffle: "다른 코스 보기",
  mapLabel: "코스 지도",
  // 거리·시간의 근거 안내 (hooks/useRoadRoute 의 상태별)
  roadNote: {
    idle: "",
    loading: "실제 도로 거리를 확인하는 중이에요. 잠깐 직선거리로 어림한 값을 보여 드려요.",
    ready: "실제 도로 기준 거리·시간이에요(OpenStreetMap 도로 자료). 막히는 길·신호·주차는 빠져 있어 5분 단위로 넉넉히 잡았어요.",
    error: "실제 도로 정보를 불러오지 못해 직선거리로 어림했어요. 실제 거리는 더 길 수 있으니 각 구간의 길찾기로 확인하세요.",
  },
  empty: "이 조건으로는 코스를 만들 곳이 없어요. 권역을 바꿔 보세요.",
  notice: "학습용 임시 데이터로 만든 예시 일정입니다. 영업시간·물때는 방문 전에 꼭 확인하세요.",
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
export const NAV_ITEMS = [
  { href: "/", label: COAST_TEXT.menu, icon: "waves" },
  { href: "/coast/course", label: COURSE_TEXT.menu, icon: "route" },
  { href: "/chat", label: CHAT_TEXT.menu, icon: "chat" },
] as const;
