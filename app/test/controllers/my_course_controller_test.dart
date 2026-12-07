import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/my_course_controller.dart';

import 'package:jeju_hanbakwi/models/my_course.dart';

import '../support.dart';

/// 도로 정보를 묻는 타이머(0초)와 응답이 끝나기를 기다립니다.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  MyCourseController make(FakeApi api, FakeAuth auth) => MyCourseController(api: api, auth: auth, roadWait: Duration.zero);

  test('가까운 순서로 정리: 바꾸고 줄어든 거리 한 줄, 다시 누르면 이미 정리됨, 다른 고치기를 하면 지움', () async {
    final api = FakeApi();
    final c = make(api, FakeAuth(loggedIn: false));
    await c.load();
    // 서쪽 끝 → 동쪽 끝 → 서쪽 … 으로 왔다 갔다 하는 순서
    final byLng = [...c.places]..sort((a, b) => a.lng.compareTo(b.lng));
    final zigzag = [byLng.first.id, byLng.last.id, byLng[3].id, byLng[byLng.length - 4].id, byLng[8].id];
    for (final id in zigzag) {
      c.add(id);
    }
    c.sortNear();
    expect(c.ids.first, zigzag.first, reason: '출발점은 그대로');
    expect(c.ids, isNot(zigzag));
    expect(c.sortNote, contains('줄였어요'));
    await settle();
    expect(api.routeCalls.last, c.ids, reason: '새 순서로 도로 값을 다시 물음');

    c.sortNear();
    expect(c.sortNote, MyCourseText.alreadySorted);

    c.move(1, 1);
    expect(c.sortNote, isNull);
  });

  test('시간표 다듬기: 출발 시각 · 머무는 시간을 바꾸면 도착 시각이 다시 계산, 모두 비우면 처음대로', () async {
    final c = make(FakeApi(), FakeAuth(loggedIn: false));
    await c.load();
    final ids = [c.places[0].id, c.places[6].id];
    for (final id in ids) {
      c.add(id);
    }
    final before = c.course.stops[1].time;
    c.setStart(10 * 60);
    expect(c.course.stops.first.time, '10:00');
    expect(c.timetableChanged, isTrue);
    c.changeStay(ids[0], 180);
    expect(c.course.stops.first.minutes, 180);
    expect(c.course.stops[1].time, isNot(before));
    c.resetTimetable();
    expect(c.course.stops[1].time, before);
    c.setStart(7 * 60);
    c.clear();
    expect(c.timetableChanged, isFalse);
  });

  test('고르면 직선 어림 → 도로 기준, 순서를 바꾸면 다시 묻는다', () async {
    final api = FakeApi();
    final c = make(api, FakeAuth(loggedIn: false));
    await c.load();
    expect(c.status, LoadStatus.ready);
    final ids = [c.places[0].id, c.places[6].id, c.places[77].id];
    for (final id in ids) {
      c.add(id);
    }
    expect(c.ids, ids);
    expect(c.roadStatus, LoadStatus.loading);
    expect(c.course.isRoad, isFalse);

    await settle();
    expect(api.routeCalls.last, ids);
    expect(c.course.isRoad, isTrue);
    expect(c.summary.legs, hasLength(2));
    expect(c.roadPath, isNotNull);

    c.move(2, -1);
    expect(c.ids, [ids[0], ids[2], ids[1]]);
    expect(c.course.isRoad, isFalse, reason: '새 순서의 도로 값이 오기 전');
    await settle();
    expect(api.routeCalls.last, [ids[0], ids[2], ids[1]]);

    c.toggle(ids[2]);
    expect(c.ids, [ids[0], ids[1]]);
    c.clear();
    expect(c.ids, isEmpty);
    expect(c.roadStatus, LoadStatus.idle);
    c.dispose();
  });

  test('이동수단(대중교통)을 고르면 그 이동수단으로 다시 묻는다', () async {
    final api = FakeApi();
    final c = make(api, FakeAuth(loggedIn: false));
    await c.load();
    c.add(c.places[0].id);
    c.add(c.places[6].id);
    await settle();
    expect(api.routeModes.last, 'car');
    c.setMode('transit');
    await settle();
    expect(api.routeModes.last, 'transit');
    expect(c.summary.legs.single.minutes, 40);
    c.dispose();
  });

  test('도로 정보를 못 받으면 error 이고 직선 어림 그대로', () async {
    final c = make(FakeApi(failRoute: true), FakeAuth(loggedIn: false));
    await c.load();
    c.add(c.places[0].id);
    c.add(c.places[1].id);
    await settle();
    expect(c.roadStatus, LoadStatus.error);
    expect(c.course.isRoad, isFalse);
    c.dispose();
  });

  test('장소 목록을 못 받으면 error', () async {
    final c = make(FakeApi(failPlaces: true), FakeAuth(loggedIn: false));
    await c.load();
    expect(c.status, LoadStatus.error);
    c.dispose();
  });

  test('공유 링크는 웹 주소 + /coast/my, 이름이 없으면 기본 이름', () async {
    final c = make(FakeApi(), FakeAuth(loggedIn: false));
    await c.load();
    c.add(c.places[0].id);
    expect(
      c.shareUrl('https://web.example'),
      'https://web.example/coast/my?ids=${c.places[0].id}&title=${Uri.encodeQueryComponent(MyCourseText.defaultTitle)}',
    );
    c.dispose();
  });

  test('로그인 전에 저장하면 구글 로그인 → 로그인되면 목록을 불러오고, 저장 · 열기 · 지우기', () async {
    final api = FakeApi();
    final auth = FakeAuth(loggedIn: false);
    final c = make(api, auth);
    await c.load();
    expect(c.savedStatus, LoadStatus.idle);
    final first = c.places[0].id, second = c.places[6].id;
    c.add(first);
    c.add(second);

    await c.save();
    expect(auth.signInCalls, 1);
    await settle();
    expect(c.savedStatus, LoadStatus.ready, reason: '로그인되면 목록을 부름');
    expect(c.saved, isEmpty);

    c.setTitle('  동쪽 바다  ');
    await c.save();
    expect(api.myCourses.single.title, '동쪽 바다');
    expect(api.myCourses.single.placeIds, [first, second]);
    expect(api.myCourseTokens, everyElement('test-token'));
    expect(c.saved, hasLength(1));
    expect(c.message, MyCourseText.saved);

    c.clear();
    final fitBefore = c.fitKey;
    c.open(c.saved.single);
    expect(c.ids, [first, second]);
    expect(c.title, '동쪽 바다');
    expect(c.fitKey, fitBefore + 1);

    await c.deleteSaved(c.saved.single);
    expect(c.saved, isEmpty);
    expect(api.myCourses, isEmpty);

    await auth.signOut();
    expect(c.savedStatus, LoadStatus.idle);
    c.dispose();
  });

  test('저장 목록을 못 받거나 저장에 실패하면 오류 상태 · 안내', () async {
    final api = FakeApi()..failMyCourses = true;
    final c = make(api, FakeAuth());
    await c.load();
    await settle();
    expect(c.savedStatus, LoadStatus.error);
    c.add(c.places[0].id);
    await c.save();
    expect(c.messageIsError, isTrue);
    expect(c.saving, isFalse);
    c.dispose();
  });

  test('저장한 바당길이 20개를 넘으면 "더 보기"로 이어 받는다 (겹침 없이)', () async {
    final api = FakeApi();
    for (var i = 1; i <= 25; i++) {
      api.myCourses.add(MyCourse(id: i, title: '바당길 $i', placeIds: const [1], createdAt: '2026-12-07'));
    }
    final c = make(api, FakeAuth());
    await c.load();
    await settle();
    expect(c.saved, hasLength(20));
    expect(c.saved.first.title, '바당길 25', reason: '새것 먼저');
    expect(c.savedHasMore, isTrue);
    await c.loadMoreSaved();
    expect(c.saved, hasLength(25));
    expect(c.saved.map((x) => x.id).toSet(), hasLength(25));
    expect(c.saved.last.title, '바당길 1');
    expect(c.savedHasMore, isFalse);
    c.dispose();
  });
}
