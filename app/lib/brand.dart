// 서비스 이름과 화면 문구를 한 곳에 모았습니다. 웹의 web/src/lib/brand.ts 와 같은 문구를 씁니다.
// 브랜드를 바꾸려면 여기만 고치세요. (웹도 함께 맞춥니다)

class Brand {
  // 바당 = 바다, 올레 = 큰길에서 집으로 드는 좁은 길(제주어). "바닷길을 따라 걷고 도는 제주" 라는 뜻.
  static const name = '바당올레';
  static const tagline = '바당길 따라 걷는 제주';
  static const description = '제주의 해변, 해안 명소, 포구와 바닷가 맛집을 찾고 해안 코스를 짜 보세요.';
  // 화면 아래에 보이는 문구. 이 서비스는 수업에서 만든 결과물이라 공식 관광 안내가 아닙니다.
  static const disclaimer = '학습용 결과물(공식 안내 아님)';
  static const disclaimerDetail = '운항 시간·요금·개방 여부는 자주 바뀌니 각 장소의 공식 안내 링크에서 확인하세요.';
}

/// 공식 안내·주의 문구 (logic/official.dart 의 표와 함께 씀)
class GuideText {
  // "요금은/시간은" 처럼 받침에 따라 조사가 바뀌지 않도록, 조사 없이 "앞말: 목록" 모양으로 씁니다.
  static const needsPrefix = '공식 안내에서 확인하세요:';
  static const cautions = {
    '해녀': '해녀 작업장·마을어장이에요. 해산물을 줍거나 따지 말고 보기만 해 주세요.',
    '보호구역': '보호구역이에요. 정해진 길로만 다니고, 돌·화석을 만지거나 가져가지 말고 보기만 해 주세요.',
  };
}

/// 메인(해안·포구) 화면 문구
class CoastText {
  static const menu = '바다 둘러보기';
  static const eyebrow = '바당길 따라 걷는 제주';
  // 제주어(제주 방언): 바당 = 바다, 가젠 = 가려고, 마씸 = 요(높임). 아래 titleMeaning 으로 표준어 뜻을 함께 보여 줍니다.
  static const title = '오늘은 어느 바당 가젠 마씸?';
  static const titleMeaning = '제주어로 “오늘은 어느 바다로 갈까요?”';
  static const subtitle = '제주의 바다를 발견하고, 나만의 바당길을 만들어 보세요';
  static const searchLabel = '해안·포구 검색';
  static const searchPlaceholder = '함덕, 노을, 포구처럼 검색해 보세요';
  static const searchButton = '검색하기';
  static const courseMenu = '코스 짜기';
  static const themesHeading = '테마로 떠나는 바다';
  // 테마 배너. tag 는 데이터에 있는 해시태그여야 합니다.
  static const themes = [
    (tag: '노을', title: '노을 지는 서쪽 바다', body: '해 질 녘에 걷기 좋은 해안'),
    (tag: '해수욕', title: '물놀이하기 좋은 해변', body: '얕고 맑은 바다에서 첨벙'),
    (tag: '일출', title: '해 뜨는 동쪽 바다', body: '부지런한 아침의 선물'),
  ];
  static const themeCta = '보러 가기';
  static const areasHeading = '권역별로 둘러보기';
  static const resultsHeading = '제주 바다 모아 보기';
  static const tagsHeading = '이런 바다는 어때요?';
  static const sections = {'해변': '물빛 고운 해변', '해안 명소': '걸어 보는 해안 명소', '포구': '포구와 항구 산책', '맛집': '바닷가 맛집과 시장'};
  static const empty = '고른 조건에 맞는 곳이 없어요.';
  static const reset = '조건 풀기';
  static const showAll = '모두 보기';
  static const loading = '바다 정보를 불러오는 중이에요...';
  static const error = '해안 정보를 불러오지 못했어요.\n서버가 꺼져 있거나 인터넷 연결이 끊겼을 수 있어요.';
}

/// 장소 상세 화면 문구
class PlaceText {
  static const basicHeading = '기본 정보';
  static const travelHeading = '여행할 때 알아 두세요';
  static const mapHeading = '지도';
  static const nearbyHeading = '가까운 곳';
  static const nearbyNote = '직선거리';
  static const openMap = '카카오맵에서 보기';
  static const directions = '여기까지 길찾기';
  static const course = '코스 짜기로 가기';
  // 일출·일몰 (서버 GET /coast/sun → 한국천문연구원)
  static const sunHeading = {'일출': '일출 명소', '일몰': '일몰 명소'};
  static const sunTimeLabel = {'일출': '오늘 일출', '일몰': '오늘 일몰'};
  static const sunSource = '한국천문연구원 공식 값 · 제주 기준 (동·서 끝은 몇 분 다를 수 있어요)';
  static const sunLoading = '공식 일출·일몰 시각을 불러오는 중이에요...';
  static const sunError = '공식 일출·일몰 시각을 지금 불러오지 못했어요. 한국천문연구원 사이트에서 확인하세요.';
  static const sunLink = '한국천문연구원에서 장소별 시각 확인';
}

/// 코스 짜기 화면 문구
class CourseText {
  static const menu = '나만의 코스 만들기';
  static const eyebrow = '바당길 따라 걷는 제주';
  static const title = '나만의 해안 코스 만들기';
  static const subtitle = '시간과 권역, 함께 가는 사람을 고르면 해안 명소, 포구, 맛집을 섬을 도는 순서로 이어 드려요.';
  static const durationLabel = '얼마나';
  static const areaLabel = '어디로';
  static const companionLabel = '누구와 가요? (골라도 되고 안 골라도 돼요)';
  static const tagLabel = '이런 바다면 좋겠어요 (골라도 되고 안 골라도 돼요)';
  // 동행을 골랐을 때 코스 위에 보여 주는 안내. logic/course.dart 의 companionPrefs 와 뜻이 맞아야 합니다.
  static const companionHints = {
    '혼자': '혼자 걷기 좋은 산책길·일출·바위 해안을 먼저 골랐어요.',
    '친구와': '서핑·배 타기·해수욕처럼 함께 즐길 거리를 먼저 골랐어요.',
    '연인과': '노을 보기 좋은 곳과 산책길, 바닷가 카페를 먼저 골랐어요.',
    '아이와 가족': '물놀이·배 타기·해녀 구경처럼 아이가 좋아할 곳과 시장 먹거리를 먼저 골랐어요.',
    '부모님과': '편하게 걷는 산책길·배 타기·노을과 회·해산물 식당을 먼저 골랐어요.',
  };
  static const orderNote = '함께 가는 순서대로 이어 드렸어요';
  static const reshuffle = '다른 코스 보기';
  // 거리·시간의 근거 안내 (CourseController 의 도로 상태별)
  static const roadLoading = '실제 도로 거리를 확인하는 중이에요. 잠깐 직선거리로 어림한 값을 보여 드려요.';
  static const roadReady = '실제 도로 기준 거리·시간이에요(OpenStreetMap 도로 자료). 막히는 길·신호·주차는 빠져 있어 5분 단위로 넉넉히 잡았어요.';
  static const roadError = '실제 도로 정보를 불러오지 못해 직선거리로 어림했어요. 실제 거리는 더 길 수 있으니 각 구간의 길찾기로 확인하세요.';
  static const empty = '이 조건으로는 코스를 만들 곳이 없어요. 권역을 바꿔 보세요.';
  static const notice = '학습용 임시 데이터로 만든 예시 일정입니다. 영업시간·물때는 방문 전에 꼭 확인하세요.';
}
