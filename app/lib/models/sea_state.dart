/// 지금 제주 바다 상태 (docs/api.md 의 GET /coast/sea, Open-Meteo Marine 예측값).
/// 단계는 코드(calm · moderate …)로 오고, 화면 문구는 brand.dart 의 SeaText 에서 고릅니다.
class SeaTide {
  final double nowM;
  final String trend; // rising · falling
  final String? nextHigh; // "20:00" (추정)
  final String? nextLow;

  const SeaTide({required this.nowM, required this.trend, this.nextHigh, this.nextLow});

  factory SeaTide.fromJson(Map<String, dynamic> json) => SeaTide(
        nowM: (json['now_m'] as num).toDouble(),
        trend: json['trend'] as String,
        nextHigh: json['next_high'] as String?,
        nextLow: json['next_low'] as String?,
      );
}

class SeaArea {
  final String area; // 권역 이름
  final double waveHeightM;
  final String waveLevel; // calm · moderate · high · rough
  final double waterTempC;
  final String waterFeel; // cold · cool · warm
  final SeaTide? tide;

  const SeaArea({
    required this.area,
    required this.waveHeightM,
    required this.waveLevel,
    required this.waterTempC,
    required this.waterFeel,
    this.tide,
  });

  factory SeaArea.fromJson(Map<String, dynamic> json) => SeaArea(
        area: json['area'] as String,
        waveHeightM: (json['wave_height_m'] as num).toDouble(),
        waveLevel: json['wave_level'] as String,
        waterTempC: (json['water_temp_c'] as num).toDouble(),
        waterFeel: json['water_feel'] as String,
        tide: json['tide'] == null ? null : SeaTide.fromJson(json['tide'] as Map<String, dynamic>),
      );
}

class SeaState {
  final List<SeaArea> areas;
  final String updated; // "2026-12-07T14:00"
  final String source; // "기상청 해수욕장 관측 · Open-Meteo Marine" (실제로 쓴 곳만)
  final String sourceUrl;
  final String tideUrl; // 공식 물때 (국립해양조사원 바다누리)

  const SeaState({required this.areas, required this.updated, required this.source, required this.sourceUrl, required this.tideUrl});

  factory SeaState.fromJson(Map<String, dynamic> json) => SeaState(
        areas: [for (final a in json['areas'] as List) SeaArea.fromJson(a as Map<String, dynamic>)],
        updated: json['updated'] as String,
        source: json['source'] as String,
        sourceUrl: json['source_url'] as String,
        tideUrl: json['tide_url'] as String,
      );
}
