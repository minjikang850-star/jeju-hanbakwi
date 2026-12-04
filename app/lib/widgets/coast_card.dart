import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/coast_filter.dart';
import '../logic/place.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'coast_photo.dart';
import 'place_guide_notes.dart';
import 'sun_icons.dart';

/// 해안 카드. 위에 사진, 아래에 "종류 · 권역" 작은 줄 → 이름 → 해시태그 → 한 줄 소개 → 공식 안내 → 주소.
/// 카드를 누르면 [onTap] (상세 화면 열기). 웹의 components/CoastCard.tsx 와 같은 순서입니다.
class CoastCard extends StatelessWidget {
  const CoastCard({super.key, required this.place, required this.onTap, this.wide = false});
  final CoastPlace place;
  final VoidCallback onTap;

  /// true 면 사진을 16:9 로 (포구·맛집 목록), false 면 4:3 (가로로 넘기는 줄)
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: wide ? 16 / 9 : 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoastPhoto(place: place),
                  // 메인 섹션과 같은 이름(물놀이 · 배 타기 …)이라 어느 줄의 카드인지 바로 보입니다.
                  Positioned(left: 10, top: 10, child: KindBadge(kind: sectionOf(kind: place.kind, tags: place.tags))),
                  // 일출·일몰 명소 표시 (해시태그 #일출 · #노을)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [for (final s in sunSpots(place)) SunBadge(spot: s)],
                    ),
                  ),
                  Positioned(right: 6, bottom: 6, left: 40, child: Align(alignment: Alignment.centerRight, child: PhotoCredit(place: place))),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${sectionOf(kind: place.kind, tags: place.tags)} · ${place.area}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Text(
                    place.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  TagWrap(tags: place.tags),
                  const SizedBox(height: 6),
                  Text(
                    place.oneLiner,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 8),
                  PlaceGuideNotes(place: place),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 13, color: AppColors.muted),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          place.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                      ),
                    ],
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

/// 사진 위 왼쪽 위의 종류 표시 (deep ocean 바탕)
class KindBadge extends StatelessWidget {
  const KindBadge({super.key, required this.kind});
  final String kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
      child: Text(kind, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

/// "일출 명소" · "일몰 명소" 흰 표시
class SunBadge extends StatelessWidget {
  const SunBadge({super.key, required this.spot});
  final String spot; // 일출 · 일몰

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(sunIcon(spot), size: 13, color: AppColors.secondary),
          const SizedBox(width: 3),
          Text(
            PlaceText.sunHeading[spot] ?? spot,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

/// #해시태그 작은 칩 줄
class TagWrap extends StatelessWidget {
  const TagWrap({super.key, required this.tags});
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final t in tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.sand,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('#$t', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
      ],
    );
  }
}
