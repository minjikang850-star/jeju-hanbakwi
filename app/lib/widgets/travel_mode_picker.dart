import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/course.dart';
import '../theme.dart';

/// 이동수단 아이콘 (구간 안내 · 합계 칸)
IconData modeIcon(String mode) => switch (mode) {
      'transit' => Icons.directions_bus_outlined,
      'walk' => Icons.directions_walk,
      _ => Icons.directions_car_outlined,
    };

/// 이동수단 고르기(자차 · 대중교통 · 도보). 추천코스와 나만의 바당길이 함께 씁니다. (웹의 TravelModePicker)
class TravelModePicker extends StatelessWidget {
  const TravelModePicker({super.key, required this.mode, required this.onChanged});
  final String mode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(TravelText.label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in travelModes)
              ChoiceChip(
                // 고른 칩은 바탕이 진해서 아이콘도 글자(theme 의 secondaryLabelStyle)처럼 흰색으로
                avatar: Icon(modeIcon(m), size: 16, color: mode == m ? Colors.white : AppColors.ink),
                showCheckmark: false,
                label: Text(TravelText.modes[m]!),
                selected: mode == m,
                onSelected: (_) => onChanged(m),
              ),
          ],
        ),
      ],
    );
  }
}
