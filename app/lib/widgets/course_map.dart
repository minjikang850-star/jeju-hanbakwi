import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../logic/course.dart';
import '../theme.dart';
import 'map_parts.dart';

/// 코스 지도. 번호 핀(일정 번호와 같음) → 차례대로 잇는 선 → 선 가운데에 "약 N분". (웹의 CourseMap)
/// 도로 정보가 있으면 실제 도로를 따라 실선, 없으면 순서만 보여 주는 점선을 그립니다.
class CourseMap extends StatefulWidget {
  const CourseMap({
    super.key,
    required this.stops,
    required this.legs,
    required this.roadPath,
    required this.active,
    required this.onSelect,
  });

  final List<CourseStop> stops;
  final List<CourseLeg> legs;
  final List<LatLng>? roadPath;
  final int? active; // 고른 장소의 순서(0부터)
  final ValueChanged<int> onSelect;

  @override
  State<CourseMap> createState() => _CourseMapState();
}

class _CourseMapState extends State<CourseMap> {
  final _map = MapController();

  List<LatLng> get _points => [for (final s in widget.stops) LatLng(s.place.lat, s.place.lng)];

  String _keyOf(List<CourseStop> stops) => stops.map((s) => s.place.id).join(',');

  CameraFit get _fit => CameraFit.coordinates(coordinates: _points, padding: const EdgeInsets.all(40), maxZoom: 13);

  @override
  void didUpdateWidget(CourseMap old) {
    super.didUpdateWidget(old);
    // 지도를 움직이는 일은 화면을 다 그린 뒤에 합니다. (그리는 도중에 바꾸면 오류가 납니다)
    if (_keyOf(old.stops) != _keyOf(widget.stops) && widget.stops.isNotEmpty) {
      // 코스가 바뀌면 모든 장소가 보이도록 범위를 맞춥니다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.fitCamera(_fit);
      });
    } else if (old.active != widget.active && widget.active != null) {
      // 일정에서 장소를 고르면 지도를 그곳으로 옮깁니다.
      final target = widget.stops[widget.active!].place;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.move(LatLng(target.lat, target.lng), math.max(_map.camera.zoom, 12));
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
    final points = _points;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: const LatLng(33.38, 126.55), // 제주도 한가운데쯤
        initialZoom: 10,
        initialCameraFit: points.isEmpty ? null : _fit,
        interactionOptions: mapInteraction,
        minZoom: mapMinZoom,
        maxZoom: mapMaxZoom,
        cameraConstraint: jejuCameraConstraint,
      ),
      children: [
        ...osmLayers(),
        PolylineLayer(
          polylines: [
            if (widget.roadPath != null)
              Polyline(points: widget.roadPath!, color: AppColors.primary.withValues(alpha: 0.85), strokeWidth: 5)
            else
              Polyline(
                points: points,
                color: AppColors.primary,
                strokeWidth: 4,
                pattern: StrokePattern.dashed(segments: const [8, 8]),
              ),
          ],
        ),
        _LegLabels(legs: widget.legs),
        MarkerLayer(
          markers: [
            for (var i = 0; i < widget.stops.length; i++)
              Marker(
                point: points[i],
                width: widget.active == i ? 38 : 30,
                height: widget.active == i ? 38 : 30,
                child: GestureDetector(
                  onTap: () => widget.onSelect(i),
                  child: Tooltip(
                    message: '${i + 1}. ${widget.stops[i].place.title}',
                    child: NumberPin(
                      label: '${i + 1}',
                      meal: widget.stops[i].isMeal,
                      active: widget.active == i,
                      size: widget.active == i ? 38 : 30,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const MapZoomButtons(),
        osmAttribution,
      ],
    );
  }
}

/// 두 핀이 화면에서 이만큼(px) 떨어져 있어야 구간 시간 글자를 붙입니다. 가까우면 글자가 핀을 가려서 뺍니다.
/// (확대하면 멀어지므로 다시 보입니다. 시간은 아래 일정에도 늘 적혀 있습니다)
const _labelMinPx = 90.0;

class _LegLabels extends StatelessWidget {
  const _LegLabels({required this.legs});
  final List<CourseLeg> legs;

  @override
  Widget build(BuildContext context) {
    // MapCamera.of 는 지도를 움직이거나 확대할 때마다 이 위젯을 다시 그리게 합니다.
    final camera = MapCamera.of(context);
    final markers = <Marker>[];
    for (final leg in legs) {
      final a = LatLng(leg.from.lat, leg.from.lng);
      final b = LatLng(leg.to.lat, leg.to.lng);
      final px = (camera.latLngToScreenOffset(a) - camera.latLngToScreenOffset(b)).distance;
      if (px < _labelMinPx) continue;
      markers.add(Marker(
        point: LatLng((a.latitude + b.latitude) / 2, (a.longitude + b.longitude) / 2),
        width: 72,
        height: 24,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text('약 ${leg.minutes}분', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ),
      ));
    }
    return MarkerLayer(markers: markers);
  }
}
