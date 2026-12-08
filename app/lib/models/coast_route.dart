import 'package:latlong2/latlong.dart';

/// 도로 한 구간 (앞 장소 → 다음 장소). docs/api.md 의 GET /coast/route 의 legs
class RoadLeg {
  final int fromId;
  final int toId;
  final double km;
  final int minutes;

  const RoadLeg({required this.fromId, required this.toId, required this.km, required this.minutes});

  factory RoadLeg.fromJson(Map<String, dynamic> json) => RoadLeg(
        fromId: json['from_id'] as int,
        toId: json['to_id'] as int,
        km: (json['km'] as num).toDouble(),
        minutes: (json['minutes'] as num).toInt(),
      );
}

/// 코스의 실제 도로 거리·시간과 지도에 그릴 도로 선 (docs/api.md 의 GET /coast/route)
class CoastRoute {
  final String source;
  final List<RoadLeg> legs;
  final List<LatLng> path; // 지도에 그릴 도로 선
  final double totalKm;
  final int totalMinutes;

  const CoastRoute({
    required this.source,
    required this.legs,
    required this.path,
    required this.totalKm,
    required this.totalMinutes,
  });

  factory CoastRoute.fromJson(Map<String, dynamic> json) => CoastRoute(
        source: json['source'] as String,
        legs: [for (final l in json['legs'] as List) RoadLeg.fromJson(l as Map<String, dynamic>)],
        // 서버는 [위도, 경도] 두 칸짜리 목록으로 줍니다.
        path: [
          for (final p in json['path'] as List) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
        ],
        totalKm: (json['total_km'] as num).toDouble(),
        totalMinutes: (json['total_minutes'] as num).toInt(),
      );
}
