import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/consent_controller.dart';
import 'package:jeju_hanbakwi/logic/consent.dart';
import 'package:jeju_hanbakwi/models/consent.dart';

import 'support.dart';

void main() {
  group('동의 계산 (웹 lib/consent.ts 와 같은 규칙)', () {
    test('필수 두 개를 모두 체크해야 동의할 수 있음', () {
      expect(canAgree(collect: true, age14: true), isTrue);
      expect(canAgree(collect: true, age14: false), isFalse);
      expect(canAgree(collect: false, age14: true), isFalse);
    });

    test('이 기기에 지금 버전 동의가 없으면 로그인 전에 묻기', () {
      expect(needsConsentBeforeLogin(null, '2026-12-04'), isTrue);
      expect(needsConsentBeforeLogin('2026-01-01', '2026-12-04'), isTrue, reason: '동의서가 바뀜');
      expect(needsConsentBeforeLogin('2026-12-04', '2026-12-04'), isFalse);
    });

    test('로그인 뒤: 서버에 있으면 done, 기기에만 있으면 send, 어디에도 없으면 ask', () {
      const agreed = ServerConsent(current: '2026-12-04', version: '2026-12-04');
      const none = ServerConsent(current: '2026-12-04');
      const old = ServerConsent(current: '2026-12-04', version: '2026-01-01');
      expect(afterLoginStep(agreed, null), AfterLoginStep.done);
      expect(afterLoginStep(none, '2026-12-04'), AfterLoginStep.send);
      expect(afterLoginStep(none, null), AfterLoginStep.ask);
      expect(afterLoginStep(old, '2026-01-01'), AfterLoginStep.ask);
    });

    test('서버 답 모양 (docs/api.md)', () {
      final c = ServerConsent.fromJson({'current': '2026-12-04', 'version': null, 'agreed_at': null});
      expect(c.current, '2026-12-04');
      expect(c.version, isNull);
    });
  });

  group('ConsentController', () {
    test('로그인 전: 동의하면 기기에 저장하고 로그인, 로그인 뒤 서버에 기록', () async {
      final api = FakeApi()..consentVersion = null;
      final auth = FakeAuth(loggedIn: false);
      final vault = MemoryKeyVault();
      final asked = <ConsentMode>[];
      final c = ConsentController(api: api, auth: auth, vault: vault)
        ..ask = (mode, _) async {
          asked.add(mode);
          return true;
        };
      await c.start();

      await auth.signInWithGoogle();
      await pumpEventQueue();
      expect(asked, [ConsentMode.before]);
      expect(auth.signInCalls, 1);
      expect(await vault.read(), PrivacyText.version);
      expect(api.consentPuts, [PrivacyText.version], reason: '기기에서 동의한 것을 서버에 남김');

      // 다음 로그인은 묻지 않음
      await auth.signOut();
      await auth.signInWithGoogle();
      expect(asked, hasLength(1));
      c.dispose();
    });

    test('로그인 전: 취소하면 로그인하지 않고 저장하지 않음', () async {
      final auth = FakeAuth(loggedIn: false);
      final vault = MemoryKeyVault();
      final c = ConsentController(api: FakeApi(), auth: auth, vault: vault)..ask = (_, _) async => false;
      await c.start();
      await auth.signInWithGoogle();
      expect(auth.signInCalls, 0);
      expect(await vault.read(), isNull);
      c.dispose();
    });

    test('로그인 뒤 기록이 없으면 묻고, 저장에 실패하면 오류와 함께 다시 물음', () async {
      final api = FakeApi()
        ..consentVersion = null
        ..failConsent = false;
      final auth = FakeAuth();
      final errors = <String?>[];
      final c = ConsentController(api: api, auth: auth, vault: MemoryKeyVault())
        ..ask = (mode, error) async {
          errors.add(error);
          // 첫 동의 뒤 서버 저장이 한 번 실패하도록
          api.failConsent = errors.length == 1;
          return true;
        };
      await c.start();
      await pumpEventQueue();
      expect(errors, [null, PrivacyText.saveError]);
      expect(api.consentPuts, [PrivacyText.version]);
      expect(auth.loggedIn, isTrue);
      c.dispose();
    });

    test('서버가 꺼져 있으면 묻지 않고 그대로 둠 (다음에 다시 확인)', () async {
      final api = FakeApi()..failConsent = true;
      final auth = FakeAuth();
      var asked = 0;
      final c = ConsentController(api: api, auth: auth, vault: MemoryKeyVault())
        ..ask = (_, _) async {
          asked++;
          return true;
        };
      await c.start();
      await pumpEventQueue();
      expect(asked, 0);
      expect(auth.loggedIn, isTrue);
      c.dispose();
    });
  });
}
