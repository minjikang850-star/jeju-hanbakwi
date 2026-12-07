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
  final ({double min, double max})? wave; // 섬 둘레 파도(m). 못 받으면 null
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
    this.wave,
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
    final wave = json['wave'] as Map<String, dynamic>?; // 예전 서버에는 없음
    return TodayPick(
      date: json['date'] as String,
      season: json['season'] as String,
      timeLabel: json['time_label'] as String,
      weather: weather == null ? null : TodayWeather.fromJson(weather),
      wave: wave == null ? null : (min: (wave['min_m'] as num).toDouble(), max: (wave['max_m'] as num).toDouble()),
      themeKey: theme['key'] as String,
      title: theme['title'] as String,
      reason: theme['reason'] as String,
      tag: theme['tag'] as String,
      // 좌표 없는 곳은 CoastPlace.fromJson 이 null 을 주므로 뺍니다.
      places: [for (final p in (json['places'] as List).cast<Map<String, dynamic>>()) ?CoastPlace.fromJson(p)],
      sources: (json['sources'] as List).cast<String>(),
    );
  }

  /// 지금 상황을 작은 칩으로: ["겨울 낮", "이슬비 20℃", "바람 6.4m/s", "파도 1.0~1.6m"] (못 받은 값은 빼고). 웹의 situationChips 와 같음
  List<String> get chips => [
        '$season $timeLabel',
        if (weather != null) ...['${weather!.summary} ${weather!.temp}℃', '바람 ${weather!.wind}m/s'],
        if (wave case final w?) '파도 ${_range(w.min, w.max)}m',
      ];

  static String _range(double lo, double hi) {
    final (a, b) = (lo.toStringAsFixed(1), hi.toStringAsFixed(1));
    return a == b ? a : '$a~$b';
  }

  /// 메인 카드에 깔 사진 한 장 — 추천 장소 안에서만 고릅니다 (웹의 coverOf 와 같음).
  /// 추천에 바다가 있으면 그 바다 사진, 없으면(비 오는 날 가게만) 사진 있는 추천 장소 중 첫 곳, 하나도 없으면 null (대체 색)
  CoastPlace? get cover {
    for (final p in places) {
      if (isSeaPhoto(p)) return p;
    }
    for (final p in places) {
      if (p.image != null) return p;
    }
    return null;
  }
}

/// 바다 사진으로 볼 곳 (맛집이 아닌 해변 · 해안 명소 · 포구)
bool isSeaPhoto(CoastPlace p) => p.image != null && p.kind != '맛집';
