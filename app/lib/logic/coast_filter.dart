// 해안·포구를 거르고 묶는 순수 함수 (같은 입력 → 같은 출력). 웹의 web/src/lib/coast.ts 를 옮겼습니다.
import '../models/coast_place.dart';

/// 권역·해시태그·검색어 조건을 모두 만족하는 곳만 남깁니다. null(검색어는 빈 글자)이면 "전체" 입니다.
List<CoastPlace> filterCoast(List<CoastPlace> places, {String? area, String? tag, String query = ''}) {
  // 띄어쓰기는 matchesQuery 가 낱말을 나누는 데 쓰므로 여기서 지우지 않습니다.
  final q = query.trim();
  return places
      .where((p) => (area == null || p.area == area) && (tag == null || p.tags.contains(tag)) && (q.isEmpty || matchesQuery(p, q)))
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

/// 종류별로 나눕니다. 화면은 coastKinds 순서(해변 → 해안 명소 → 포구 → 맛집)대로 섹션을 그립니다.
Map<String, List<CoastPlace>> groupByKind(List<CoastPlace> places) {
  final groups = <String, List<CoastPlace>>{for (final k in coastKinds) k: []};
  for (final p in places) {
    groups[p.kind]?.add(p);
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
