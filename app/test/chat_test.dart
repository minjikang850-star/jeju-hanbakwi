import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/controllers/chat_controller.dart';
import 'package:jeju_hanbakwi/logic/chat.dart';
import 'package:jeju_hanbakwi/models/chat.dart';

import 'api_client_test.dart' show jsonResponse;
import 'support.dart';

ChatMessage msg(int id, bool fromUser, String text, {bool failed = false}) =>
    ChatMessage(id: id, fromUser: fromUser, text: text, failed: failed);

void main() {
  group('logic/chat.dart (웹 lib/chat.ts 와 같은 규칙)', () {
    test('cleanMessage: 앞뒤 빈칸을 지우고, 빈 글·500자 넘는 글은 null', () {
      expect(cleanMessage('  노을 명소  '), '노을 명소');
      expect(cleanMessage('   '), isNull);
      expect(cleanMessage('가' * (maxMessage + 1)), isNull);
      expect(cleanMessage('가' * maxMessage), isNotNull);
    });

    test('toHistory: 실패한 말풍선은 빼고 역할·글만', () {
      final h = toHistory([msg(1, true, '협재 어때?'), msg(2, false, '예뻐요'), msg(3, false, '', failed: true)]);
      expect([for (final t in h) t.toJson()], [
        {'role': 'user', 'text': '협재 어때?'},
        {'role': 'model', 'text': '예뻐요'},
      ]);
    });

    test('toHistory: 최근 12개만, 긴 글은 2000자로', () {
      final many = [for (var i = 0; i < 20; i++) msg(i, i.isEven, '말 $i')];
      final h = toHistory(many);
      expect(h, hasLength(maxHistory));
      expect(h.last.text, '말 19');
      expect(toHistory([msg(1, false, '가' * 3000)]).single.text, hasLength(2000));
    });

    test('ChatReply.fromJson 과 코스 순서 한 줄', () {
      final r = ChatReply.fromJson(chatJson);
      expect(r.isCourse, isTrue);
      expect([for (final p in r.places) p.id], [2, 17]);
      expect(courseLine(r.places), '협재해수욕장 → 한림항');
    });

    test('예시 질문은 하는 일마다 하나, 모두 보낼 수 있는 길이 (웹과 같은 5개, 해녀 이야기 포함)', () {
      expect(ChatText.examples, hasLength(5));
      expect(ChatText.examples.last, contains('해녀'));
      for (final e in ChatText.examples) {
        expect(cleanMessage(e), e);
      }
    });
  });

  group('ApiClient.sendChat (POST /coast/chat)', () {
    test('질문과 앞 대화를 JSON 으로 보내고 답을 읽는다', () async {
      late http.Request seen;
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen = req;
          return jsonResponse(chatJson);
        }),
      );
      final reply = await api.sendChat('거기 주차는?', const [ChatTurn(role: 'user', text: '협재 어때?')], token: 'tkn', aiKey: 'AIza_own_key_123456789012');
      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'http://fake/coast/chat');
      expect(seen.body, contains('"message":"거기 주차는?"'));
      expect(seen.body, contains('"history":[{"role":"user","text":"협재 어때?"}]'));
      expect(reply.places.first.title, '협재해수욕장');
      expect(seen.headers['Authorization'], 'Bearer tkn');
      expect(seen.headers['X-Gemini-Key'], 'AIza_own_key_123456789012');
    });

    test('503 이면 서버의 한국어 안내를 담은 ApiException', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((_) async => jsonResponse({'detail': '바당 도우미가 지금 답할 수 없어요.'}, 503)),
      );
      expect(
        () => api.sendChat('안녕', const [], token: 'tkn'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503).having((e) => e.message, 'message', '바당 도우미가 지금 답할 수 없어요.')),
      );
    });
  });

  group('ChatController', () {
    test('보내면 내 말풍선 → 보내는 중 → 답 말풍선', () async {
      final api = FakeApi();
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      expect(c.send('  서쪽 코스 짜줘 '), isTrue);
      expect(c.sending, isTrue);
      expect(c.messages.single.text, '서쪽 코스 짜줘');
      await pumpEventQueue();
      expect(c.sending, isFalse);
      expect(c.messages, hasLength(2));
      expect(c.messages.last.isCourse, isTrue);
      expect(api.chatCalls.single.history, isEmpty);
    });

    test('빈 글 · 보내는 중에는 보내지 않는다', () async {
      final api = FakeApi();
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      expect(c.send('   '), isFalse);
      c.send('하나');
      expect(c.send('둘'), isFalse);
      await pumpEventQueue();
      expect(api.chatCalls, hasLength(1));
    });

    test('두 번째 질문에는 앞 대화를 함께 보낸다 ("거기 주차는?")', () async {
      final api = FakeApi();
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      c.send('협재 어때?');
      await pumpEventQueue();
      c.send('거기 주차는?');
      await pumpEventQueue();
      final history = api.chatCalls.last.history;
      expect([for (final t in history) t.role], ['user', 'model']);
      expect(history.first.text, '협재 어때?');
    });

    test('서버가 못 답하면 실패 말풍선, 다시 보내면 실패 자리를 지우고 같은 질문', () async {
      final api = FakeApi(failChat: true);
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      c.send('노을 명소');
      await pumpEventQueue();
      expect(c.messages.last.failed, isTrue);

      api.failChat = false;
      c.retry();
      await pumpEventQueue();
      expect(c.messages.where((m) => m.failed), isEmpty);
      expect(c.messages, hasLength(2));
      expect(api.chatCalls.map((x) => x.message), ['노을 명소', '노을 명소']);
      expect(api.chatCalls.last.history, isEmpty, reason: '실패한 자리·같은 질문은 앞 대화로 보내지 않음');
    });

    test('새 대화를 누른 뒤 늦게 온 옛 답은 버린다', () async {
      final c = ChatController(api: FakeApi(), auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      c.send('옛 질문');
      c.reset();
      await pumpEventQueue();
      expect(c.messages, isEmpty);
      expect(c.sending, isFalse);
    });

    test('답에 나온 장소의 전체 정보는 처음 한 번만 받는다', () async {
      final api = FakeApi();
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      final first = await c.placeFor(2);
      final again = await c.placeFor(17);
      expect(first?.place.title, '협재해수욕장');
      expect(again?.place.title, '한림항');
      expect(api.placeCalls, 1);
      expect(await c.placeFor(999), isNull);
    });
  });

  group('로그인 · 무료 3번 · 내 키 (docs/api.md 의 POST /coast/chat)', () {
    test('서버 오류 code → 실패 종류, 실패 종류마다 화면 문구가 있다', () {
      expect(failureOf('free_limit'), ChatFailure.freeLimit);
      expect(failureOf('rate_limit'), ChatFailure.rateLimit);
      expect(failureOf('bad_key'), ChatFailure.badKey);
      expect(failureOf('login'), ChatFailure.login);
      expect(failureOf('ai_unavailable'), ChatFailure.down);
      expect(failureOf(null), ChatFailure.down);
      for (final f in ChatFailure.values) {
        expect(ChatText.failures[f]?.title, isNotEmpty);
      }
    });

    test('남은 횟수 한 줄: 무료 남음 · 다 씀 · 내 키 (웹과 같은 문구)', () {
      const q = ChatQuota(freeLimit: 3, freeUsed: 1, freeLeft: 2, perMinute: 5, perDay: 30, todayUsed: 4);
      expect(quotaLine(q, usingOwnKey: false), '무료 2번 남았어요 (전체 3번) · 오늘 4/30번');
      expect(quotaLine(const ChatQuota(freeLimit: 3, freeUsed: 3, freeLeft: 0, perMinute: 5, perDay: 30, todayUsed: 3), usingOwnKey: false),
          contains('무료 3번을 다 썼어요'));
      expect(quotaLine(q, usingOwnKey: true), '내 키로 묻는 중 · 오늘 4/30번');
    });

    test('ApiClient: 오류 본문 {detail: {code, message}} → code · message, 401 은 login', () async {
      final api403 = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((_) async => jsonResponse({'detail': {'code': 'free_limit', 'message': '무료 3번을 다 썼어요.'}}, 403)),
      );
      await expectLater(
        api403.sendChat('안녕', const [], token: 't'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'free_limit').having((e) => e.message, 'message', '무료 3번을 다 썼어요.')),
      );
      final api401 = ApiClient(baseUrl: 'http://fake', client: MockClient((_) async => jsonResponse({'detail': '로그인이 필요합니다.'}, 401)));
      await expectLater(api401.getChatQuota('t'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'login')));
    });

    test('컨트롤러: 로그인 토큰을 보내고, 내 키가 있으면 함께 보낸다', () async {
      final api = FakeApi();
      final key = AiKeyStore(MemoryKeyVault());
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: key);
      c.send('하나');
      await pumpEventQueue();
      expect(api.chatCalls.last.token, 'test-token');
      expect(api.chatCalls.last.aiKey, isNull);
      await key.save('AIzaUserKey_1234567890-abcdefghij');
      c.send('둘');
      await pumpEventQueue();
      expect(api.chatCalls.last.aiKey, 'AIzaUserKey_1234567890-abcdefghij');
    });

    test('컨트롤러: 답을 받으면 남은 횟수를 다시 받고, 무료를 다 쓰면 내 키 칸을 펼친다', () async {
      final api = FakeApi();
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      await c.loadQuota();
      expect(c.quota?.freeLeft, 3);
      expect(c.needKey, isFalse);
      for (var i = 0; i < 3; i++) {
        c.send('질문 $i');
        await pumpEventQueue();
      }
      expect(c.quota?.freeLeft, 0);
      expect(c.needKey, isTrue);
    });

    test('컨트롤러: 무료 끝(free_limit) 실패 말풍선, 로그인 전이면 login 실패 (서버를 부르지 않음)', () async {
      final api = FakeApi(failChat: true)..failChatCode = 'free_limit';
      final c = ChatController(api: api, auth: FakeAuth(), aiKey: AiKeyStore(MemoryKeyVault()));
      c.send('넷째');
      await pumpEventQueue();
      expect(c.messages.last.failure, ChatFailure.freeLimit);
      expect(c.needKey, isTrue);

      final api2 = FakeApi();
      final c2 = ChatController(api: api2, auth: FakeAuth(loggedIn: false), aiKey: AiKeyStore(MemoryKeyVault()));
      c2.send('안녕');
      await pumpEventQueue();
      expect(c2.messages.last.failure, ChatFailure.login);
      expect(api2.chatCalls, isEmpty);
      await c2.loadQuota();
      expect(c2.quota, isNull);
    });
  });
}
