import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/logic/sea.dart';
import 'package:jeju_hanbakwi/models/sea_state.dart';

import 'support.dart';

void main() {
  final sea = SeaState.fromJson(seaJson);

  test('지금 바다: 권역 여러 곳을 범위 한 줄로, 단계는 가장 거친 곳 (웹 sea.test.ts 와 같은 규칙)', () {
    final s = seaSummary(sea.areas)!;
    expect(s.wave, '1.0~2.6m');
    expect(s.temp, '17~20℃');
    expect(s.level, 'rough');
    expect(seaSummary(sea.areas.take(1).toList())!.wave, '1.0m');
    expect(seaSummary(const []), isNull);
  });

  test('장소 권역 찾기 · 물때 한 줄 · 기준 시각 · 맛집 숨김', () {
    expect(seaOfArea(sea, '동부')!.waveHeightM, 2.6);
    expect(seaOfArea(null, '동부'), isNull);
    expect(tideLine(sea.areas[0].tide), '물 들어오는 중 · 만조 20:00 · 간조 02:00');
    expect(tideLine(sea.areas[2].tide), '물 빠지는 중 · 간조 15:00');
    expect(tideLine(null), contains('바다누리'));
    expect(updatedTime(sea.updated), '14:00');
    expect(showsSea('해변'), isTrue);
    expect(showsSea('맛집'), isFalse);
  });
}
