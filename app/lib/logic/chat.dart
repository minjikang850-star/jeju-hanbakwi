// 바당 도우미 챗봇의 계산(순수 함수). 웹의 web/src/lib/chat.ts 와 같은 규칙입니다.
import '../models/chat.dart';

const maxMessage = 500; // 한 번에 보낼 수 있는 글자 수 (서버도 같은 한도로 검사)
const maxHistory = 12; // 서버에 함께 보내는 앞 대화 수 (오래된 것부터 잘라 냄)
const _maxTurnText = 2000;

/// 보낼 수 있는 글이면 앞뒤 빈칸을 지운 글, 아니면 null (빈 글·너무 긴 글).
String? cleanMessage(String text) {
  final t = text.trim();
  return t.isNotEmpty && t.length <= maxMessage ? t : null;
}

/// 서버에 보낼 앞 대화: 실패한 말풍선은 빼고, 최근 [maxHistory] 개만, 너무 긴 글은 자릅니다.
List<ChatTurn> toHistory(List<ChatMessage> messages) {
  final kept = messages.where((m) => !m.failed).toList();
  final recent = kept.length > maxHistory ? kept.sublist(kept.length - maxHistory) : kept;
  return [
    for (final m in recent)
      ChatTurn(role: m.fromUser ? 'user' : 'model', text: m.text.length > _maxTurnText ? m.text.substring(0, _maxTurnText) : m.text),
  ];
}

/// 코스 답의 들르는 순서 한 줄: "한림항 → 협재해수욕장"
String courseLine(List<ChatPlace> places) => places.map((p) => p.title).join(' → ');
