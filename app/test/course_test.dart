import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/logic/course.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/coast_route.dart';

import 'support.dart';

// 웹의 web/src/lib/course.test.ts 와 같은 내용을 시험합니다. (같은 데이터 → 같은 코스)

void main() {
  final places = samplePlaces();
  CoastPlace byId(int id) => placeById(places, id);
  CourseOptions opts({String duration = '반나절', String area = '동부', List<String> tags = const [], String? companion, int variant = 0}) =>
      CourseOptions(duration: duration, area: area, tags: tags, companion: companion, variant: variant);
  String idsOf(Course c) => c.stops.map((s) => s.place.id).join(',');

  group('formatTime · distanceKm · moveMinutes · loopOrder', () {
    test('분을 시:분으로 바꾼다', () {
      expect(formatTime(9 * 60), '09:00');
      expect(formatTime(13 * 60 + 5), '13:05');
    });
    test('성산일출봉–성산항은 가깝고, 제주시–서귀포는 멀다', () {
      expect(distanceKm(byId(7), byId(21)), lessThan(3));
      expect(distanceKm(byId(15), byId(19)), greaterThan(25));
    });
    test('이동 시간: 가까워도 10분, 멀면 10분 단위로 늘어난다', () {
      expect(moveMinutes(0.3), 10);
      expect(moveMinutes(18.5), 40);
      expect(moveMinutes(27.5), 60);
    });
    test('이동수단: 도보는 시속 4km, 대중교통은 시속 20km + 기다리기 10분, 1km 이하는 걸어서 (웹과 같은 값)', () {
      expect(moveMinutes(10, 'car'), 20);
      expect(moveMinutes(10, 'walk'), 200);
      expect(moveMinutes(10, 'transit'), 50);
      expect(moveMinutes(0.5, 'transit'), 10);
    });
    test('한 바퀴 순서: 제주시 → 동부 → 서귀포 → 서부', () {
      final order = [15, 7, 11, 2].map((id) => loopOrder(byId(id))).toList();
      expect([...order]..sort(), order);
    });
  });

  group('buildCourse', () {
    test('반나절: 구경 2곳 + 점심 1곳, 마지막이 점심', () {
      final stops = buildCourse(places, opts()).stops;
      expect(stops, hasLength(3));
      expect(stops.last.label, '점심');
      expect(stops.last.place.kind, '맛집');
      expect(stops.any((s) => s.place.kind == '포구'), isTrue);
    });
    test('하루: 6곳, 점심·저녁이 한 번씩, 시각은 점점 늦어진다', () {
      final course = buildCourse(places, opts(duration: '하루'));
      final stops = course.stops;
      expect(stops, hasLength(6));
      expect(stops.where((s) => s.label == '점심'), hasLength(1));
      expect(stops.last.label, '저녁');
      final times = stops.map((s) => s.time).toList();
      expect([...times]..sort(), times);
      expect(course.endTime.compareTo(times.last) > 0, isTrue);
    });
    test('모든 권역에서 고른 권역 안의 곳만, 겹치지 않게 넣는다', () {
      for (final area in coastAreas) {
        final stops = buildCourse(places, opts(duration: '하루', area: area)).stops;
        expect(stops.length, greaterThanOrEqualTo(5), reason: area);
        expect(stops.every((s) => s.place.area == area), isTrue);
        expect(stops.map((s) => s.place.id).toSet(), hasLength(stops.length));
      }
    });
    test('태그를 고르면 그 태그가 있는 곳을 먼저 넣는다', () {
      final stops = buildCourse(places, opts(area: '서부', tags: ['노을'])).stops;
      expect(stops.any((s) => s.place.tags.contains('노을')), isTrue);
    });
    test('variant 를 바꾸면 다른 코스가 나온다', () {
      expect(idsOf(buildCourse(places, opts())), isNot(idsOf(buildCourse(places, opts(variant: 1)))));
    });
    test('장소가 없으면 빈 코스', () {
      expect(buildCourse([], opts()).stops, isEmpty);
    });
  });

  group('누구와 가는지(동행)', () {
    List<CourseStop> sights(CourseOptions o) => buildCourse(places, o).stops.where((s) => s.place.kind != '맛집').toList();

    test('동행마다 안내 문구가 있고, 고를 태그가 실제 데이터에 있다', () {
      final allTags = places.expand((p) => p.tags).toSet();
      for (final who in companions) {
        expect(CourseText.companionHints[who], isNotNull, reason: who);
        for (final t in [...companionPrefs[who]!.sights, ...companionPrefs[who]!.meals]) {
          expect(allTags, contains(t));
        }
      }
    });
    test('연인과: 서부의 해변·해안 명소는 노을·산책 태그가 있는 곳만 넣는다', () {
      final stops = sights(opts(duration: '하루', area: '서부', companion: '연인과')).where((s) => s.place.kind != '포구');
      expect(stops, isNotEmpty);
      expect(stops.every((s) => s.place.tags.any(['노을', '산책'].contains)), isTrue);
    });
    test('동행에 따라 같은 권역이라도 다른 코스가 나온다', () {
      expect(idsOf(buildCourse(places, opts(duration: '하루', companion: '친구와'))), isNot(idsOf(buildCourse(places, opts(duration: '하루', companion: '연인과')))));
    });
    test('직접 고른 테마 태그가 동행보다 먼저다', () {
      final stops = sights(opts(tags: ['일출'], companion: '아이와 가족'));
      expect(stops.any((s) => s.place.tags.contains('일출')), isTrue);
    });
    test('맞는 곳이 없어도 코스가 비지 않는다 (모든 권역 · 모든 동행)', () {
      for (final area in coastAreas) {
        for (final who in companions) {
          expect(buildCourse(places, opts(duration: '하루', area: area, companion: who)).stops.length, greaterThanOrEqualTo(5));
        }
      }
    });
    test('식사: 가까운 곳에 동행에게 맞는 식당이 있으면 그곳, 너무 멀면 가장 가까운 곳', () {
      final meals = places.where((p) => p.kind == '맛집').toList();
      final dodu = byId(16); // 도두항: 물회 집(순옥이네명가)이 가장 가깝고 용담 해안 카페(인그리드)가 조금 떨어져 있음
      expect(pickMeal(meals, dodu, null)!.title, '순옥이네명가');
      final cafe = pickMeal(meals, dodu, '연인과')!;
      expect(cafe.tags, contains('카페'));
      expect(distanceKm(dodu, cafe), lessThanOrEqualTo(mealDetourKm));
      final seongsan = byId(21);
      // 성산항 근처에는 8km 안에 국숫집이 없어서 (혼자: 국수) 가장 가까운 식당을 그대로 씁니다.
      expect(pickMeal(meals, seongsan, '혼자')!.id, pickMeal(meals, seongsan, null)!.id);
    });
  });

  group('취향 → 해시태그 여러 개 (웹 lib/course.test.ts 와 같은 경우)', () {
    const available = ['맛집', '노을', '산책', '카페', '서핑', '회', '새태그'];

    test('취향별로 나누고 데이터에 없는 태그는 빼며, "맛집"은 고르지 않고, 어디에도 없는 태그는 "그 밖에"로', () {
      final groups = tasteGroups(available);
      expect([for (final g in groups) '${g.key}:${g.tags.join('/')}'], ['play:서핑', 'view:노을', 'walk:산책', 'food:카페/회', 'etc:새태그']);
    });

    test('시험용 데이터(DB 시드 원본)의 태그는 "맛집" 말고 모두 네 취향 중 하나에 들어 있다', () {
      final all = places.expand((p) => p.tags).toSet().toList();
      expect(tasteGroups(all).any((g) => g.key == 'etc'), isFalse);
    });

    test('코스에 쓸 태그: 고른 해시태그 + 해시태그를 안 고른 취향은 그 취향 전부', () {
      final groups = tasteGroups(available);
      expect(effectiveTags(groups, [], []), isEmpty);
      expect(effectiveTags(groups, ['food'], []), ['카페', '회']);
      expect(effectiveTags(groups, ['food', 'view'], ['카페']), ['카페', '노을']);
      expect(tasteSummary(groups, ['food', 'view'], ['카페']), '#카페 · 풍경 · 사진');
      expect(tasteSummary(groups, [], []), '');
    });

    test('해시태그를 여러 개 고르면 코스에 골고루 들어간다 (#노을 + #산책, 서부 하루)', () {
      final stops = buildCourse(places, opts(duration: '하루', area: '서부', tags: ['노을', '산책'])).stops;
      for (final t in ['노을', '산책']) {
        expect(stops.any((s) => s.place.tags.contains(t)), isTrue, reason: t);
      }
    });
  });

  group('summarizeCourse (지도·구간 안내)', () {
    test('구간은 장소 수보다 하나 적고, 번호·시각이 일정과 맞는다', () {
      final course = buildCourse(places, opts(duration: '하루', area: '서부'));
      final legs = summarizeCourse(course).legs;
      expect(legs, hasLength(course.stops.length - 1));
      for (var i = 0; i < legs.length; i++) {
        final a = course.stops[i];
        final b = course.stops[i + 1];
        expect([legs[i].fromNo, legs[i].toNo], [i + 1, i + 2]);
        expect([legs[i].from.id, legs[i].to.id], [a.place.id, b.place.id]);
        // 떠나는 시각 = 도착 시각 + 머무는 시간, 다음 장소 도착 = 떠나는 시각 + 이동 시간
        expect(toMinutes(legs[i].depart), toMinutes(a.time) + a.minutes);
        expect(toMinutes(legs[i].arrive), toMinutes(legs[i].depart) + legs[i].minutes);
      }
    });
    test('합계: 이동 시간 + 머무는 시간 = 출발부터 끝까지', () {
      final course = buildCourse(places, opts(duration: '하루'));
      final sum = summarizeCourse(course);
      expect(sum.driveMinutes + sum.stayMinutes, toMinutes(course.endTime) - toMinutes(course.stops.first.time));
      expect(sum.driveKm, greaterThan(0));
    });
    test('빈 코스면 구간도 합계도 0', () {
      final sum = summarizeCourse(const Course(stops: [], endTime: '09:00', basis: 'straight'));
      expect([sum.legs.length, sum.driveMinutes, sum.driveKm, sum.stayMinutes], [0, 0, 0, 0]);
    });
  });

  group('formatDuration · toMinutes · formatKm · kakaoRouteUrl', () {
    test('분을 읽기 쉽게', () {
      expect([formatDuration(40), formatDuration(60), formatDuration(90), formatDuration(130)], ['40분', '1시간', '1시간 30분', '2시간 10분']);
    });
    test('시각 글자 → 분', () => expect(toMinutes('09:30'), 570));
    test('km 는 웹처럼 .0 을 떼고 적는다', () {
      expect([formatKm(24.0), formatKm(24.5), formatKm(0)], ['24', '24.5', '0']);
    });
    test('길찾기 주소에 출발·도착 이름과 좌표가 들어간다', () {
      final a = places[0];
      final b = places[1];
      final url = kakaoRouteUrl(a, b);
      expect(url.startsWith('https://map.kakao.com/link/from/'), isTrue);
      expect(url, contains('${Uri.encodeComponent(b.title)},${b.lat},${b.lng}'));
    });
  });

  group('applyRoadLegs (실제 도로 거리·시간으로 바꾸기)', () {
    final course = buildCourse(places, opts(duration: '하루'));
    List<RoadLeg> legsFor(double km, int minutes) => [
      for (var i = 0; i + 1 < course.stops.length; i++) RoadLeg(fromId: course.stops[i].place.id, toId: course.stops[i + 1].place.id, km: km, minutes: minutes),
    ];

    test('도로 시간은 5분 단위로 올리고 최소 5분', () {
      expect([roadMoveMinutes(0), roadMoveMinutes(2), roadMoveMinutes(11), roadMoveMinutes(30)], [5, 5, 15, 30]);
    });
    test('거리·시간을 바꾸고 시각을 다시 계산한다 (출발 시각·머무는 시간은 그대로)', () {
      final road = applyRoadLegs(course, legsFor(24.5, 28));
      expect(road.basis, 'road');
      expect(road.stops.first.time, course.stops.first.time);
      expect(road.stops.first.next, (km: 24.5, minutes: 30));
      for (var i = 1; i < road.stops.length; i++) {
        final prev = road.stops[i - 1];
        expect(toMinutes(road.stops[i].time), toMinutes(prev.time) + prev.minutes + prev.next!.minutes);
        expect(road.stops[i].minutes, course.stops[i].minutes);
      }
      expect(summarizeCourse(road).driveKm, 24.5 * (road.stops.length - 1));
    });
    test('구간이 코스와 맞지 않으면(코스가 그새 바뀜) 원래 코스 그대로', () {
      expect(identical(applyRoadLegs(course, legsFor(1, 1).reversed.toList()), course), isTrue);
      expect(identical(applyRoadLegs(course, legsFor(1, 1).sublist(1)), course), isTrue);
    });
  });
}
