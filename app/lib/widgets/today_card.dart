import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/load_status.dart';
import '../models/coast_place.dart';
import '../models/today_pick.dart';
import '../theme.dart';
import 'coast_photo.dart';

// "오늘의 바당 추천". 메인에는 자리를 적게 차지하도록 바다 사진 카드 하나만 두고,
// 누르면 추천 장소 화면(TodayScreen)으로 들어갑니다. (웹의 components/TodayPick.tsx 와 같음)

IconData _iconOf(String themeKey) => switch (themeKey) {
      'shelter' => Icons.umbrella,
      'night' => Icons.nightlight_round,
      'sunrise' => Icons.wb_twilight,
      'sunset' => Icons.wb_twilight,
      'swim' || 'boat' => Icons.waves,
      'walk' => Icons.wb_sunny,
      _ => Icons.air, // scenic
    };

/// 지금 상황 칩 + 주제 이유. 메인 카드와 추천 화면이 함께 씁니다.
class TodaySituation extends StatelessWidget {
  const TodaySituation({super.key, required this.pick, this.onTint = false});
  final TodayPick pick;

  /// 옅은 바다색 상자 위에 놓이면 칩을 흰 바탕으로
  final bool onTint;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: AppColors.primary,
          child: Icon(_iconOf(pick.themeKey), size: 18, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in pick.chips)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: onTint ? AppColors.surface : AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(c, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(pick.reason, style: const TextStyle(fontSize: 14, color: AppColors.ink)),
            ],
          ),
        ),
      ],
    );
  }
}

/// 메인 배너 아래의 사진 카드 한 장. 불러오는 중 · 오류(다시 시도)도 이 자리에서만 보여 줍니다.
class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.pick, required this.status, required this.all, required this.onRetry, required this.onOpen});
  final TodayPick? pick;
  final LoadStatus status;

  /// 전체 장소 — 추천이 모두 가게일 때 바다 사진을 여기서 고릅니다.
  final List<CoastPlace> all;
  final VoidCallback onRetry;
  final ValueChanged<TodayPick> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = pick;
    if (status != LoadStatus.ready || p == null) {
      final failed = status == LoadStatus.error;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(child: Text(failed ? TodayText.error : TodayText.loading, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
              if (failed) TextButton(onPressed: onRetry, child: const Text(TodayText.retry)),
            ],
          ),
        ),
      );
    }
    final cover = p.coverOf(all);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen(p),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cover != null)
                    CoastPhoto(place: cover)
                  else
                    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.primary, AppColors.seaglass]))),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, size: 13, color: Colors.white),
                          SizedBox(width: 4),
                          Text(TodayText.eyebrow, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  if (cover != null)
                    Positioned(
                      left: 40,
                      right: 6,
                      bottom: 6,
                      child: Align(alignment: Alignment.centerRight, child: PhotoCredit(place: cover, prefix: '사진: ${cover.title} · ')),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  TodaySituation(pick: p),
                  if (p.places.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(TodayText.open(p.places.length),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                            const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
