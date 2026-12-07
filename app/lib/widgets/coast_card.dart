import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/coast_filter.dart';
import '../logic/place.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'coast_photo.dart';
import 'place_guide_notes.dart';
import 'sun_icons.dart';
import '../logic/keep_all.dart';

/// 해안 카드. 위에 사진, 아래에 "종류 · 권역" 작은 줄 → 이름 → 해시태그 → 한 줄 소개 → 공식 안내 → 주소.
/// 카드를 누르면 [onTap] (상세 화면 열기). 웹의 components/CoastCard.tsx 와 같은 순서입니다.
/// 카드끼리 크기가 같아 보이도록 이름 1줄 · 해시태그 1줄 · 소개 2줄 자리를 늘 같은 높이로 둡니다.
class CoastCard extends StatelessWidget {
  const CoastCard({super.key, required this.place, required this.onTap, this.wide = false, this.fill = false});
  final CoastPlace place;
  final VoidCallback onTap;

  /// true 면 사진을 16:9 로 (포구·맛집 목록), false 면 4:3 (가로로 넘기는 줄)
  final bool wide;

  /// true 면 받은 높이를 꽉 채우고 주소를 맨 아래에 붙입니다. (한 줄의 카드를 같은 높이로 늘릴 때 — 높이가 정해진 곳에서만)
  final bool fill;

  // fill 이면 글 칸이 사진 아래 남은 높이를 모두 차지해야 그 안의 Spacer 가 주소를 맨 아래로 밀 수 있습니다.
  Widget _grow(Widget body) => fill ? Expanded(child: body) : body;

  static const _oneLinerStyle = TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted);

  @override
  Widget build(BuildContext context) {
    // 소개가 1줄이어도 2줄 자리를 비워 두어, 아래 공식 안내 · 주소가 카드마다 같은 높이에서 시작합니다.
    final oneLinerHeight = MediaQuery.textScalerOf(context).scale(_oneLinerStyle.fontSize!) * _oneLinerStyle.height! * 2;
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
                  Positioned(left: 10, top: 10, child: KindBadge(kind: badgeOf(kind: place.kind, tags: place.tags))),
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
            _grow(Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Text('${badgeOf(kind: place.kind, tags: place.tags)} · ${place.area}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 4),
                  Text(
                    place.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  TagWrap(tags: place.tags, oneLine: true),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: oneLinerHeight,
                    child: Text(keepAll(place.oneLiner), maxLines: 2, overflow: TextOverflow.ellipsis, style: _oneLinerStyle),
                  ),
                  const SizedBox(height: 8),
                  PlaceGuideNotes(place: place),
                  if (fill) const Spacer(),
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
            )),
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
  const TagWrap({super.key, required this.tags, this.oneLine = false});
  final List<String> tags;

  /// true 면 한 줄에 들어가는 만큼만 보여 줍니다 (카드). 모든 태그는 상세 화면에서 봅니다.
  final bool oneLine;

  static const _style = TextStyle(fontSize: 12, height: 1.3, color: AppColors.muted);

  @override
  Widget build(BuildContext context) {
    final wrap = Wrap(
      spacing: 6,
      runSpacing: 4,
      clipBehavior: oneLine ? Clip.hardEdge : Clip.none,
      children: [
        for (final t in tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.sand,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('#$t', style: _style),
          ),
      ],
    );
    if (!oneLine) return wrap;
    // 칩 한 개 높이 = 글 한 줄 + 위아래 여백 4 + 테두리 2. 둘째 줄부터는 잘라 냅니다.
    final chipHeight = MediaQuery.textScalerOf(context).scale(_style.fontSize!) * _style.height! + 6;
    return SizedBox(height: chipHeight, child: wrap);
  }
}
