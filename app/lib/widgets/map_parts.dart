import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../brand.dart';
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
          // 확대·축소할 때 새 타일이 서서히 나타나는(fadeIn) 동안 지도가 비어 보여서, 받는 즉시 보이게 합니다.
          tileDisplay: const TileDisplay.instantaneous(),
          // 화면 밖 타일을 미리 받지 않습니다. (휴대폰에서 확대할 때 받을 타일이 몰려 늦게 뜨는 것을 줄임)
          panBuffer: 0,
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

/// 지도 확대 범위. 너무 멀리 빼면 섬이 점이 되고, 19 넘게 당기면 OSM 타일이 없어 흐려집니다.
const mapMinZoom = 8.0;
const mapMaxZoom = 18.0;

/// 제주 둘레 밖으로는 끌고 나가지 못하게 합니다. (빠르게 밀다 바다 한가운데서 지도를 잃지 않게)
final jejuCameraConstraint = CameraConstraint.containCenter(
  bounds: LatLngBounds(const LatLng(32.9, 125.9), const LatLng(33.9, 127.2)),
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

/// 지도 왼쪽 위 확대(+) · 축소(−) 버튼 (웹 지도 Leaflet 의 +/− 와 같은 자리).
/// 두 손가락으로 벌리기 어려운 곳(에뮬레이터, 앱 웹 빌드, 한 손으로 쓸 때)에서도 확대 · 축소할 수 있게 합니다.
/// FlutterMap 의 children 안에 두어야 MapController · MapCamera 를 찾습니다.
class MapZoomButtons extends StatelessWidget {
  const MapZoomButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MapController.of(context);
    final camera = MapCamera.of(context);
    void zoomBy(double step) => controller.move(camera.center, (camera.zoom + step).clamp(mapMinZoom, mapMaxZoom));
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Material(
          color: Colors.white,
          elevation: 2,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ZoomButton(icon: Icons.add, label: MapText.zoomIn, onTap: () => zoomBy(1)),
              const SizedBox(width: 36, child: Divider(height: 1, color: AppColors.line)),
              _ZoomButton(icon: Icons.remove, label: MapText.zoomOut, onTap: () => zoomBy(-1)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 20, color: AppColors.ink)),
        ),
      );
}
