// 서비스 이름과 문구를 한 곳에 모았습니다. 브랜드를 바꾸려면 여기만 고치세요.
export const BRAND = {
  name: "제주 한 바퀴",
  tagline: "나만의 제주 여행 길잡이",
  description:
    "취향에 맞는 제주 관광지를 찾아볼 수 있어요.",
  greeting: "어디로 한 바퀴 돌까요?",
};

// 해안 명소·포구 화면(/coast) 문구
export const COAST_TEXT = {
  menu: "해안·포구",
  eyebrow: "바다 따라 제주 한 바퀴",
  title: "여행하기 좋은 제주 해안",
  subtitle: "해변, 해안 명소, 포구를 권역별로 골라 보세요.",
  tagsHeading: "이런 바다는 어때요?",
  sections: { 해변: "물빛 고운 해변", "해안 명소": "걸어 보는 해안 명소", 포구: "포구와 항구 산책", 맛집: "바닷가 맛집과 시장" },
  courseLink: "이 바다들로 코스 짜기",
  empty: "고른 조건에 맞는 곳이 없어요.",
  notice: "학습용 임시 데이터입니다. 운영 시간·입장 가능 여부는 방문 전에 꼭 확인하세요.",
  bannerLink: "제주 해안 명소와 포구 둘러보기",
} as const;

// 코스 짜기 화면(/coast/course) 문구
export const COURSE_TEXT = {
  menu: "코스 짜기",
  eyebrow: "바다 따라 제주 한 바퀴",
  title: "해안 코스 짜기",
  subtitle: "시간과 권역을 고르면 해안 명소, 포구, 맛집을 섬을 도는 순서로 이어 드려요.",
  reshuffle: "다른 코스 보기",
  empty: "이 조건으로는 코스를 만들 곳이 없어요. 권역을 바꿔 보세요.",
  notice: "학습용 임시 데이터로 만든 예시 일정입니다. 차로 가는 시간은 직선거리로 어림한 값이에요. 영업시간·물때는 방문 전에 꼭 확인하세요.",
} as const;

// 상단 메뉴·하단 탭에서 함께 쓰는 메뉴 목록
export const NAV_ITEMS = [
  { href: "/", label: "홈", icon: "home" },
  { href: "/explore", label: "탐색", icon: "compass" },
  { href: "/coast", label: COAST_TEXT.menu, icon: "waves" },
  { href: "/coast/course", label: COURSE_TEXT.menu, icon: "route" },
] as const;
