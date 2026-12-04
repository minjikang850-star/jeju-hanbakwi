// "나만의 바당길 만들기" 계산 (웹의 web/src/lib/myCourse.ts 와 같음). 화면 없이 테스트할 수 있게 순수 함수만 둡니다.
// 사용자가 고른 장소 번호(ids)를 들르는 순서대로 들고 있고, 거리·시간은 logic/course.dart 의 계산을 그대로 씁니다.
import '../models/coast_place.dart';
import '../models/coast_route.dart';
import 'coast_filter.dart';
import 'course.dart';

/// 한 코스에 넣을 수 있는 곳 수. 서버의 도로 경로(GET /coast/route)가 10곳까지라 맞춥니다.
const myCourseMax = 10;
const myTitleMax = 40;

/// 머무는 시간 어림(분). 예상 소요시간 = 이동 + 머무는 시간
const stayMinutes = {'해변': 60, '해안 명소': 60, '포구': 40, '맛집': 60};

/// 끝에 더합니다. 이미 있거나 꽉 찼으면 그대로.
List<int> addStop(List<int> ids, int id) => ids.contains(id) || ids.length >= myCourseMax ? ids : [...ids, id];

List<int> removeStop(List<int> ids, int id) => [for (final x in ids) if (x != id) x];

/// index 번째를 앞(-1)이나 뒤(+1)로 한 칸 옮깁니다. 끝이면 그대로.
List<int> moveStop(List<int> ids, int index, int dir) {
  final to = index + dir;
  if (index < 0 || index >= ids.length || to < 0 || to >= ids.length) return ids;
  final next = [...ids];
  next[index] = ids[to];
  next[to] = ids[index];
  return next;
}

/// 고른 순서대로 일정을 만듭니다. 오전 9시 출발, 장소마다 [stayMinutes] 머묾.
/// 이동은 직선 어림(moveMinutes)이고, 도로 구간(legs)이 순서와 맞으면 실제 도로 값으로 바꿉니다.
Course buildMyCourse(List<CoastPlace> places, List<int> ids, [List<RoadLeg>? legs, String mode = 'car']) {
  final byId = {for (final p in places) p.id: p};
  final picked = [for (final id in ids) if (byId[id] != null) byId[id]!];
  var clock = startMinutes;
  final stops = <CourseStop>[];
  for (var i = 0; i < picked.length; i++) {
    final place = picked[i];
    final after = i + 1 < picked.length ? picked[i + 1] : null;
    final km = after == null ? 0.0 : distanceKm(place, after);
    final NextMove? next = after == null ? null : (km: km, minutes: moveMinutes(km, mode));
    final stay = stayMinutes[place.kind] ?? 60;
    stops.add(CourseStop(time: formatTime(clock), label: place.kind, minutes: stay, place: place, next: next));
    clock += stay + (next?.minutes ?? 0);
  }
  final course = Course(stops: stops, endTime: formatTime(clock), basis: 'straight');
  return legs == null ? course : applyRoadLegs(course, legs);
}

/// 공유 링크의 뒷부분 "/coast/my?ids=1,7,78&title=…" (웹의 sharePath 와 같은 모양, 앞에 웹 주소를 붙여 씀)
String sharePath(List<int> ids, String title) {
  final parts = <String>[
    if (ids.isNotEmpty) 'ids=${ids.join(',')}',
    if (title.trim().isNotEmpty) 'title=${Uri.encodeQueryComponent(title.trim())}',
  ];
  return parts.isEmpty ? '/coast/my' : '/coast/my?${parts.join('&')}';
}

/// 저장한 코스의 장소 번호 중 지금 있는 곳만, 겹치지 않게 [myCourseMax] 곳까지.
List<int> knownIds(List<CoastPlace> places, List<int> ids) {
  final known = {for (final p in places) p.id};
  var result = <int>[];
  for (final id in ids) {
    if (known.contains(id)) result = addStop(result, id);
  }
  return result;
}

/// 장소 찾기 칸: 이름·동네·종류·태그로 찾아 limit 곳까지. 빈 칸이면 아무것도 보여 주지 않습니다.
List<CoastPlace> searchPlaces(List<CoastPlace> places, String query, {int limit = 8}) {
  if (query.trim().isEmpty) return const [];
  return places.where((p) => matchesQuery(p, query)).take(limit).toList();
}
