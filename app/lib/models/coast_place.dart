// 해안·포구 한 곳의 모양 (docs/api.md 의 GET /coast). 웹의 lib/coast.ts 와 같은 모양입니다.

/// 종류. 화면은 이 순서(해변 → 해안 명소 → 포구 → 맛집)대로 섹션을 그립니다.
const coastKinds = ['해변', '해안 명소', '포구', '맛집'];

/// 비짓제주와 같은 네 권역.
const coastAreas = ['제주시', '동부', '서귀포시', '서부'];

/// 사진 주소와 출처. 출처는 사진 위에 작게 적어 둡니다.
class CoastImage {
  final String src;
  final String author;
  final String license;
  final String page; // 원본 설명 쪽 주소 (없으면 빈 글자)

  const CoastImage({required this.src, required this.author, required this.license, required this.page});

  /// 화면에 적는 출처 한 줄. 라이선스가 없으면 지은이만.
  String get credit => license.isEmpty ? author : '$author · $license';
}

class CoastPlace {
  final int id;
  final String title;
  final String kind; // coastKinds 중 하나
  final String area; // coastAreas 중 하나
  final String address;
  final double lat;
  final double lng;
  final String oneLiner;
  final List<String> tags;

  /// 사진. 저작권 걱정 없는 사진을 찾은 곳만 있고, 없으면 카드가 대체 그림을 그립니다.
  final CoastImage? image;

  const CoastPlace({
    required this.id,
    required this.title,
    required this.kind,
    required this.area,
    this.address = '',
    required this.lat,
    required this.lng,
    this.oneLiner = '',
    this.tags = const [],
    this.image,
  });

  /// 서버 응답 한 곳 → 앱 모양. 좌표가 없으면 null (지도·거리 계산을 못 해서 목록에서 뺍니다).
  /// 서버는 사진 출처를 "지은이 · 라이선스" 한 칸으로 주므로 다시 둘로 나눕니다.
  static CoastPlace? fromJson(Map<String, dynamic> json) {
    final lat = (json['lat'] as num?)?.toDouble();
    final lng = (json['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return CoastPlace(
      id: json['id'] as int,
      title: json['title'] as String,
      kind: json['kind'] as String,
      area: json['area'] as String,
      address: (json['address'] as String?) ?? '',
      lat: lat,
      lng: lng,
      oneLiner: (json['one_liner'] as String?) ?? '',
      tags: [for (final t in (json['tags'] as List? ?? const [])) t as String],
      image: _imageOf(json),
    );
  }

  static CoastImage? _imageOf(Map<String, dynamic> json) {
    final url = json['image_url'] as String?;
    if (url == null || url.isEmpty) return null;
    final credit = (json['image_credit'] as String?) ?? '';
    final cut = credit.lastIndexOf(' · ');
    return CoastImage(
      src: url,
      author: cut < 0 ? credit : credit.substring(0, cut),
      license: cut < 0 ? '' : credit.substring(cut + 3),
      page: (json['image_source_url'] as String?) ?? '',
    );
  }
}
