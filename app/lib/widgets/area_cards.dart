import 'package:flutter/material.dart';

import '../models/coast_place.dart';
import '../theme.dart';
import 'coast_photo.dart';

/// "권역별로 둘러보기" — 권역마다 대표 사진 카드. 누르면 그 권역만 거르고, 다시 누르면 풉니다. (웹의 AreaCards)
class AreaCards extends StatelessWidget {
  const AreaCards({super.key, required this.covers, required this.counts, required this.selected, required this.onToggle});
  final Map<String, CoastPlace?> covers;
  final Map<String, int> counts;
  final String? selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final area in coastAreas)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _AreaCard(
                area: area,
                cover: covers[area],
                count: counts[area] ?? 0,
                active: selected == area,
                onTap: () => onToggle(area),
              ),
            ),
        ],
      ),
    );
  }
}

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.area, required this.cover, required this.count, required this.active, required this.onTap});
  final String area;
  final CoastPlace? cover;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cover = this.cover;
    return Semantics(
      button: true,
      selected: active,
      label: '$area $count곳',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 160,
          height: 120,
          // 고른 권역은 굵은 테두리로 표시합니다.
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: active ? AppColors.primary : Colors.transparent, width: 4),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card - 4),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [AppColors.primary, AppColors.ink]),
                  ),
                ),
                if (cover != null) CoastPhoto(place: cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [AppColors.ink.withValues(alpha: 0.8), Colors.transparent],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(area, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                      Text('$count곳', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
