// 지금 바다 상태를 화면 글로 바꾸는 순수 함수. 웹 lib/sea.ts 와 같은 규칙입니다.
import '../brand.dart';
import '../models/sea_state.dart';

/// 장소의 권역 바다. 없으면 null
SeaArea? seaOfArea(SeaState? state, String area) {
  for (final a in state?.areas ?? const <SeaArea>[]) {
    if (a.area == area) return a;
  }
  return null;
}

/// 물때 한 줄: "물 들어오는 중 · 만조 20:00 · 간조 02:00"
String tideLine(SeaTide? tide) {
  if (tide == null) return SeaText.tideUnknown;
  return [
    SeaText.tideTrend[tide.trend] ?? '',
    if (tide.nextHigh != null) '${SeaText.high} ${tide.nextHigh}',
    if (tide.nextLow != null) '${SeaText.low} ${tide.nextLow}',
  ].join(' · ');
}

/// "2026-12-07T14:00" → "14:00"
String updatedTime(String updated) => updated.length >= 16 ? updated.substring(11, 16) : updated;

/// 바다 정보가 의미 있는 장소인가 (맛집 · 카페는 숨김)
bool showsSea(String kind) => kind != '맛집';
