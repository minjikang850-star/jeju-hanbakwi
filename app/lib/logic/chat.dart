// 바당 도우미 챗봇의 계산(순수 함수). 웹의 web/src/lib/chat.ts 와 같은 규칙입니다.
import '../brand.dart';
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

/// 서버 오류 code → 실패 종류 (웹 lib/chat.ts 의 failureOf)
ChatFailure failureOf(String? code) => switch (code) {
      'login' => ChatFailure.login,
      'free_limit' => ChatFailure.freeLimit,
      'rate_limit' => ChatFailure.rateLimit,
      'bad_key' => ChatFailure.badKey,
      _ => ChatFailure.down,
    };

/// 입력칸 위에 보여 줄 남은 횟수 한 줄. 내 키를 쓰면 무료 횟수를 쓰지 않습니다. (문구는 brand.dart)
String quotaLine(ChatQuota quota, {required bool usingOwnKey}) {
  final today = ChatText.quotaToday(quota.todayUsed, quota.perDay);
  if (usingOwnKey) return '${ChatText.quotaOwnKey} · $today';
  if (quota.freeLeft > 0) return '${ChatText.quotaFreeLeft(quota.freeLeft, quota.freeLimit)} · $today';
  return ChatText.quotaFreeUsedUp(quota.freeLimit);
}
