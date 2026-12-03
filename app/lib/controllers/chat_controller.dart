import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../logic/chat.dart';
import '../models/chat.dart';
import '../models/coast_place.dart';
import 'safe_notifier.dart';

/// 바당 도우미 대화 상태: 말풍선 목록, 보내는 중인지, 보내기 · 다시 보내기 · 새 대화. 웹의 hooks/useChat 과 같습니다.
/// 답에 나온 장소를 누르면 상세 화면에 넘길 전체 장소 목록도 여기서 (처음 한 번만) 받아 둡니다.
class ChatController extends ChangeNotifier with SafeNotifier {
  ChatController({required this.api});

  final ApiClient api;

  List<ChatMessage> messages = [];
  bool sending = false;
  List<CoastPlace>? _places;
  int _nextId = 1;
  int _session = 0; // "새 대화" 를 누른 뒤 늦게 온 옛 답은 버리기 위한 대화 번호

  /// 보냈으면 true. 빈 글 · 너무 긴 글 · 보내는 중에는 보내지 않습니다.
  bool send(String raw) {
    final text = cleanMessage(raw);
    if (text == null || sending) return false;
    final before = messages.where((m) => !m.failed).toList();
    messages = [...before, ChatMessage.user(_nextId++, text)];
    _ask(text, before);
    return true;
  }

  /// 실패한 자리를 지우고 마지막 내 말을 다시 보냅니다.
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
      answer = ChatMessage.fromReply(_nextId++, await api.sendChat(text, toHistory(before)));
    } on ApiException {
      // 실패 자리를 말풍선으로 남겨 "다시 보내기" 를 누를 수 있게 합니다. (앞 대화로는 보내지 않음)
      answer = ChatMessage.failure(_nextId++);
    }
    if (isDisposed || mine != _session) return;
    messages = [...messages, answer];
    sending = false;
    notifyListeners();
  }
}
