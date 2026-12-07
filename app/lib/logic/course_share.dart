// 추천 코스 공유 링크. 코스는 화면에서 조건으로 짜므로 장소 목록 대신 조건을 웹 주소에 담습니다.
// 받은 사람은 웹(/coast/course)에서 같은 조건으로 같은 코스를 봅니다. (웹의 lib/courseShare.ts 와 같은 주소)

/// 조건 → /coast/course?d=하루&a=서부&t=view,food&tag=노을,카페&w=연인과&v=1&m=walk. 기본값(하루 · 동부 · 차 · 첫 코스)은 뺍니다.
String courseSharePath({
  required String duration,
  required String area,
  required List<String> tastes,
  required List<String> picked,
  required String? companion,
  required int variant,
  required String mode,
}) {
  final params = <String, String>{
    if (duration != '하루') 'd': duration,
    if (area != '동부') 'a': area,
    if (tastes.isNotEmpty) 't': tastes.join(','),
    if (picked.isNotEmpty) 'tag': picked.join(','),
    'w': ?companion,
    if (variant > 0) 'v': '$variant',
    if (mode != 'car') 'm': mode,
  };
  if (params.isEmpty) return '/coast/course';
  // 웹의 URLSearchParams 와 같게 적고(빈칸은 +), 쉼표는 그대로 두어 링크를 읽기 쉽게
  final query = params.entries
      .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value).replaceAll('%2C', ',')}')
      .join('&');
  return '/coast/course?$query';
}
