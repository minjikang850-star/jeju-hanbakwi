import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/logic/map_category.dart';
import 'package:jeju_hanbakwi/theme.dart';

void main() {
  test('지도 점 색: 카드 이름표와 같은 기준 (웹 mapCategory.test.ts 와 같은 예)', () {
    expect(mapCategoryOf(kind: '해변', tags: ['물가 체험']), 'water');
    expect(mapCategoryOf(kind: '포구', tags: ['배·물 체험']), 'boat');
    expect(mapCategoryOf(kind: '해안 명소', tags: ['지질·풍경']), 'cliff');
    expect(mapCategoryOf(kind: '포구', tags: ['포구']), 'port');
    expect(mapCategoryOf(kind: '맛집', tags: []), 'food');
    expect(mapCategoryOf(kind: '맛집', tags: ['카페']), 'cafe');
  });

  test('모든 종류에 색이 있고 이름이 겹치지 않음', () {
    final keys = [for (final c in mapCategories) c.key];
    expect(keys.toSet().length, keys.length);
    for (final k in keys) {
      expect(AppColors.category[k], isNotNull, reason: k);
    }
  });

  test('지도 점 크기: 섬 전체(확대 10 아래)는 작게, 당길수록 크게', () {
    expect(dotRadiusFor(9.3), 4.5);
    expect(dotRadiusFor(10), 6);
    expect(dotRadiusFor(11.9), 6);
    expect(dotRadiusFor(13), 8);
  });
}
