// 나만의 바당길 지도의 점 색. 메인 섹션(물놀이 · 배 타기 …)과 같은 이름으로 나눠, 지도만 보고도 어떤 곳인지 알게 합니다.
// 색 값은 theme.dart 의 AppColors.category 한 곳에만 있고, 여기서는 그 이름(key)만 고릅니다. (웹 lib/mapCategory.ts 와 같은 규칙)
import 'coast_filter.dart';

const mapCategories = [
  (key: 'water', label: '물놀이'),
  (key: 'boat', label: '배 타기'),
  (key: 'cliff', label: '해안 절경'),
  (key: 'port', label: '포구·이야기'),
  (key: 'food', label: '맛집'),
  (key: 'cafe', label: '카페'),
];

/// 장소 → 지도 점 색 이름. 카드 왼쪽 위 이름표(badgeOf)와 같은 기준이라 카드와 지도의 분류가 어긋나지 않습니다.
String mapCategoryOf({required String kind, required List<String> tags}) {
  final badge = badgeOf(kind: kind, tags: tags);
  for (final c in mapCategories) {
    if (c.label == badge) return c.key;
  }
  return 'port';
}

/// 지도 점 반지름(화면 픽셀). 섬 전체를 볼 때(확대 10 아래)는 점 수백 개가 해안을 따라 겹쳐 덩어리로 보여서 작게,
/// 당겨 볼수록 손가락으로 누르기 좋게 크게 합니다.
double dotRadiusFor(double zoom) {
  if (zoom < 10) return 4.5;
  if (zoom < 12) return 6;
  return 8;
}
