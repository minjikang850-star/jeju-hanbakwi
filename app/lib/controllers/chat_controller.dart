import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/ai_key_store.dart';
import '../auth/auth_service.dart';
import '../logic/chat.dart';
import '../models/chat.dart';
import '../models/coast_place.dart';
import 'safe_notifier.dart';

/// 바당 도우미 대화 상태: 말풍선 목록, 보내는 중인지, 남은 횟수, 보내기 · 다시 보내기 · 새 대화. 웹의 hooks/useChat 과 같습니다.
/// 로그인 토큰과 내 키(있으면)를 함께 보내고, 실패하면 무엇 때문인지(무료 끝 · 속도 · 키 · 로그인)를 말풍선에 남깁니다.
/// 답에 나온 장소를 누르면 상세 화면에 넘길 전체 장소 목록도 여기서 (처음 한 번만) 받아 둡니다.
class ChatController extends ChangeNotifier with SafeNotifier {
  ChatController({required this.api, required this.auth, required this.aiKey});

  final ApiClient api;
  final AuthService auth;
  final AiKeyStore aiKey;

  List<ChatMessage> messages = [];
  bool sending = false;
  ChatQuota? quota; // 못 받았거나 로그인 전이면 null (화면이 남은 횟수 줄을 그리지 않음)
  List<CoastPlace>? _places;
  int _nextId = 1;
  int _session = 0; // "새 대화" 를 누른 뒤 늦게 온 옛 답은 버리기 위한 대화 번호

  /// 내 키 칸을 펼쳐 둘지: 키가 있거나, 무료를 다 썼거나, 방금 키 때문에 실패했을 때
  bool get needKey {
    final last = messages.isEmpty ? null : messages.last;
    final keyFailure = last != null && last.failed && (last.failure == ChatFailure.freeLimit || last.failure == ChatFailure.badKey);
    return aiKey.hasKey || quota?.freeLeft == 0 || keyFailure;
  }

  /// 남은 횟수를 서버에서 다시 받습니다. 못 받아도 대화는 그대로 됩니다.
  Future<void> loadQuota() async {
    final token = auth.accessToken;
    if (token == null) {
      quota = null;
      notifyListeners();
      return;
    }
    try {
      final loaded = await api.getChatQuota(token);
      if (isDisposed) return;
      quota = loaded;
    } on ApiException {
      if (isDisposed) return;
      quota = null;
    }
    notifyListeners();
  }

  /// 보냈으면 true. 빈 글 · 너무 긴 글 · 보내는 중에는 보내지 않습니다.
  bool send(String raw) {
    final text = cleanMessage(raw);
    if (text == null || sending) return false;
    final before = messages.where((m) => !m.failed).toList();
    messages = [...before, ChatMessage.user(_nextId++, text)];
    _ask(text, before);
    return true;
  }

  /// 실패한 자리를 지우고 마지막 내 말을 다시 보냅니다. (키를 넣은 뒤 다시 보낼 때도)
  void retry() {
    if (sending) return;
    final kept = messages.where((m) => !m.failed).toList();
    final lastUser = kept.lastIndexWhere((m) => m.fromUser);
    if (lastUser < 0) return;
    messages = kept;
    _ask(kept[lastUser].text, kept.sublist(0, lastUser));
  }

  void reset() {
    _session++;
    messages = [];
    sending = false;
    notifyListeners();
  }

  /// 답에 나온 장소의 전체 정보 (상세 화면용). 처음 한 번만 서버에서 받습니다. 못 받으면 ApiException.
  Future<({CoastPlace place, List<CoastPlace> all})?> placeFor(int id) async {
    final all = _places ??= await api.getCoastPlaces();
    for (final p in all) {
      if (p.id == id) return (place: p, all: all);
    }
    return null;
  }

  Future<void> _ask(String text, List<ChatMessage> before) async {
    final mine = _session;
    sending = true;
    notifyListeners();
    ChatMessage answer;
    try {
      final token = auth.accessToken;
      if (token == null) throw const ApiException('로그인이 필요해요.', statusCode: 401, code: 'login');
      answer = ChatMessage.fromReply(_nextId++, await api.sendChat(text, toHistory(before), token: token, aiKey: aiKey.key));
    } on ApiException catch (e) {
      // 실패 자리를 말풍선으로 남겨 "다시 보내기" 를 누를 수 있게 합니다. (앞 대화로는 보내지 않음)
      answer = ChatMessage.failure(_nextId++, failureOf(e.code));
    }
    if (isDisposed || mine != _session) return;
    messages = [...messages, answer];
    sending = false;
    notifyListeners();
    await loadQuota();
  }
}
