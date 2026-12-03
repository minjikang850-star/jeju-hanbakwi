import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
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

    test('예시 질문은 하는 일마다 하나, 모두 보낼 수 있는 길이 (웹과 같은 4개)', () {
      expect(ChatText.examples, hasLength(4));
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
      final reply = await api.sendChat('거기 주차는?', const [ChatTurn(role: 'user', text: '협재 어때?')]);
      expect(seen.method, 'POST');
      expect(seen.url.toString(), 'http://fake/coast/chat');
      expect(seen.body, contains('"message":"거기 주차는?"'));
      expect(seen.body, contains('"history":[{"role":"user","text":"협재 어때?"}]'));
      expect(reply.places.first.title, '협재해수욕장');
    });

    test('503 이면 서버의 한국어 안내를 담은 ApiException', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((_) async => jsonResponse({'detail': '바당 도우미가 지금 답할 수 없어요.'}, 503)),
      );
      expect(
        () => api.sendChat('안녕', const []),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503).having((e) => e.message, 'message', '바당 도우미가 지금 답할 수 없어요.')),
      );
    });
  });

  group('ChatController', () {
    test('보내면 내 말풍선 → 보내는 중 → 답 말풍선', () async {
      final api = FakeApi();
      final c = ChatController(api: api);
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
      final c = ChatController(api: api);
      expect(c.send('   '), isFalse);
      c.send('하나');
      expect(c.send('둘'), isFalse);
      await pumpEventQueue();
      expect(api.chatCalls, hasLength(1));
    });

    test('두 번째 질문에는 앞 대화를 함께 보낸다 ("거기 주차는?")', () async {
      final api = FakeApi();
      final c = ChatController(api: api);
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
      final c = ChatController(api: api);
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
      final c = ChatController(api: FakeApi());
      c.send('옛 질문');
      c.reset();
      await pumpEventQueue();
      expect(c.messages, isEmpty);
      expect(c.sending, isFalse);
    });

    test('답에 나온 장소의 전체 정보는 처음 한 번만 받는다', () async {
      final api = FakeApi();
      final c = ChatController(api: api);
      final first = await c.placeFor(2);
      final again = await c.placeFor(17);
      expect(first?.place.title, '협재해수욕장');
      expect(again?.place.title, '한림항');
      expect(api.placeCalls, 1);
      expect(await c.placeFor(999), isNull);
    });
  });
}
