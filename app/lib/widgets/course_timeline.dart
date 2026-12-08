import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/course.dart';
import '../theme.dart';
import 'external_link.dart';
import 'place_guide_notes.dart';
import 'travel_mode_picker.dart';
import '../logic/keep_all.dart';

/// 코스를 시간 순서대로 세로 줄에 늘어놓습니다. 번호는 지도 핀 번호와 같습니다. (웹의 CourseTimeline)
/// 카드를 누르면 장소 정보로, 왼쪽 번호를 누르면 지도가 그 장소로 옮겨 갑니다.
/// 장소 사이에는 "① → ② 차로 약 N분 · 거리 · 떠나는 시각 → 닿는 시각" 과 길찾기 링크를 둡니다.
class CourseTimeline extends StatelessWidget {
  const CourseTimeline({
    super.key,
    required this.stops,
    required this.legs,
    required this.road,
    this.mode = 'car',
    required this.active,
    required this.onSelect,
    required this.onOpen,
  });

  final List<CourseStop> stops;
  final List<CourseLeg> legs;
  final bool road; // true 면 실제 도로 거리, false 면 직선 어림
  final String mode; // 이동수단 (구간 글과 아이콘)
  final int? active;
  final ValueChanged<int> onSelect; // 번호: 지도에서 보기
  final ValueChanged<int> onOpen; // 카드: 장소 정보 열기

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < stops.length; i++)
          _StopRow(
            no: i + 1,
            stop: stops[i],
            leg: i < legs.length ? legs[i] : null, // i 번째 장소에서 떠나는 구간 (마지막 장소는 없음)
            road: road,
            mode: mode,
            selected: active == i,
            onSelect: () => onSelect(i),
            onOpen: () => onOpen(i),
          ),
      ],
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.no,
    required this.stop,
    required this.leg,
    required this.road,
    required this.mode,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
  });

  final int no;
  final CourseStop stop;
  final CourseLeg? leg;
  final bool road;
  final String mode;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    // 구경은 deep ocean(primary), 식사는 jeju stone(secondary) 으로 구분합니다. (지도 핀 색과 같음)
    final color = stop.isMeal ? AppColors.secondary : AppColors.primary;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 왼쪽: 시각 · 번호 · 이어지는 세로줄
          SizedBox(
            width: 56,
            child: Column(
              children: [
                Text(stop.time, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                // 번호: 누르면 지도가 이 장소로 옮겨 갑니다. (카드는 장소 정보로 가서 지도 고르기를 여기로 옮김)
                Tooltip(
                  message: CourseText.showOnMap(no, stop.place.title),
                  child: InkResponse(
                    onTap: onSelect,
                    radius: 20,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: selected ? AppColors.ink : color,
                      child: Text('$no', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                ),
                if (leg != null) const Expanded(child: VerticalDivider(width: 1, thickness: 1, color: AppColors.line)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 카드 전체를 누르면 장소 정보로 갑니다. (뒤로 가면 같은 코스 그대로)
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      side: BorderSide(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1),
                    ),
                    child: InkWell(
                      onTap: onOpen,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.pill)),
                                  child: Text(
                                    stop.label,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${stop.minutes}분 머무르기', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(keepAll(stop.place.title), style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(keepAll(stop.place.oneLiner), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.place_outlined, size: 13, color: AppColors.muted),
                                const SizedBox(width: 2),
                                Expanded(
                                  child: Text(keepAll(stop.place.address), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Row(
                              children: [
                                Text(CourseText.placeInfo, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
                                Icon(Icons.chevron_right, size: 15, color: AppColors.secondary),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  PlaceGuideNotes(place: stop.place),
                  if (leg != null) _LegRow(leg: leg!, road: road, mode: mode),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegRow extends StatelessWidget {
  const _LegRow({required this.leg, required this.road, required this.mode});
  final CourseLeg leg;
  final bool road;
  final String mode;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(modeIcon(mode), size: 15),
              const SizedBox(width: 4),
              Text(
                keepAll('${leg.fromNo} → ${leg.toNo} · ${TravelText.move[mode]} 약 ${leg.minutes}분'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Text(road ? '도로 ${formatKm(leg.km)}km' : '직선 ${formatKm(leg.km)}km (어림)', style: small),
          Text('${leg.depart} 출발 → ${leg.arrive} 도착', style: small),
          LinkText(label: '길찾기', url: kakaoRouteUrl(leg.from, leg.to)),
        ],
      ),
    );
  }
}
