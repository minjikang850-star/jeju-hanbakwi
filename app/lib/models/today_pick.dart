import 'coast_place.dart';

// 오늘의 바당 추천 (docs/api.md 의 GET /coast/today). 웹의 lib/today.ts 와 같은 모양입니다.
// 시각 · 계절 · 날씨 판단은 서버가 하고, 앱은 받은 주제와 장소를 보여 주기만 합니다.

class TodayWeather {
  final String summary; // "이슬비"
  final num temp; // ℃
  final num wind; // m/s
  final bool rain;

  const TodayWeather({required this.summary, required this.temp, required this.wind, required this.rain});

  factory TodayWeather.fromJson(Map<String, dynamic> json) => TodayWeather(
        summary: json['summary'] as String,
        temp: json['temp'] as num,
        wind: json['wind'] as num,
        rain: json['rain'] as bool,
      );
}

class TodayPick {
  final String date; // "2026-12-07"
  final String season; // "겨울"
  final String timeLabel; // "낮"
  final TodayWeather? weather; // 날씨 서비스가 답하지 않으면 null
  final String themeKey; // shelter · night · sunrise · sunset · swim · boat · walk · scenic
  final String title;
  final String reason;
  final String tag; // 주제를 대표하는 해시태그 (예: "카페")
  final List<CoastPlace> places;
  final List<String> sources;

  const TodayPick({
    required this.date,
    required this.season,
    required this.timeLabel,
    required this.weather,
    required this.themeKey,
    required this.title,
    required this.reason,
    required this.tag,
    required this.places,
    required this.sources,
  });

  factory TodayPick.fromJson(Map<String, dynamic> json) {
    final theme = json['theme'] as Map<String, dynamic>;
    final weather = json['weather'] as Map<String, dynamic>?;
    return TodayPick(
      date: json['date'] as String,
      season: json['season'] as String,
      timeLabel: json['time_label'] as String,
      weather: weather == null ? null : TodayWeather.fromJson(weather),
      themeKey: theme['key'] as String,
      title: theme['title'] as String,
      reason: theme['reason'] as String,
      tag: theme['tag'] as String,
      // 좌표 없는 곳은 CoastPlace.fromJson 이 null 을 주므로 뺍니다.
      places: [for (final p in (json['places'] as List).cast<Map<String, dynamic>>()) ?CoastPlace.fromJson(p)],
      sources: (json['sources'] as List).cast<String>(),
    );
  }

  /// 지금 상황을 작은 칩으로: ["겨울 낮", "이슬비 20℃", "바람 6.4m/s"] (날씨를 못 받으면 앞의 하나만). 웹의 situationChips 와 같음
  List<String> get chips => [
        '$season $timeLabel',
        if (weather != null) ...['${weather!.summary} ${weather!.temp}℃', '바람 ${weather!.wind}m/s'],
      ];

  /// 메인 카드에 깔 바다 사진 한 장 (웹의 coverOf 와 같음).
  /// 1) 추천 장소 중 바다 사진(맛집이 아닌 곳) → 2) 비 오는 날처럼 추천이 모두 가게면, 전체 장소의 바다 사진 중 날짜로 돌려 한 장
  /// → 3) 사진 있는 추천 장소 → 4) 없으면 null (대체 색)
  CoastPlace? coverOf([List<CoastPlace> all = const []]) {
    bool isSea(CoastPlace p) => p.image != null && p.kind != '맛집';
    for (final p in places) {
      if (isSea(p)) return p;
    }
    final seas = all.where(isSea).toList();
    if (seas.isNotEmpty) {
      final parsed = DateTime.tryParse(date);
      final day = parsed == null ? 0 : DateTime.utc(parsed.year, parsed.month, parsed.day).millisecondsSinceEpoch ~/ 86400000;
      return seas[day % seas.length];
    }
    for (final p in places) {
      if (p.image != null) return p;
    }
    return null;
  }
}
