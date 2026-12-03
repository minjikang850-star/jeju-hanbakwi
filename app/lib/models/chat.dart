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

  const ChatReply({required this.reply, required this.places, required this.isCourse, required this.sources});

  factory ChatReply.fromJson(Map<String, dynamic> json) => ChatReply(
        reply: json['reply'] as String,
        places: [for (final p in json['places'] as List) ChatPlace.fromJson(p as Map<String, dynamic>)],
        isCourse: json['is_course'] as bool,
        sources: [for (final s in json['sources'] as List) s as String],
      );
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
  final bool failed;

  const ChatMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    this.places = const [],
    this.isCourse = false,
    this.sources = const [],
    this.failed = false,
  });

  factory ChatMessage.user(int id, String text) => ChatMessage(id: id, fromUser: true, text: text);

  factory ChatMessage.fromReply(int id, ChatReply reply) => ChatMessage(
        id: id,
        fromUser: false,
        text: reply.reply,
        places: reply.places,
        isCourse: reply.isCourse,
        sources: reply.sources,
      );

  factory ChatMessage.failure(int id) => ChatMessage(id: id, fromUser: false, text: '', failed: true);
}
