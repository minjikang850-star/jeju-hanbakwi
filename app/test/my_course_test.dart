import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/logic/course.dart';
import 'package:jeju_hanbakwi/logic/my_course.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/coast_route.dart';

import 'support.dart';

/// 웹의 web/src/lib/myCourse.test.ts 와 같은 내용
void main() {
  final places = samplePlaces();

  group('시간표 다듬기 (웹 myCourse.test.ts 와 같은 예)', () {
    final a = places[0], b = places[6];

    test('출발 시각을 바꾸면 모든 도착 시각이 함께 밀린다', () {
      final base = buildMyCourse(places, [a.id, b.id]);
      final late = buildMyCourse(places, [a.id, b.id], null, 'car', (start: 10 * 60 + 30, stays: const {}));
      expect(late.stops[0].time, '10:30');
      expect(toMinutes(late.stops[1].time) - toMinutes(base.stops[1].time), 90);
    });

    test('한 곳만 오래 머무르면 그 뒤만 늦어지고, 어림과 같은 값으로 되돌리면 기록이 지워진다', () {
      final tt = setStay(defaultTimetable, a, 120);
      final course = buildMyCourse(places, [a.id, b.id], null, 'car', tt);
      final base = buildMyCourse(places, [a.id, b.id]);
      expect(course.stops[0].minutes, 120);
      expect(course.stops[0].time, base.stops[0].time);
      expect(toMinutes(course.stops[1].time) - toMinutes(base.stops[1].time), 120 - stayMinutes[a.kind]!);
      expect(setStay(tt, a, stayMinutes[a.kind]!).stays, isEmpty);
    });

    test('도로 구간을 받아도 바꾼 시간표를 따른다', () {
      final course = buildMyCourse(places, [a.id, b.id], [RoadLeg(fromId: a.id, toId: b.id, km: 10.0, minutes: 20)], 'car', (start: 8 * 60, stays: {a.id: 30}));
      expect(course.isRoad, isTrue);
      expect(course.stops[0].time, '08:00');
      expect(course.stops[0].minutes, 30);
    });

    test('머무는 시간 글자', () {
      expect([20, 60, 90, 120].map(MyCourseText.stayUnit), ['20분', '1시간', '1시간 30분', '2시간']);
    });
  });

  group('가까운 순서로 정리 (sortNearest, 웹과 같은 예)', () {
    // 서쪽 → 동쪽으로 늘어선 가짜 장소 5곳 (경도만 다름)
    final line = [
      for (final (i, lng) in [126.2, 126.4, 126.6, 126.8, 127.0].indexed)
        CoastPlace(id: 900 + i, title: '점$i', kind: '해변', area: '서부', lat: 33.4, lng: lng, tags: const []),
    ];

    test('첫 장소는 그대로, 나머지는 가까운 순서 — 왔다 갔다 하던 길이 짧아진다', () {
      final zigzag = [900, 904, 901, 903, 902];
      final sorted = sortNearest(line, zigzag);
      expect(sorted, [900, 901, 902, 903, 904]);
      expect(pathKm(line, sorted), lessThan(pathKm(line, zigzag)));
    });

    test('가운데에서 출발해도 출발점은 지킴', () {
      final sorted = sortNearest(line, [902, 900, 904, 901, 903]);
      expect(sorted.first, 902);
      expect(pathKm(line, sorted), closeTo(pathKm(line, [902, 901, 900, 903, 904]), 0.5));
    });

    test('이미 가까운 순서 · 2곳 이하 · 없는 번호면 원래 목록 그대로 (같은 객체)', () {
      final already = [900, 901, 902, 903];
      expect(identical(sortNearest(line, already), already), isTrue);
      final two = [904, 900];
      expect(identical(sortNearest(line, two), two), isTrue);
      final unknown = [900, 1, 902];
      expect(identical(sortNearest(line, unknown), unknown), isTrue);
    });

    test('줄어든 거리 문구: 소수점 .0 은 빼고 (웹과 같게)', () {
      expect(MyCourseText.sorted(159.0, 80.4), '직선 거리 159km → 80.4km 로 줄였어요.');
    });

    test('실제 데이터 10곳도 원래보다 길어지지 않음', () {
      final ids = [for (final p in places.take(10)) p.id].reversed.toList();
      expect(pathKm(places, sortNearest(places, ids)), lessThanOrEqualTo(pathKm(places, ids)));
    });
  });
  final a = places[0], b = places[6], c = places[77];

  group('고르기 · 빼기 · 순서 바꾸기', () {
    test('끝에 더하고, 같은 곳은 두 번 넣지 않고, 10곳에서 멈춘다', () {
      expect(addStop([1, 2], 3), [1, 2, 3]);
      expect(addStop([1, 2], 2), [1, 2]);
      final full = [for (var i = 1; i <= myCourseMax; i++) i];
      expect(addStop(full, 99), same(full));
    });
    test('빼기', () => expect(removeStop([1, 2, 3], 2), [1, 3]));
    test('한 칸 앞·뒤로 옮기고, 끝이면 그대로', () {
      expect(moveStop([1, 2, 3], 2, -1), [1, 3, 2]);
      expect(moveStop([1, 2, 3], 0, 1), [2, 1, 3]);
      expect(moveStop([1, 2, 3], 0, -1), [1, 2, 3]);
      expect(moveStop([1, 2, 3], 2, 1), [1, 2, 3]);
    });
  });

  group('buildMyCourse (이동거리 · 예상 소요시간)', () {
    test('고른 순서 그대로, 9시 출발 · 종류별 머무는 시간 · 직선 어림 이동', () {
      final course = buildMyCourse(places, [a.id, b.id, c.id]);
      expect([for (final s in course.stops) s.place.id], [a.id, b.id, c.id]);
      expect(course.isRoad, isFalse);
      expect(course.stops.first.time, '09:00');
      expect(course.stops.first.next?.km, distanceKm(a, b));
      expect(course.stops.last.next, isNull);
      final sum = summarizeCourse(course);
      final stay = [a, b, c].fold<int>(0, (t, p) => t + stayMinutes[p.kind]!);
      expect(sum.stayMinutes, stay);
      expect(toMinutes(course.endTime) - toMinutes('09:00'), stay + sum.driveMinutes);
    });
    test('도로 구간이 순서와 맞으면 도로 값으로 바꾼다', () {
      final legs = [
        RoadLeg(fromId: a.id, toId: b.id, km: 12.3, minutes: 21),
        RoadLeg(fromId: b.id, toId: c.id, km: 40, minutes: 52),
      ];
      final course = buildMyCourse(places, [a.id, b.id, c.id], legs);
      expect(course.isRoad, isTrue);
      expect(summarizeCourse(course).driveKm, 52.3);
      expect(buildMyCourse(places, [b.id, a.id, c.id], legs).isRoad, isFalse, reason: '순서가 다르면 직선 어림 그대로');
    });
    test('없는 번호는 건너뛰고, 빈 코스는 정류장이 없다', () {
      expect(buildMyCourse(places, [a.id, 99999]).stops, hasLength(1));
      expect(buildMyCourse(places, []).stops, isEmpty);
    });
  });

  group('공유 링크 · 찾기', () {
    test('웹과 같은 모양의 공유 경로', () {
      expect(
        sharePath([a.id, c.id], ' 동쪽 바다 하루 '),
        '/coast/my?ids=${a.id},${c.id}&title=%EB%8F%99%EC%AA%BD+%EB%B0%94%EB%8B%A4+%ED%95%98%EB%A3%A8',
      );
      expect(sharePath([], ''), '/coast/my');
    });
    test('저장한 번호 중 없는 것 · 겹친 것은 뺀다', () {
      expect(knownIds(places, [a.id, 99999, a.id, b.id]), [a.id, b.id]);
    });
    test('빈 칸이면 없음, 이름으로 찾고, limit 곳까지', () {
      expect(searchPlaces(places, '  '), isEmpty);
      expect(searchPlaces(places, a.title).map((p) => p.id), contains(a.id));
      expect(searchPlaces(places, '제주', limit: 3).length, lessThanOrEqualTo(3));
    });
  });
}
