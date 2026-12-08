/// 서버 GET · PUT /me/consent 의 답 (docs/api.md).
/// current: 지금 받는 동의서 버전, version · agreedAt: 이 사람이 마지막으로 동의한 버전과 시각 (없으면 null)
class ServerConsent {
  const ServerConsent({required this.current, this.version, this.agreedAt});

  final String current;
  final String? version;
  final String? agreedAt;

  factory ServerConsent.fromJson(Map<String, dynamic> json) => ServerConsent(
        current: json['current'] as String,
        version: json['version'] as String?,
        agreedAt: json['agreed_at'] as String?,
      );
}
