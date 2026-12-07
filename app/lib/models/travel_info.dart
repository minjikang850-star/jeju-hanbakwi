/// 장소 한 곳의 여행 정보 (docs/api.md 의 GET /coast/{id}/info).
/// 대부분 한국관광공사 TourAPI 공식 값이고, TourAPI 에 없는 맛집 몇 곳은 카카오맵에서 옮겨 적은 값입니다 — 어디서 왔는지는 [source].
class TravelInfo {
  final int placeId;
  final String status; // official(정보 있음) · shops(가게마다 다름) · none(정보 없음)
  final Map<String, String?> fields; // 키는 [travelFieldKeys]. 없는 칸은 null — 화면에서 줄째 뺍니다
  final String source;
  final String? updated; // 공식 정보 수정일 "2026-11-24"

  const TravelInfo({required this.placeId, required this.status, required this.fields, required this.source, this.updated});

  bool get hasFields => status == 'official';

  factory TravelInfo.fromJson(Map<String, dynamic> json) => TravelInfo(
        placeId: json['place_id'] as int,
        status: json['status'] as String,
        fields: {for (final e in (json['fields'] as Map<String, dynamic>).entries) e.key: e.value as String?},
        source: json['source'] as String,
        updated: json['updated'] as String?,
      );
}

/// 기본 정보 표에 보여 주는 칸과 순서. 서버가 주는 access(길·출입구) · transit(대중교통)은 글이 길어 뺐습니다. (웹의 web/src/lib/place.ts 의 TRAVEL_FIELD_KEYS 와 같음). 이름표는 brand.dart 의 PlaceText.infoLabels
const travelFieldKeys = [
  'hours', 'closed', 'fee', 'parking', 'restroom', 'shower', 'pet', 'stroller', 'wheelchair', 'family', 'contact', //
];
