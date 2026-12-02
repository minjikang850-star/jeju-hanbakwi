/// 제주의 그날 일출·일몰 시각 (docs/api.md 의 GET /coast/sun, 한국천문연구원 공식 값).
class SunTimes {
  final String date; // "2026-12-01"
  final String location; // "제주"
  final String sunrise; // "07:24"
  final String sunset; // "17:25"
  final String source;
  final String sourceUrl;

  const SunTimes({
    required this.date,
    required this.location,
    required this.sunrise,
    required this.sunset,
    required this.source,
    required this.sourceUrl,
  });

  factory SunTimes.fromJson(Map<String, dynamic> json) => SunTimes(
        date: json['date'] as String,
        location: json['location'] as String,
        sunrise: json['sunrise'] as String,
        sunset: json['sunset'] as String,
        source: json['source'] as String,
        sourceUrl: json['source_url'] as String,
      );

  /// 시각을 못 받았을 때 안내하는 공식 사이트 (서버가 주는 source_url 과 같은 곳)
  static const officialUrl = 'https://astro.kasi.re.kr/life/pageView/9';
}
