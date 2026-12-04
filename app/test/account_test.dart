import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/account_controller.dart';
import 'package:jeju_hanbakwi/controllers/consent_controller.dart';
import 'package:jeju_hanbakwi/logic/account.dart';
import 'package:jeju_hanbakwi/widgets/map_parts.dart' show mapTilesEnabled;

import 'screens_test.dart' show placesWithoutPhotos;

import 'support.dart';

void main() {
  setUpAll(() => mapTilesEnabled = false);

  test('확인 낱말을 똑같이 써야 지울 수 있음 (웹 lib/account.ts 와 같은 규칙)', () {
    expect(confirmMatches('탈퇴', AccountText.confirmWord), isTrue);
    expect(confirmMatches('  탈퇴 ', AccountText.confirmWord), isTrue);
    expect(confirmMatches('', AccountText.confirmWord), isFalse);
    expect(confirmMatches('탈퇴할래', AccountText.confirmWord), isFalse);
  });

  group('AccountController', () {
    Future<({FakeApi api, FakeAuth auth, AiKeyStore aiKey, MemoryKeyVault consentVault, AccountController c})> setUpController() async {
      final api = FakeApi();
      final auth = FakeAuth();
      final aiKey = AiKeyStore(MemoryKeyVault());
      await aiKey.save('k' * 30);
      final consentVault = MemoryKeyVault();
      await consentVault.write('2026-12-04');
      final consent = ConsentController(api: api, auth: auth, vault: consentVault);
      final c = AccountController(api: api, auth: auth, aiKey: aiKey, consent: consent);
      return (api: api, auth: auth, aiKey: aiKey, consentVault: consentVault, c: c);
    }

    test('지우면 서버에 DELETE /me, 이 기기의 동의 · 내 키를 지우고 로그아웃', () async {
      final s = await setUpController();
      await s.c.deleteAccount();
      expect(s.api.accountDeletes, ['test-token']);
      expect(await s.consentVault.read(), isNull);
      expect(s.aiKey.hasKey, isFalse);
      expect(s.auth.loggedIn, isFalse);
      expect(s.c.done, isTrue);
      expect(s.c.error, isNull);
    });

    test('서버가 실패하면 오류를 보여 주고 아무것도 지우지 않음 (로그인 유지)', () async {
      final s = await setUpController();
      s.api.failAccountDelete = true;
      await s.c.deleteAccount();
      expect(s.c.error, AccountText.error);
      expect(s.c.done, isFalse);
      expect(s.c.busy, isFalse);
      expect(s.auth.loggedIn, isTrue);
      expect(s.aiKey.hasKey, isTrue);
      expect(await s.consentVault.read(), '2026-12-04');
    });

    test('로그인 전이면 아무것도 하지 않음', () async {
      final api = FakeApi();
      final auth = FakeAuth(loggedIn: false);
      final c = AccountController(
          api: api, auth: auth, aiKey: AiKeyStore(MemoryKeyVault()), consent: ConsentController(api: api, auth: auth, vault: MemoryKeyVault()));
      await c.deleteAccount();
      expect(api.accountDeletes, isEmpty);
    });
  });

  testWidgets('바당 도우미의 계정 삭제 → 탈퇴라고 써야 버튼이 켜지고, 누르면 지우고 완료 안내', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi(places: placesWithoutPhotos());
    final auth = FakeAuth();
    await tester.pumpWidget(BadangApp(api: api, auth: auth, aiKey: AiKeyStore(MemoryKeyVault())));
    await tester.pumpAndSettle();

    await tester.tap(find.text(ChatText.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, AccountText.link));
    await tester.pumpAndSettle();
    expect(find.text(AccountText.signedInAs('tester@example.com')), findsOneWidget);

    final button = find.widgetWithText(FilledButton, AccountText.button);
    expect(tester.widget<FilledButton>(button).onPressed, isNull, reason: '쓰기 전엔 꺼짐');
    await tester.enterText(find.byType(TextField), '탈퇴');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(api.accountDeletes, hasLength(1));
    expect(auth.loggedIn, isFalse);
    expect(find.text(AccountText.doneTitle), findsOneWidget);
  });

  testWidgets('로그인 전에 열면 로그인 안내', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(BadangApp(api: FakeApi(places: placesWithoutPhotos()), auth: FakeAuth(loggedIn: false)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(AccountText.link), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text(AccountText.link));
    await tester.pumpAndSettle();
    expect(find.text(AccountText.loginTitle), findsOneWidget);
    expect(find.widgetWithText(FilledButton, AccountText.button), findsNothing);
  });
}
