import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/keep_all.dart';
import '../logic/sea.dart';
import '../models/sea_state.dart';
import '../theme.dart';
import 'external_link.dart';

// 바다 값은 서버(GET /coast/sea)가 받아 온 값(기상청 관측 · Open-Meteo 예측)만 씁니다. 못 받으면 칸을 통째로 숨깁니다. (웹 PlaceSeaInfo 와 같음)

/// 파도 단계 이름표. 잔잔 · 보통은 바다색, 높음은 돌색, 거침은 눈에 띄는 빨강
class SeaLevelTag extends StatelessWidget {
  const SeaLevelTag({super.key, required this.level});
  final String level;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (level) {
      'rough' => (AppColors.heart, AppColors.surface),
      'high' => (AppColors.jejustone.withValues(alpha: 0.2), AppColors.secondary),
      _ => (AppColors.primary.withValues(alpha: 0.1), AppColors.primary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(SeaText.level[level] ?? level, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

/// 장소 상세의 "그 권역 바다 지금": 파도 · 수온 · 물때. 맛집이거나 값이 없으면 아무것도 그리지 않습니다.
class PlaceSeaInfo extends StatelessWidget {
  const PlaceSeaInfo({super.key, required this.kind, required this.area, required this.sea});
  final String kind;
  final String area;
  final SeaState? sea;

  @override
  Widget build(BuildContext context) {
    final s = sea;
    final here = showsSea(kind) ? seaOfArea(s, area) : null;
    if (s == null || here == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(SeaText.placeHeading(area), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
              const SizedBox(height: 8),
              _Row(
                icon: Icons.waves,
                children: [
                  Text('${SeaText.wave} ${here.waveHeightM.toStringAsFixed(1)}m',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  SeaLevelTag(level: here.waveLevel),
                ],
              ),
              _Row(
                icon: Icons.thermostat,
                children: [
                  Text('${SeaText.temp} ${here.waterTempC.toStringAsFixed(1)}℃',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  Text(SeaText.feel[here.waterFeel] ?? '', style: const TextStyle(fontSize: 14, color: AppColors.ink)),
                ],
              ),
              _Row(
                icon: Icons.swap_vert,
                children: [Text(keepAll(tideLine(here.tide)), style: const TextStyle(fontSize: 14, color: AppColors.ink))],
              ),
              const SizedBox(height: 4),
              Text(keepAll(SeaText.levelTip[here.waveLevel] ?? ''), style: const TextStyle(fontSize: 14, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(keepAll(SeaText.source(updatedTime(s.updated), s.source)), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              LinkText(label: SeaText.tideLink, url: s.tideUrl),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.children});
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: children)),
        ],
      ),
    );
  }
}
