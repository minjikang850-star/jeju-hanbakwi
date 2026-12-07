import 'package:flutter/material.dart';

import '../brand.dart';
import '../models/coast_place.dart';
import '../models/today_pick.dart';
import '../theme.dart';
import '../widgets/coast_card.dart';
import '../widgets/state_views.dart';
import '../widgets/today_card.dart';
import 'place_detail_screen.dart';

/// 오늘의 바당 추천 — 메인의 사진 카드를 누르면 오는 화면. 지금 상황 · 추천 이유와 장소 카드를 모두 보여 줍니다. (웹의 /today)
/// 메인이 이미 받아 온 추천을 그대로 넘겨받아, 서버를 다시 부르지 않습니다.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.pick, required this.all});
  final TodayPick pick;
  final List<CoastPlace> all; // 장소 상세에서 "가까운 곳"을 찾는 데 씀

  static Future<void> open(BuildContext context, {required TodayPick pick, required List<CoastPlace> all}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TodayScreen(pick: pick, all: all)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(TodayText.eyebrow)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: CenteredBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(pick.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: TodaySituation(pick: pick, onTint: true),
              ),
              const SizedBox(height: 16),
              if (pick.places.isEmpty)
                const EmptyView(message: TodayText.empty)
              else
                // 넓은 화면은 여러 줄, 휴대폰은 한 줄에 하나
                LayoutBuilder(
                  builder: (context, box) {
                    const gap = 16.0;
                    final columns = box.maxWidth >= 900 ? 3 : (box.maxWidth >= 560 ? 2 : 1);
                    final width = (box.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final p in pick.places)
                          SizedBox(
                            width: width,
                            child: CoastCard(place: p, wide: true, onTap: () => PlaceDetailScreen.open(context, place: p, all: all)),
                          ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 12),
              Text('${TodayText.sourcePrefix} ${pick.sources.join(' · ')}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
