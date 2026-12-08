// "바다 따라 한 바퀴" 코스를 짜는 순수 함수. 웹의 web/src/lib/course.ts 를 옮겼습니다.
// 정해진 틀(어떤 종류를 몇 분씩)에 권역 안의 장소를 채우고, 섬을 시계 방향으로 도는 순서로 정렬합니다.
import 'dart:math' as math;

import '../models/coast_place.dart';
import '../models/coast_route.dart';

const durations = ['반나절', '하루'];

class _Slot {
  final List<String> kinds; // 앞의 종류가 없으면 뒤의 종류로 채웁니다.
  final int stay; // 머무는 시간(분)
  final String? meal; // 점심 · 저녁 (식사 칸이 아니면 null)
  const _Slot(this.kinds, this.stay, [this.meal]);
}

const _plans = <String, List<_Slot>>{
  '반나절': [
    _Slot(['해안 명소', '해변'], 90),
    _Slot(['포구'], 60),
    _Slot(['맛집'], 60, '점심'),
  ],
  '하루': [
    _Slot(['해안 명소', '해변'], 90),
    _Slot(['해변', '해안 명소'], 60),
    _Slot(['맛집'], 60, '점심'),
    _Slot(['해안 명소', '해변'], 90),
    _Slot(['포구'], 60),
    _Slot(['맛집'], 90, '저녁'),
  ],
};

/// 누구와 가는지. 고르면 그 사람들이 좋아할 만한 태그가 있는 곳을 먼저 씁니다. (고르지 않아도 됨)
const companions = ['혼자', '친구와', '연인과', '아이와 가족', '부모님과'];

/// sights: 구경할 곳에서 먼저 고를 태그 / meals: 식사할 곳에서 먼저 고를 태그
/// 태그를 더 붙이고 싶으면 데이터의 tags 와 같은 낱말을 씁니다.
const companionPrefs = <String, ({List<String> sights, List<String> meals})>{
  '혼자': (sights: ['산책', '일출', '지질'], meals: ['국수']),
  '친구와': (sights: ['서핑', '배 타기', '해수욕'], meals: ['회']),
  '연인과': (sights: ['노을', '산책'], meals: ['카페']),
  '아이와 가족': (sights: ['해수욕', '배 타기', '해녀'], meals: ['버거·분식', '해산물']),
  '부모님과': (sights: ['산책', '배 타기', '노을'], meals: ['회', '해산물']),
};

/// 취향. 해시태그가 너무 많아서 먼저 큰 취향을 고르고, 그 아래 자세한 해시태그를 여러 개 고릅니다. (웹 lib/course.ts 의 TASTES 와 같음)
/// tags 는 데이터의 태그와 같은 낱말. 데이터에 없는 태그는 화면에 나오지 않습니다(tasteGroups).
/// "맛집" 태그는 모든 식당에 붙어 있어 고르는 뜻이 없으므로 넣지 않습니다.
typedef TasteGroup = ({String key, String label, String hint, List<String> tags});

const List<TasteGroup> tastes = [
  (key: 'play', label: '바다 놀이', hint: '물놀이 · 배 타기', tags: ['해수욕', '물가 체험', '스노클링', '카약', '서핑', '배·물 체험', '배 타기']),
  (key: 'view', label: '풍경 · 사진', hint: '절경 · 일출 · 노을', tags: ['지질·풍경', '지질', '일출·일몰', '일출', '노을', '드라이브']),
  (key: 'walk', label: '걷기 · 이야기', hint: '산책 · 포구 · 해녀', tags: ['산책', '생태', '이야기', '해녀', '포구']),
  (key: 'food', label: '맛집 · 카페', hint: '회 · 해산물 · 카페', tags: ['카페', '베이커리', '회', '해산물', '갈치', '한식', '흑돼지·고기', '국수', '해장국', '버거·분식', '양식', '일식', '중식']),
];

/// 고르는 뜻이 없는 태그 (모든 식당에 붙음)
const _ignoredTags = ['맛집'];

/// 데이터에 있는 태그(available, 많이 쓰인 순)를 취향별로 나눕니다. 각 취향 안의 순서는 available 순서를 따릅니다.
/// 어느 취향에도 없는 태그(관리자가 새로 붙인 태그 등)는 "그 밖에" 묶음으로 — 고를 수 없는 태그가 생기지 않게.
List<TasteGroup> tasteGroups(List<String> available) {
  final known = {for (final t in tastes) ...t.tags};
  final groups = <TasteGroup>[
    for (final t in tastes)
      if (available.any(t.tags.contains)) (key: t.key, label: t.label, hint: t.hint, tags: available.where(t.tags.contains).toList()),
  ];
  final rest = available.where((t) => !known.contains(t) && !_ignoredTags.contains(t)).toList();
  if (rest.isNotEmpty) groups.add((key: 'etc', label: '그 밖에', hint: '다른 해시태그', tags: rest));
  return groups;
}

/// 코스에 쓸 태그. 고른 해시태그 + 해시태그를 하나도 고르지 않은 취향은 그 취향의 태그 전부. (취향만 골라도 코스가 따르게)
List<String> effectiveTags(List<TasteGroup> groups, List<String> chosenTastes, List<String> picked) {
  final result = <String>{...picked};
  for (final g in groups) {
    if (!chosenTastes.contains(g.key)) continue;
    if (!g.tags.any(picked.contains)) result.addAll(g.tags);
  }
  return result.toList();
}

/// 코스 제목 아래 한 줄: 고른 해시태그(#노을 · #서핑)와, 해시태그 없이 고른 취향 이름. 아무것도 없으면 빈 글자
String tasteSummary(List<TasteGroup> groups, List<String> chosenTastes, List<String> picked) {
  final parts = [for (final t in picked) '#$t'];
  for (final g in groups) {
    if (chosenTastes.contains(g.key) && !g.tags.any(picked.contains)) parts.add(g.label);
  }
  return parts.join(' · ');
}

/// 식사는 원래 바로 앞 장소에서 가장 가까운 곳인데, 이 거리(km) 안에 동행에게 맞는 곳이 있으면 그곳으로 갑니다.
/// 맞는 곳을 찾느라 너무 멀리 돌아가지 않게 하려는 한도입니다.
const mealDetourKm = 8.0;

const startMinutes = 9 * 60; // 오전 9시 출발

/// 이동수단. 서버 GET /coast/route?mode= 와 같은 값 (자차 · 대중교통 · 도보)
const travelModes = ['car', 'transit', 'walk'];

/// 이동 시간 어림값(분, 직선거리로). 실제 길은 직선보다 30%쯤 길다고 보고 10분 단위로 올립니다.
/// 아무리 가까워도 주차·걷기에 10분은 잡습니다. (웹 lib/course.ts · 서버 services/road_route.py 와 같은 어림)
/// - 자차: 시속 40km / 도보: 시속 4km / 대중교통: 버스 시속 20km + 기다리기 10분, 1km 이하는 걸어서
int moveMinutes(double km, [String mode = 'car']) {
  final roadKm = km * 1.3;
  final walk = roadKm / 4 * 60;
  final raw = mode == 'car'
      ? roadKm / 40 * 60
      : (mode == 'walk' || roadKm <= 1)
      ? walk
      : roadKm / 20 * 60 + 10;
  return math.max(10, (raw / 10).ceil() * 10);
}

class CourseOptions {
  final String duration;
  final String area;
  final List<String> tags; // 고른 해시태그들 (effectiveTags). 비어 있으면 거르지 않음
  final String? companion;
  final int variant; // "다른 코스 보기" 를 누른 횟수
  final String mode; // 이동수단 (travelModes)

  const CourseOptions({required this.duration, required this.area, this.tags = const [], this.companion, this.variant = 0, this.mode = 'car'});
}

/// 다음 장소까지 거리·시간
typedef NextMove = ({double km, int minutes});

class CourseStop {
  final String time; // 닿는 시각 "09:00"
  final String label; // 종류 또는 점심·저녁
  final int minutes; // 머무는 시간
  final CoastPlace place;
  final NextMove? next; // 마지막 장소는 null

  const CourseStop({required this.time, required this.label, required this.minutes, required this.place, this.next});

  bool get isMeal => label == '점심' || label == '저녁';

  CourseStop copyWith({required String time, required NextMove? next}) => CourseStop(time: time, label: label, minutes: minutes, place: place, next: next);
}

/// basis: 거리·시간의 근거. straight = 직선 어림, road = 실제 도로(서버 GET /coast/route)
class Course {
  final List<CourseStop> stops;
  final String endTime;
  final String basis;

  const Course({required this.stops, required this.endTime, required this.basis});

  bool get isRoad => basis == 'road';
}

/// 분(자정 기준) → "09:00"
String formatTime(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

/// "09:30" → 570 (자정부터 분)
int toMinutes(String time) {
  final parts = time.split(':').map(int.parse).toList();
  return parts[0] * 60 + parts[1];
}

/// 90 → "1시간 30분", 40 → "40분", 120 → "2시간"
String formatDuration(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m분';
  return m == 0 ? '$h시간' : '$h시간 $m분';
}

/// 24.0 → "24", 24.5 → "24.5" (웹과 같게 쓸데없는 .0 을 떼어 냅니다)
String formatKm(double km) => km == km.roundToDouble() ? km.toInt().toString() : km.toString();

/// 두 장소 사이 직선거리(km, 소수 첫째 자리). 실제 길은 이보다 깁니다.
double distanceKm(CoastPlace a, CoastPlace b) {
  const rad = math.pi / 180;
  final dLat = (b.lat - a.lat) * rad;
  final dLng = (b.lng - a.lng) * rad;
  final h = math.pow(math.sin(dLat / 2), 2) + math.cos(a.lat * rad) * math.cos(b.lat * rad) * math.pow(math.sin(dLng / 2), 2);
  return (2 * 6371 * math.asin(math.sqrt(h)) * 10).round() / 10;
}

/// 섬 한 바퀴 순서 값. 섬 가운데를 기준으로 제주시(북서)에서 출발해 동부 → 서귀포 → 서부로
/// 시계 방향으로 돌수록 커집니다.
double loopOrder(CoastPlace p) {
  final deg = math.atan2(p.lat - 33.38, p.lng - 126.55) * 180 / math.pi;
  return (150 - deg + 720) % 360;
}

/// 후보 중 태그가 하나라도 맞는 곳만 남깁니다. 하나도 없으면 후보를 그대로 둡니다(코스가 비지 않게).
List<CoastPlace> _narrow(List<CoastPlace> candidates, List<String> tags) {
  final matched = candidates.where((p) => p.tags.any(tags.contains)).toList();
  return matched.isNotEmpty ? matched : candidates;
}

/// 틀에 맞는 후보 중 하나를 고릅니다. 직접 고른 해시태그를 가장 먼저, 그다음 동행에게 맞는 태그를 따르고,
/// variant 로 차례를 돌립니다. 해시태그를 여럿 골랐으면 아직 코스에 없는 태그(covered 에 없는)의 곳을 먼저 골라 골고루 넣습니다.
CoastPlace? _pick(List<CoastPlace> candidates, List<String> tags, Set<String> covered, String? companion, int turn) {
  if (candidates.isEmpty) return null;
  var pool = tags.isNotEmpty ? _narrow(candidates, tags) : candidates;
  pool = _narrow(pool, tags.where((t) => !covered.contains(t)).toList());
  final prefs = companionPrefs[companion];
  if (prefs != null) pool = _narrow(pool, prefs.sights);
  return pool[turn % pool.length];
}

/// 식사할 곳: 가장 가까운 곳. 단, mealDetourKm 안에 동행에게 맞는 곳이 있으면 그중 가장 가까운 곳.
CoastPlace? pickMeal(List<CoastPlace> meals, CoastPlace? prev, String? companion) {
  final near = [...meals];
  if (prev != null) near.sort((a, b) => distanceKm(prev, a).compareTo(distanceKm(prev, b)));
  final prefs = companionPrefs[companion];
  if (prefs != null) {
    for (final p in near) {
      final liked = p.tags.any(prefs.meals.contains);
      if (liked && (prev == null || distanceKm(prev, p) <= mealDetourKm)) return p;
    }
  }
  return near.isEmpty ? null : near.first;
}

Course buildCourse(List<CoastPlace> places, CourseOptions opts) {
  final slots = _plans[opts.duration]!;
  final inArea = places.where((p) => p.area == opts.area).toList();
  final used = <int>{};
  final covered = <String>{}; // 이미 코스에 들어간 태그 (여러 태그를 골고루 넣기 위해)

  // 1) 구경할 곳(식사가 아닌 칸)을 먼저 고릅니다.
  final sights = <CoastPlace>[];
  for (var i = 0; i < slots.length; i++) {
    final slot = slots[i];
    if (slot.meal != null) continue;
    for (final kind in slot.kinds) {
      final candidates = inArea.where((p) => p.kind == kind && !used.contains(p.id)).toList();
      final place = _pick(candidates, opts.tags, covered, opts.companion, opts.variant + i);
      if (place != null) {
        used.add(place.id);
        covered.addAll(place.tags);
        sights.add(place);
        break;
      }
    }
  }

  // 2) 고른 곳을 한 바퀴 순서로 정렬해 구경 칸에 차례로 다시 넣습니다. (머무는 시간은 칸을 따릅니다)
  final ordered = [...sights]..sort((a, b) => loopOrder(a).compareTo(loopOrder(b)));
  final sightSlots = slots.where((s) => s.meal == null).take(ordered.length).toList();

  // 3) 식사 칸은 바로 앞 장소에서 가까운 맛집으로 채웁니다. (동행에게 맞는 곳이 가까이 있으면 그곳)
  final chosen = <({CoastPlace place, int stay, String label})>[];
  var sightIndex = 0;
  for (final slot in slots) {
    if (slot.meal == null) {
      if (sightIndex < ordered.length) {
        final place = ordered[sightIndex];
        chosen.add((place: place, stay: sightSlots[sightIndex].stay, label: place.kind));
        sightIndex += 1;
      }
      continue;
    }
    // 고른 해시태그에 맛집 태그(#카페 · #회 …)가 있으면 그 맛집 중에서 — 점심 · 저녁이 아직 안 들어간 태그를 먼저.
    // 맞는 곳이 없으면 모든 맛집에서.
    final allMeals = inArea.where((p) => p.kind == '맛집' && !used.contains(p.id)).toList();
    final meals = _narrow(_narrow(allMeals, opts.tags), opts.tags.where((t) => !covered.contains(t)).toList());
    final meal = pickMeal(meals, chosen.isEmpty ? null : chosen.last.place, opts.companion);
    if (meal != null) {
      used.add(meal.id);
      covered.addAll(meal.tags);
      chosen.add((place: meal, stay: slot.stay, label: slot.meal!));
    }
  }

  // 4) 출발 시각부터 머무는 시간 + 이동 시간을 더해 시각을 붙입니다.
  var clock = startMinutes;
  final stops = <CourseStop>[];
  for (var i = 0; i < chosen.length; i++) {
    final c = chosen[i];
    final after = i + 1 < chosen.length ? chosen[i + 1] : null;
    NextMove? next;
    if (after != null) {
      final km = distanceKm(c.place, after.place);
      next = (km: km, minutes: moveMinutes(km, opts.mode));
    }
    stops.add(CourseStop(time: formatTime(clock), label: c.label, minutes: c.stay, place: c.place, next: next));
    clock += c.stay + (next?.minutes ?? 0);
  }

  return Course(stops: stops, endTime: formatTime(clock), basis: 'straight');
}

/// 도로 시간(분) → 일정에 쓰는 이동 시간. 5분 단위로 올리고 최소 5분.
/// 도로 시간에는 신호·주차가 빠져 있어서 조금 넉넉하게 잡습니다.
int roadMoveMinutes(int minutes) => math.max(5, (minutes / 5).ceil() * 5);

/// 직선 어림으로 짠 코스에 실제 도로 거리·시간을 끼우고 시각을 다시 계산합니다.
/// 구간이 코스와 맞지 않으면(코스가 그새 바뀐 경우) 원래 코스를 그대로 돌려줍니다.
Course applyRoadLegs(Course course, List<RoadLeg> legs) {
  final stops = course.stops;
  if (stops.isEmpty || legs.length != stops.length - 1) return course;
  for (var i = 0; i < legs.length; i++) {
    if (legs[i].fromId != stops[i].place.id || legs[i].toId != stops[i + 1].place.id) return course;
  }

  var clock = toMinutes(stops.first.time);
  final updated = <CourseStop>[];
  for (var i = 0; i < stops.length; i++) {
    final leg = i < legs.length ? legs[i] : null;
    final NextMove? next = leg == null ? null : (km: leg.km, minutes: roadMoveMinutes(leg.minutes));
    updated.add(stops[i].copyWith(time: formatTime(clock), next: next));
    clock += stops[i].minutes + (next?.minutes ?? 0);
  }
  return Course(stops: updated, endTime: formatTime(clock), basis: 'road');
}

/// 한 구간(앞 장소 → 다음 장소). 지도 선 위 글자와 일정 사이 안내에 함께 씁니다.
class CourseLeg {
  final CoastPlace from;
  final CoastPlace to;
  final int fromNo; // 1부터 (지도 번호와 같음)
  final int toNo;
  final double km;
  final int minutes;
  final String depart; // 앞 장소에서 머문 뒤 떠나는 시각
  final String arrive; // 다음 장소에 닿는 시각 (= 다음 장소의 시각)

  const CourseLeg({
    required this.from,
    required this.to,
    required this.fromNo,
    required this.toNo,
    required this.km,
    required this.minutes,
    required this.depart,
    required this.arrive,
  });
}

class CourseSummary {
  final List<CourseLeg> legs;
  final int driveMinutes; // 움직이는 시간 합 (고른 이동수단)
  final double driveKm; // 거리 합 (소수 첫째 자리)
  final int stayMinutes; // 머무는 시간 합

  const CourseSummary({required this.legs, required this.driveMinutes, required this.driveKm, required this.stayMinutes});
}

/// 코스 → 구간 목록과 합계. 시각은 buildCourse 가 붙인 시각과 어긋나지 않게 그 값으로 계산합니다.
CourseSummary summarizeCourse(Course course) {
  final stops = course.stops;
  final legs = <CourseLeg>[];
  for (var i = 0; i + 1 < stops.length; i++) {
    final s = stops[i];
    final next = s.next;
    if (next == null) continue;
    legs.add(
      CourseLeg(
        from: s.place,
        to: stops[i + 1].place,
        fromNo: i + 1,
        toNo: i + 2,
        km: next.km,
        minutes: next.minutes,
        depart: formatTime(toMinutes(s.time) + s.minutes),
        arrive: stops[i + 1].time,
      ),
    );
  }
  final km = legs.fold<double>(0, (sum, l) => sum + l.km);
  return CourseSummary(
    legs: legs,
    driveMinutes: legs.fold(0, (sum, l) => sum + l.minutes),
    driveKm: (km * 10).round() / 10,
    stayMinutes: stops.fold(0, (sum, s) => sum + s.minutes),
  );
}

/// 카카오맵 길찾기 주소 (출발 → 도착). 앱이 아니라 링크만 만들므로 키가 필요 없습니다.
String kakaoRouteUrl(CoastPlace from, CoastPlace to) => 'https://map.kakao.com/link/from/${kakaoPoint(from)}/to/${kakaoPoint(to)}';

/// 카카오맵 링크에 넣는 "이름,위도,경도"
String kakaoPoint(CoastPlace p) => '${Uri.encodeComponent(p.title)},${p.lat},${p.lng}';
