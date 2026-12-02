import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../theme.dart';

/// 지도 바탕 그림(타일)을 받을지. 위젯 테스트에서는 인터넷에 나가지 않도록 false 로 바꿉니다.
bool mapTilesEnabled = true;

/// OpenStreetMap 바탕 지도와 출처 표시 (키 필요 없음). 코스 지도·장소 지도가 함께 씁니다.
List<Widget> osmLayers() => [
      if (mapTilesEnabled)
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          // OSM 타일 서버는 앱을 알아볼 수 있는 이름을 요구합니다.
          userAgentPackageName: 'com.goldmagnet.jejuhanbakwi',
        ),
    ];

/// 지도 출처 표시 (OpenStreetMap 이용 조건). 다른 레이어보다 위, 오른쪽 아래에 작게 둡니다.
/// flutter_map 의 기본 출처 줄은 좁은 지도에서 넘쳐서 글자 크기를 줄인 작은 상자로 그립니다.
const osmAttribution = Align(
  alignment: Alignment.bottomRight,
  child: ColoredBox(
    color: Color(0xCCFFFFFF), // 반투명 흰 바탕 (지도 위 글자가 읽히게)
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10, color: AppColors.ink)),
    ),
  ),
);

/// 회전은 막고 나머지(끌기·확대)는 허용합니다. 지도가 돌아가면 방향을 잃기 쉬워서입니다.
const mapInteraction = InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate);

/// 번호가 적힌 동그란 핀. 구경할 곳 = deep ocean, 식사 = jeju stone, 고른 곳 = ink 로 크게.
class NumberPin extends StatelessWidget {
  const NumberPin({super.key, required this.label, this.meal = false, this.active = false, this.size = 30});
  final String label;
  final bool meal;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.ink : (meal ? AppColors.secondary : AppColors.primary);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Text(
        label,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.42),
      ),
    );
  }
}
