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

/// 시간표 다듬기: 출발 시각(자정부터 분)과 장소마다 바꾼 머무는 시간(장소 번호 → 분). 웹 Timetable 과 같음.
/// 바꾸지 않은 곳은 stayMinutes 어림을 씁니다. 이 화면에서만 쓰고 서버에는 저장하지 않습니다.
typedef Timetable = ({int start, Map<int, int> stays});
const Timetable defaultTimetable = (start: startMinutes, stays: <int, int>{});

/// 출발 시각 고르기: 오전 6시 ~ 오후 2시, 30분 간격
final startChoices = [for (var i = 0; i < 17; i++) 6 * 60 + i * 30];

/// 머무는 시간 고르기(분)
const stayChoices = [20, 30, 40, 60, 90, 120, 180];

int stayOf(CoastPlace place, Timetable timetable) => timetable.stays[place.id] ?? stayMinutes[place.kind] ?? 60;

/// 한 곳의 머무는 시간을 바꿉니다. 종류별 어림과 같으면 바꾼 기록을 지웁니다.
Timetable setStay(Timetable timetable, CoastPlace place, int minutes) {
  final stays = {...timetable.stays};
  if (minutes == (stayMinutes[place.kind] ?? 60)) {
    stays.remove(place.id);
  } else {
    stays[place.id] = minutes;
  }
  return (start: timetable.start, stays: stays);
}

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
/// 들르는 순서대로 이은 직선 거리 합(km). 없는 번호는 건너뜀
double pathKm(List<CoastPlace> places, List<int> ids) {
  final byId = {for (final p in places) p.id: p};
  final route = [for (final id in ids) ?byId[id]];
  var km = 0.0;
  for (var i = 1; i < route.length; i++) {
    km += distanceKm(route[i - 1], route[i]);
  }
  return (km * 10).round() / 10;
}

/// "가까운 순서로 정리": 첫 장소(출발)는 그대로 두고, 나머지를 직선 거리 합이 짧아지게 바꿉니다. (웹 sortNearest 와 같음)
/// 1) 지금 자리에서 가장 가까운 곳을 차례로 고르고(가까운 이웃), 2) 구간을 뒤집어 더 짧아지면 바꾸기(2-opt)를 되풀이합니다.
/// 결과가 원래보다 짧지 않으면 원래 목록을 그대로(같은 객체) 돌려줍니다.
List<int> sortNearest(List<CoastPlace> places, List<int> ids) {
  if (ids.length < 3) return ids;
  final byId = {for (final p in places) p.id: p};
  if (ids.any((id) => !byId.containsKey(id))) return ids;
  double d(int x, int y) => distanceKm(byId[x]!, byId[y]!);

  // 1) 가까운 이웃
  final order = [ids.first];
  final left = ids.sublist(1);
  while (left.isNotEmpty) {
    final here = order.last;
    var best = 0;
    for (var i = 1; i < left.length; i++) {
      if (d(here, left[i]) < d(here, left[best])) best = i;
    }
    order.add(left.removeAt(best));
  }

  // 2) 2-opt: i..j 구간을 뒤집어 짧아지면 바꿈 (출발점 0 은 고정, 끝은 열려 있음)
  var improved = true;
  while (improved) {
    improved = false;
    for (var i = 1; i < order.length - 1; i++) {
      for (var j = i + 1; j < order.length; j++) {
        final hasNext = j + 1 < order.length;
        final before = d(order[i - 1], order[i]) + (hasNext ? d(order[j], order[j + 1]) : 0);
        final after = d(order[i - 1], order[j]) + (hasNext ? d(order[i], order[j + 1]) : 0);
        if (after < before - 0.05) {
          order.setRange(i, j + 1, order.sublist(i, j + 1).reversed);
          improved = true;
        }
      }
    }
  }
  return pathKm(places, order) < pathKm(places, ids) ? order : ids;
}

Course buildMyCourse(List<CoastPlace> places, List<int> ids, [List<RoadLeg>? legs, String mode = 'car', Timetable timetable = defaultTimetable]) {
  final byId = {for (final p in places) p.id: p};
  final picked = [for (final id in ids) if (byId[id] != null) byId[id]!];
  var clock = timetable.start;
  final stops = <CourseStop>[];
  for (var i = 0; i < picked.length; i++) {
    final place = picked[i];
    final after = i + 1 < picked.length ? picked[i + 1] : null;
    final km = after == null ? 0.0 : distanceKm(place, after);
    final NextMove? next = after == null ? null : (km: km, minutes: moveMinutes(km, mode));
    final stay = stayOf(place, timetable);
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
