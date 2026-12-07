import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/course_controller.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/logic/coast_filter.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';

import '../support.dart';

/// 도로 정보를 묻는 타이머(0초)와 응답이 끝나기를 기다립니다.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  CourseController make(FakeApi api) => CourseController(api: api, roadWait: Duration.zero);

  test('불러오면 기본(동부 하루) 코스를 직선 어림으로 짜고, 곧 도로 기준으로 바꾼다', () async {
    final api = FakeApi();
    final c = make(api);
    await c.load();
    expect(c.status, LoadStatus.ready);
    expect(c.course.stops, hasLength(6));
    expect(c.course.stops.every((s) => s.place.area == '동부'), isTrue);
    expect(c.course.isRoad, isFalse);
    expect(c.roadStatus, LoadStatus.loading);

    await settle();
    expect(api.routeCalls.single, c.course.stops.map((s) => s.place.id).toList());
    expect(c.roadStatus, LoadStatus.ready);
    expect(c.course.isRoad, isTrue);
    expect(c.roadPath, isNotNull);
    // 가짜 도로는 구간마다 10km · 12분 → 일정에는 5분 단위로 올린 15분
    expect(c.summary.legs.every((l) => l.km == 10 && l.minutes == 15), isTrue);
  });

  test('도로 정보를 못 받으면 error 이고 직선 어림 코스를 그대로 보여 준다', () async {
    final c = make(FakeApi(failRoute: true));
    await c.load();
    await settle();
    expect(c.roadStatus, LoadStatus.error);
    expect(c.course.isRoad, isFalse);
    expect(c.roadPath, isNull);
    expect(c.course.stops, isNotEmpty);
  });

  test('조건을 바꾸면 새 코스를 짜고 고른 장소를 풀며, 같은 순서는 다시 묻지 않는다', () async {
    final api = FakeApi();
    final c = make(api);
    await c.load();
    await settle();
    c.select(2);
    expect(c.active, 2);
    c.select(2);
    expect(c.active, isNull, reason: '같은 장소를 다시 누르면 풂');

    c.select(1);
    c.setArea('서부');
    expect(c.active, isNull);
    expect(c.course.stops.every((s) => s.place.area == '서부'), isTrue);
    await settle();
    expect(api.routeCalls, hasLength(2));

    c.setArea('서부'); // 같은 조건 → 같은 순서
    await settle();
    expect(api.routeCalls, hasLength(2));
  });

  test('동행·테마 칩은 다시 누르면 풀고, "다른 코스 보기" 는 다른 장소를 고른다', () async {
    final c = make(FakeApi());
    await c.load();
    c.toggleCompanion('연인과');
    expect(c.companion, '연인과');
    c.toggleCompanion('연인과');
    expect(c.companion, isNull);
    c.toggleTag('일출');
    expect(c.picked, ['일출']);
    c.toggleTag('일출');
    expect(c.picked, isEmpty);

    final before = c.course.stops.map((s) => s.place.id).join(',');
    c.reshuffle();
    expect(c.course.stops.map((s) => s.place.id).join(','), isNot(before));
  });

  test('공유 링크: 지금 조건과 몇 번째 코스를 웹 주소에 담고, 조건을 바꾸면 첫 코스(v 없음)로', () async {
    final c = make(FakeApi());
    await c.load();
    expect(c.shareUrl('https://web.test'), 'https://web.test/coast/course');
    c.setArea('서부');
    c.toggleTaste('view');
    c.toggleTag('노을');
    c.reshuffle();
    final url = Uri.parse(c.shareUrl('https://web.test'));
    expect(url.path, '/coast/course');
    expect(url.queryParameters, {'a': '서부', 't': 'view', 'tag': '노을', 'v': '1'});
    c.setMode('walk');
    expect(Uri.parse(c.shareUrl('')).queryParameters['v'], '1', reason: '이동수단은 같은 장소 그대로');
    c.setDuration('반나절');
    expect(Uri.parse(c.shareUrl('')).queryParameters.containsKey('v'), isFalse);
  });

  test('취향별 해시태그는 메인 화면과 같은 목록을 나눈 것이고, 맛집 태그(#카페)를 고르면 식사 칸을 그 맛집으로', () async {
    final api = FakeApi();
    final c = make(api);
    await c.load();
    expect(c.groups.map((g) => g.key), ['play', 'view', 'walk', 'food'], reason: '시험용 데이터의 태그는 모두 네 취향 중 하나');
    final shown = c.groups.expand((g) => g.tags).toSet();
    expect(shown, popularTags(api.places).where((t) => t != '맛집').toSet(), reason: '메인과 같은 태그, "맛집"만 뺌');
    final area = coastAreas.firstWhere((a) => api.places.any((p) => p.area == a && p.kind == '맛집' && p.tags.contains('카페')));
    c.setArea(area);
    c.toggleTaste('food');
    c.toggleTag('카페');
    final meals = c.course.stops.where((s) => s.isMeal).toList();
    expect(meals, isNotEmpty);
    expect(meals.first.place.tags, contains('카페'));
  });

  test('취향 · 해시태그 여러 개: 취향만 고르면 그 취향 전부, 취향을 빼면 그 아래 해시태그도 빠지고, 모두 풀기', () async {
    final c = make(FakeApi());
    await c.load();
    expect(c.tags, isEmpty);
    c.toggleTaste('view');
    final viewTags = c.groups.firstWhere((g) => g.key == 'view').tags;
    expect(c.tags, viewTags);
    expect(c.tasteLine, '풍경 · 사진');

    c.toggleTaste('food');
    c.toggleTag('노을');
    c.toggleTag('카페');
    expect(c.picked, ['노을', '카페']);
    expect(c.tags, ['노을', '카페']);
    expect(c.tasteLine, '#노을 · #카페');

    c.toggleTaste('food'); // 맛집 · 카페를 빼면 #카페도 빠짐
    expect(c.chosenTastes, ['view']);
    expect(c.picked, ['노을']);

    c.clearTastes();
    expect(c.chosenTastes, isEmpty);
    expect(c.picked, isEmpty);
    expect(c.tasteLine, isEmpty);
  });

  test('이동수단을 바꾸면 같은 장소로 그 이동수단의 도로 시간을 다시 묻는다', () async {
    final api = FakeApi();
    final c = make(api);
    await c.load();
    await settle();
    final before = c.course.stops.map((s) => s.place.id).toList();
    c.select(1);
    c.setMode('walk');
    expect(c.mode, 'walk');
    expect(c.active, 1, reason: '같은 장소라 고른 것은 그대로');
    await settle();
    expect(api.routeModes.last, 'walk');
    expect(c.course.stops.map((s) => s.place.id).toList(), before);
    // 가짜 도로의 도보 시간은 구간마다 150분
    expect(c.summary.legs.every((l) => l.minutes == 150), isTrue);
    c.setMode('walk');
    await settle();
    expect(api.routeModes, hasLength(2), reason: '같은 이동수단은 다시 묻지 않음');
    c.dispose();
  });

  test('서버가 꺼져 있으면 error', () async {
    final c = make(FakeApi(failPlaces: true));
    await c.load();
    expect(c.status, LoadStatus.error);
    expect(c.course.stops, isEmpty);
  });

  test('늦게 온 도로 정보가 화면을 닫은 뒤에 와도 오류가 나지 않는다', () async {
    final c = make(FakeApi());
    await c.load();
    c.dispose();
    await settle();
  });
}
