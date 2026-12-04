// 이야기 한 꼭지: 제주 해녀 (트윈쉽스 참고자료 3.6). 웹의 web/src/lib/story.ts 와 같은 표입니다.
// 바당올레 장소 중 해녀와 이어지는 곳과 그 한 줄. 참고자료의 장소 카드와 우리 데이터의 한 줄에서만 가져옵니다.

class StoryPlace {
  final String title;
  final String line;
  const StoryPlace(this.title, this.line);
}

const haenyeoPlaces = [
  StoryPlace('법환포구', '해녀 마을의 작은 포구예요. 법환 어촌계 해녀가 참여하는 해녀문화 체험 공간이 있어요(운영·예약은 운영처 확인).'),
  StoryPlace('김녕항', '해녀들이 물질을 나가는 모습을 볼 수 있는 동쪽 포구예요.'),
  StoryPlace('성산일출봉', '일출봉 아래 해안에서 해녀의 물질을 시연·소개하는 프로그램이 열려요(기상 따라 변동).'),
  StoryPlace('제주해녀박물관', '물질 도구와 생활유물로 해녀의 일과 삶을 만나는 곳이에요(촬영 조건은 전시별 확인).'),
  StoryPlace('하도어촌체험휴양마을', '해녀 물질·원담·불턱 문화를 체험으로 소개하는 어촌이에요. 안내된 범위만 다녀요.'),
  StoryPlace('섯동네해녀의집 (우도)', '우도 해녀와 지역 해산물 요리를 함께 만나는 곳이에요(당일 메뉴·원산지는 현장 확인).'),
  StoryPlace('세화 해녀 식당가', '해녀가 잡은 성게·소라로 국수와 덮밥을 내는 식당이 모여 있어요. 같은 구좌읍에 제주해녀박물관이 있어요.'),
];

/// 이 장소가 해녀 이야기와 이어지면 그 한 줄, 아니면 null
String? storyLineFor(String title) {
  for (final p in haenyeoPlaces) {
    if (p.title == title) return p.line;
  }
  return null;
}

/// 장소 상세에 붙일 안전 문구 종류 (트윈쉽스 참고자료 3.7, 웹의 safetyFor 와 같음).
/// 결항: 배를 타는 곳(태그 "배 타기") / 물가: 바닷가 장소 전부. 맛집은 붙이지 않습니다.
enum Safety { ferry, waterside }

List<Safety> safetyFor({required List<String> tags, required String kind}) {
  if (kind == '맛집') return const [];
  return tags.contains('배 타기') ? const [Safety.ferry, Safety.waterside] : const [Safety.waterside];
}
