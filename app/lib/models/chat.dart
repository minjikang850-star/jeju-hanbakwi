/// 바당 도우미 챗봇의 자료 모양 (docs/api.md 의 POST /coast/chat). 웹의 web/src/lib/chat.ts 와 같습니다.
library;

/// 답에 나온 장소 하나 (DB 에 있는 곳만 옵니다).
class ChatPlace {
  final int id;
  final String title;
  final String kind;
  final String area;

  const ChatPlace({required this.id, required this.title, required this.kind, required this.area});

  factory ChatPlace.fromJson(Map<String, dynamic> json) => ChatPlace(
        id: json['id'] as int,
        title: json['title'] as String,
        kind: json['kind'] as String,
        area: json['area'] as String,
      );
}

/// 서버의 답. isCourse 면 places 가 들르는 순서(서버가 이동 거리가 가장 짧게 정한 순서)입니다.
class ChatReply {
  final String reply;
  final List<ChatPlace> places;
  final bool isCourse;
  final List<String> sources;
  final List<ChatLink> links; // 바뀌는 정보를 확인할 공식 링크 (서버가 정함, 옛 서버는 없음)

  const ChatReply({required this.reply, required this.places, required this.isCourse, required this.sources, this.links = const []});

  factory ChatReply.fromJson(Map<String, dynamic> json) => ChatReply(
        reply: json['reply'] as String,
        places: [for (final p in json['places'] as List) ChatPlace.fromJson(p as Map<String, dynamic>)],
        isCourse: json['is_course'] as bool,
        sources: [for (final s in json['sources'] as List) s as String],
        links: [for (final l in (json['links'] as List?) ?? const []) ChatLink.fromJson(l as Map<String, dynamic>)],
      );
}

/// 답 아래 공식 링크 하나 (docs/api.md 의 links)
class ChatLink {
  final String label;
  final String url;
  const ChatLink({required this.label, required this.url});

  factory ChatLink.fromJson(Map<String, dynamic> json) => ChatLink(label: json['label'] as String, url: json['url'] as String);
}

/// 서버에 함께 보내는 앞 대화 한 개. role 은 'user' 또는 'model'.
class ChatTurn {
  final String role;
  final String text;

  const ChatTurn({required this.role, required this.text});

  Map<String, dynamic> toJson() => {'role': role, 'text': text};
}

/// 화면에 쌓이는 말풍선 하나. failed 는 서버가 답하지 못한 자리("다시 보내기" 가 붙음).
class ChatMessage {
  final int id;
  final bool fromUser;
  final String text;
  final List<ChatPlace> places;
  final bool isCourse;
  final List<String> sources;
  final List<ChatLink> links;
  final bool failed;
  final ChatFailure failure; // failed 일 때 무엇 때문인지 (화면 문구가 달라짐)

  const ChatMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    this.places = const [],
    this.isCourse = false,
    this.sources = const [],
    this.links = const [],
    this.failed = false,
    this.failure = ChatFailure.down,
  });

  factory ChatMessage.user(int id, String text) => ChatMessage(id: id, fromUser: true, text: text);

  factory ChatMessage.fromReply(int id, ChatReply reply) => ChatMessage(
        id: id,
        fromUser: false,
        text: reply.reply,
        places: reply.places,
        isCourse: reply.isCourse,
        sources: reply.sources,
        links: reply.links,
      );

  factory ChatMessage.failure(int id, [ChatFailure failure = ChatFailure.down]) =>
      ChatMessage(id: id, fromUser: false, text: '', failed: true, failure: failure);
}

/// 실패한 말풍선이 어떤 실패인지. 서버 오류 code 와 같은 뜻 (그 밖은 down: 서버·AI 가 답하지 못함)
enum ChatFailure { login, freeLimit, rateLimit, badKey, down }

/// 서버 GET /coast/chat/quota (docs/api.md)
class ChatQuota {
  final int freeLimit;
  final int freeUsed;
  final int freeLeft;
  final int perMinute;
  final int perDay;
  final int todayUsed;

  const ChatQuota({
    required this.freeLimit,
    required this.freeUsed,
    required this.freeLeft,
    required this.perMinute,
    required this.perDay,
    required this.todayUsed,
  });

  factory ChatQuota.fromJson(Map<String, dynamic> json) => ChatQuota(
        freeLimit: json['free_limit'] as int,
        freeUsed: json['free_used'] as int,
        freeLeft: json['free_left'] as int,
        perMinute: json['per_minute'] as int,
        perDay: json['per_day'] as int,
        todayUsed: json['today_used'] as int,
      );
}

/// 서버 POST /coast/chat/key-check 의 답. 키 값은 담지 않습니다.
class KeyCheck {
  final bool ok;
  final String message;

  const KeyCheck({required this.ok, required this.message});

  factory KeyCheck.fromJson(Map<String, dynamic> json) => KeyCheck(ok: json['ok'] as bool, message: json['message'] as String);
}
