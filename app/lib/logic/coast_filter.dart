// 해안·포구를 거르고 묶는 순수 함수 (같은 입력 → 같은 출력). 웹의 web/src/lib/coast.ts 를 옮겼습니다.
import '../models/coast_place.dart';

/// 권역·해시태그·검색어 조건을 모두 만족하는 곳만 남깁니다. null(검색어는 빈 글자)이면 "전체" 입니다.
/// 테마 배너 하나가 해시태그 여러 개를 묶을 때 (포구와 바다 밥상 = #포구 #맛집 #카페). 데이터에는 낱개 태그만 붙입니다.
const tagGroups = {'포구·맛집': ['포구', '맛집', '카페']};
List<String> tagsOf(String tag) => tagGroups[tag] ?? [tag];

/// 화면에 보일 해시태그 글자 (#포구 #맛집 #카페)
String tagLabel(String tag) => tagsOf(tag).map((t) => '#$t').join(' ');

List<CoastPlace> filterCoast(List<CoastPlace> places, {String? area, String? tag, String query = ''}) {
  // 띄어쓰기는 matchesQuery 가 낱말을 나누는 데 쓰므로 여기서 지우지 않습니다.
  final q = query.trim();
  return places
      .where((p) => (area == null || p.area == area) && (tag == null || tagsOf(tag).any(p.tags.contains)) && (q.isEmpty || matchesQuery(p, q)))
      .toList();
}

// 대소문자와 띄어쓰기 차이로 못 찾는 일이 없게 맞춥니다.
String _normalize(String text) => text.toLowerCase().replaceAll(RegExp(r'\s+'), '');

/// 검색어를 띄어쓰기로 나눠, 낱말마다 이름·주소·소개·태그·종류·권역 중 어딘가에 있으면 맞는 곳입니다.
/// 예: "월정리 해변" → "월정리"(이름) 와 "해변"(종류) 이 모두 있어야 함. 낱말 앞의 # 은 무시합니다.
bool matchesQuery(CoastPlace place, String query) {
  final words = query
      .split(RegExp(r'\s+'))
      .map((w) => _normalize(w).replaceFirst(RegExp(r'^#'), ''))
      .where((w) => w.isNotEmpty);
  final haystack = [place.title, place.address, place.oneLiner, place.kind, place.area, ...place.tags].map(_normalize).toList();
  return words.every((w) => haystack.any((text) => text.contains(w)));
}

/// 권역 카드의 대표 사진: 권역마다 사진이 있는 첫 번째 곳. 사진이 하나도 없으면 null 이라 대체 그림을 씁니다.
Map<String, CoastPlace?> areaCovers(List<CoastPlace> places) {
  final covers = <String, CoastPlace?>{for (final a in coastAreas) a: null};
  for (final p in places) {
    if (p.image != null && covers[p.area] == null) covers[p.area] = p;
  }
  return covers;
}

/// 메인 아래 섹션("무엇을 하러 가는 곳인지"로 나눈 것, 웹 lib/coast.ts 의 COAST_SECTIONS 와 같음).
/// 데이터의 kind 는 그대로 두고 화면에서만 다시 묶습니다. 제목은 brand.dart 의 CoastText.sections.
const coastSections = ['물놀이', '배 타기', '해안 절경', '포구·이야기', '맛집'];

/// 이 장소가 들어갈 섹션 (웹 sectionOf 와 같은 규칙). 이름표 대신 테마 태그로 정합니다.
/// 물놀이: #물가 체험 / 배 타기: 배·물 체험이면서 포구 먹거리가 없는 곳 / 해안 절경: 해안 명소 중 #지질·풍경 / 나머지: 포구·이야기
String sectionOf({required String kind, required List<String> tags}) {
  if (kind == '맛집') return '맛집';
  if (tags.contains('물가 체험')) return '물놀이';
  if (kind == '포구' && tags.contains('배·물 체험') && !tags.contains('포구')) return '배 타기';
  if (kind == '해안 명소' && tags.contains('지질·풍경')) return '해안 절경';
  return '포구·이야기';
}

/// 카드 왼쪽 위 이름표 (웹 badgeOf 와 같은 규칙). 맛집 섹션은 식당(맛집)과 카페(#카페)를 나눠 보여 줍니다.
String badgeOf({required String kind, required List<String> tags}) {
  final section = sectionOf(kind: kind, tags: tags);
  if (section == '맛집' && tags.contains('카페')) return '카페';
  return section;
}

/// 섹션별로 나눕니다. 화면은 coastSections 순서대로 섹션을 그립니다.
Map<String, List<CoastPlace>> groupBySection(List<CoastPlace> places) {
  final groups = <String, List<CoastPlace>>{for (final s in coastSections) s: []};
  for (final p in places) {
    groups[sectionOf(kind: p.kind, tags: p.tags)]!.add(p);
  }
  return groups;
}

/// 권역 카드에 붙일 개수.
Map<String, int> countByArea(List<CoastPlace> places) {
  final counts = <String, int>{for (final a in coastAreas) a: 0};
  for (final p in places) {
    if (counts.containsKey(p.area)) counts[p.area] = counts[p.area]! + 1;
  }
  return counts;
}

/// 해시태그 줄. 많이 쓰인 태그가 앞에 오고, 같으면 가나다순입니다.
List<String> popularTags(List<CoastPlace> places) {
  final counts = <String, int>{};
  for (final p in places) {
    for (final t in p.tags) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  final tags = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      // 한글 글자는 유니코드 순서가 가나다순이라 compareTo 로 충분합니다.
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return tags;
}
