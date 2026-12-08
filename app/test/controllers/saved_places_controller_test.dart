import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/saved_places_controller.dart';

import '../support.dart';

/// 서버 응답이 끝나기를 기다립니다.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 10));

void main() {
  test('로그인 전에는 비어 있고, 하트를 누르면 구글 로그인 → 로그인되면 목록을 받는다', () async {
    final api = FakeApi()..savedPlaceIds.addAll([3, 1]);
    final auth = FakeAuth(loggedIn: false);
    final c = SavedPlacesController(api: api, auth: auth);
    expect(c.ids, isEmpty);
    expect(c.status, LoadStatus.idle);

    await c.toggle(7);
    expect(auth.signInCalls, 1);
    await settle();
    expect(c.status, LoadStatus.ready);
    expect(c.ids, [3, 1]);

    await auth.signOut();
    expect(c.ids, isEmpty, reason: '로그아웃하면 비움');
    c.dispose();
  });

  test('찜 ↔ 풀기를 서버에 알리고, 실패하면 되돌리고 오류 글', () async {
    final api = FakeApi();
    final c = SavedPlacesController(api: api, auth: FakeAuth());
    await settle();
    await c.toggle(7);
    expect(c.isSaved(7), isTrue);
    expect(api.savedPlaceIds, [7]);
    await c.toggle(7);
    expect(c.isSaved(7), isFalse);
    expect(api.savedPlaceIds, isEmpty);

    api.failSavedPlaces = true;
    await c.toggle(9);
    expect(c.isSaved(9), isFalse, reason: '실패하면 원래대로');
    expect(c.error, isNotNull);
    c.dispose();
  });

  test('목록을 못 받으면 error', () async {
    final api = FakeApi()..failSavedPlaces = true;
    final c = SavedPlacesController(api: api, auth: FakeAuth());
    await settle();
    expect(c.status, LoadStatus.error);
    c.dispose();
  });
}
