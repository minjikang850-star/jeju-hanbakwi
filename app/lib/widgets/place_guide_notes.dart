import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/official.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'external_link.dart';
import '../logic/keep_all.dart';

/// 장소 카드·코스 일정 아래에 붙는 "공식 안내 링크" 와 "보기만 해 주세요" 주의.
/// 무엇을 붙일지는 logic/official.dart 의 guideFor 가 정합니다. 붙일 것이 없으면 아무것도 그리지 않습니다.
class PlaceGuideNotes extends StatelessWidget {
  const PlaceGuideNotes({super.key, required this.place});
  final CoastPlace place;

  @override
  Widget build(BuildContext context) {
    final guide = guideFor(title: place.title, tags: place.tags, kind: place.kind);
    if (guide == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in guide.cautions)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.jejustone.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.visibility_outlined, size: 14, color: AppColors.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    keepAll(GuideText.cautions[c] ?? c),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary),
                  ),
                ),
              ],
            ),
          ),
        if (guide.needs.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.sand,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 14, color: AppColors.secondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: keepAll(GuideText.needsPrefix), style: const TextStyle(fontWeight: FontWeight.w700)),
                          TextSpan(text: keepAll(' ${guide.needs.join(' · ')}')),
                        ]),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: Wrap(
                    spacing: 12,
                    children: [for (final link in guide.links) LinkText(label: link.label, url: link.url)],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
