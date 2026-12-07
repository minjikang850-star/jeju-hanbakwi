import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/load_status.dart';
import '../models/sun_times.dart';
import '../theme.dart';
import 'external_link.dart';
import 'sun_icons.dart';
import '../logic/keep_all.dart';

// 일출·일몰 시각은 서버(GET /coast/sun)가 한국천문연구원에서 받아 온 값만 씁니다.
// 받지 못하면 시각을 지어내지 않고 "--:--" 와 공식 사이트 링크로 안내합니다.

String _timeOf(String spot, SunTimes? times, LoadStatus status) {
  if (status != LoadStatus.ready || times == null) return '--:--';
  return spot == '일출' ? times.sunrise : times.sunset;
}

String _statusText(SunTimes? times, LoadStatus status) => switch (status) {
  LoadStatus.ready when times != null => '${times.date} · ${PlaceText.sunSource}',
  LoadStatus.error => PlaceText.sunError,
  _ => PlaceText.sunLoading,
};

/// 메인의 "오늘 제주 일출·일몰" 상자. 버튼을 누르면 일출·일몰 명소만 거릅니다. (웹의 SunToday)
class SunTodayPanel extends StatelessWidget {
  const SunTodayPanel({super.key, required this.times, required this.status, required this.onPick, this.attached = false});
  final SunTimes? times;
  final LoadStatus status;

  /// true 면 오늘의 바당 추천 카드 아래에 붙는 모양: 자기 카드 없이 위쪽 선 + 추천 카드와 같은 바다색 톤
  final bool attached;

  /// 고른 해시태그 (일출 → "일출", 일몰 → "노을")
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final items = [('일출', '일출'), ('일몰', '노을')];
    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (final (spot, tag) in items) ...[
                if (spot != '일출') const SizedBox(width: 10),
                Expanded(
                  child: _SunBox(
                    spot: spot,
                    caption: '${PlaceText.sunTimeLabel[spot]} · ${PlaceText.sunHeading[spot]} 보기',
                    time: _timeOf(spot, times, status),
                    onTap: () => onPick(tag),
                    sea: attached,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(keepAll(_statusText(times, status)), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          LinkText(label: PlaceText.sunLink, url: times?.sourceUrl ?? SunTimes.officialUrl),
        ],
      ),
    );
    if (!attached) return Card(child: body);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        border: const Border(top: BorderSide(color: AppColors.line)),
      ),
      child: body,
    );
  }
}

/// 장소 상세의 "오늘 공식 시각" 상자. 일출·일몰 명소가 아니면 아무것도 그리지 않습니다. (웹의 PlaceSunInfo)
class PlaceSunInfo extends StatelessWidget {
  const PlaceSunInfo({super.key, required this.spots, required this.times, required this.status});
  final List<String> spots;
  final SunTimes? times;
  final LoadStatus status;

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final spot in spots)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SunBox(spot: spot, caption: PlaceText.sunHeading[spot]!, time: _timeOf(spot, times, status)),
              ),
            Text(keepAll(_statusText(times, status)), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            LinkText(label: PlaceText.sunLink, url: times?.sourceUrl ?? SunTimes.officialUrl),
          ],
        ),
      ),
    );
  }
}

class _SunBox extends StatelessWidget {
  const _SunBox({required this.spot, required this.caption, required this.time, this.onTap, this.sea = false});
  final String spot;
  final String caption;
  final String time;
  final VoidCallback? onTap;

  /// 추천 카드에 붙을 때의 바다색 톤 (흰 바탕 + 옅은 바다색 테두리). 아니면 따뜻한 돌 색
  final bool sea;

  @override
  Widget build(BuildContext context) {
    final accent = sea ? AppColors.primary : AppColors.secondary;
    return Material(
      color: sea ? AppColors.surface : AppColors.jejustone.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: sea ? BorderSide(color: AppColors.primary.withValues(alpha: 0.15)) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(sunIcon(spot), size: 28, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      caption,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent),
                    ),
                    Text(time, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
