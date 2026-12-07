import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../brand.dart';
import '../logic/course.dart';
import '../logic/map_category.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'map_parts.dart';

/// 나만의 바당길 지도 (웹의 MyCourseMap). 모든 장소를 종류별 색 점으로, 코스에 넣은 곳은 순서 번호 핀으로 그리고 선으로 잇습니다.
/// 점이나 핀을 누르면 [onTap] — 화면이 지도 아래에 "코스에 넣기/빼기" 카드를 보여 줍니다.
class MyCourseMap extends StatefulWidget {
  const MyCourseMap({
    super.key,
    required this.places,
    required this.stops,
    required this.roadPath,
    required this.active,
    required this.fitKey,
    required this.onTap,
    this.savedIds = const [],
  });

  final List<CoastPlace> places;
  final List<CourseStop> stops;
  final List<LatLng>? roadPath;
  final int? active; // 고른 장소 번호(id)
  final int fitKey; // 코스를 열 때마다 늘어남 → 그 코스에 맞춰 보여 줌
  final ValueChanged<int> onTap;
  final List<int> savedIds; // 찜한 곳(♥) — 아직 코스에 없으면 점 대신 하트로

  @override
  State<MyCourseMap> createState() => _MyCourseMapState();
}

class _MyCourseMapState extends State<MyCourseMap> {
  final _map = MapController();

  /// 처음에는 섬 전체(모든 장소). 고르는 중에는 맞추지 않습니다. (점을 누를 때마다 지도가 움직이면 고르기 어려워서)
  CameraFit _fitOf(List<CoastPlace> target) => CameraFit.coordinates(
        coordinates: [for (final p in target) LatLng(p.lat, p.lng)],
        padding: const EdgeInsets.all(30),
        maxZoom: 12,
      );

  @override
  void didUpdateWidget(MyCourseMap old) {
    super.didUpdateWidget(old);
    // 지도를 움직이는 일은 화면을 다 그린 뒤에 합니다. (그리는 도중에 바꾸면 오류가 납니다)
    if (old.fitKey != widget.fitKey && widget.stops.isNotEmpty) {
      final target = [for (final s in widget.stops) s.place];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.fitCamera(_fitOf(target));
      });
    } else if (old.active != widget.active && widget.active != null) {
      final target = widget.places.where((p) => p.id == widget.active).firstOrNull;
      if (target == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.move(LatLng(target.lat, target.lng), math.max(_map.camera.zoom, 11));
      });
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = {for (var i = 0; i < widget.stops.length; i++) widget.stops[i].place.id: i + 1};
    final saved = widget.savedIds.toSet();
    final line = widget.roadPath ?? [for (final s in widget.stops) LatLng(s.place.lat, s.place.lng)];
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: const LatLng(33.38, 126.55),
        initialZoom: 9.5,
        initialCameraFit: widget.places.isEmpty ? null : _fitOf(widget.places),
        interactionOptions: mapInteraction,
      ),
      children: [
        ...osmLayers(),
        if (widget.stops.length >= 2)
          PolylineLayer(
            polylines: [
              if (widget.roadPath != null)
                Polyline(points: line, color: AppColors.primary.withValues(alpha: 0.85), strokeWidth: 5)
              else
                Polyline(points: line, color: AppColors.primary, strokeWidth: 4, pattern: StrokePattern.dashed(segments: const [8, 8])),
            ],
          ),
        // 아직 고르지 않은 곳: 작은 점 (누르기 쉽게 둘레를 넉넉히)
        MarkerLayer(
          markers: [
            for (final p in widget.places)
              if (!order.containsKey(p.id) && !saved.contains(p.id))
                Marker(
                  point: LatLng(p.lat, p.lng),
                  width: 28,
                  height: 28,
                  child: GestureDetector(
                    onTap: () => widget.onTap(p.id),
                    child: Tooltip(message: p.title, child: Center(child: _Dot(color: AppColors.category[mapCategoryOf(kind: p.kind, tags: p.tags)]!, active: widget.active == p.id))),
                  ),
                ),
          ],
        ),
        // 찜한 곳(♥): 점보다 크고 위에
        MarkerLayer(
          markers: [
            for (final p in widget.places)
              if (!order.containsKey(p.id) && saved.contains(p.id))
                Marker(
                  point: LatLng(p.lat, p.lng),
                  width: 38,
                  height: 38,
                  child: GestureDetector(
                    onTap: () => widget.onTap(p.id),
                    child: Tooltip(message: '♥ ${p.title}', child: Center(child: _Heart(active: widget.active == p.id))),
                  ),
                ),
          ],
        ),
        // 코스에 넣은 곳: 순서 번호 핀 (점보다 위에)
        MarkerLayer(
          markers: [
            for (final s in widget.stops)
              Marker(
                point: LatLng(s.place.lat, s.place.lng),
                width: 34,
                height: 34,
                child: GestureDetector(
                  onTap: () => widget.onTap(s.place.id),
                  child: Tooltip(
                    message: '${order[s.place.id]}. ${s.place.title}',
                    child: Center(
                      child: NumberPin(
                        label: '${order[s.place.id]}',
                        meal: s.place.kind == '맛집',
                        active: widget.active == s.place.id,
                        size: widget.active == s.place.id ? 34 : 30,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        osmAttribution,
      ],
    );
  }
}

/// 아직 고르지 않은 장소의 점. 색은 장소 종류, 흰 테두리. 누른 점은 크게 하고 진한 테두리를 둘러 어디를 골랐는지 보이게.
class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.active});
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final size = active ? 22.0 : 16.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: active ? AppColors.ink : Colors.white, width: active ? 3 : 2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 4, offset: const Offset(0, 1))],
      ),
    );
  }
}

/// 찜한 곳의 하트. 동그라미 없이 하트 모양만, 진한 빨강으로. 흰 하트를 뒤에 조금 크게 깔아 테두리처럼 보이게 합니다.
class _Heart extends StatelessWidget {
  const _Heart({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final size = active ? 32.0 : 26.0;
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.favorite, size: size + 4, color: Colors.white, shadows: const [Shadow(color: Color(0x73000000), blurRadius: 3, offset: Offset(0, 1))]),
        Icon(Icons.favorite, size: size, color: AppColors.heart),
      ],
    );
  }
}

/// 지도 아래 점 색 설명 (웹의 MapLegend)
class MapLegend extends StatelessWidget {
  const MapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: AppColors.muted);
    return Semantics(
      label: MyCourseText.legendLabel,
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final c in mapCategories)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.category[c.key], shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text(c.label, style: style),
              ],
            ),
          const Text('♥ ${SavedText.heading}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.heart)),
        ],
      ),
    );
  }
}
