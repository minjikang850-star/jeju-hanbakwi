import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../logic/place.dart';
import '../models/coast_place.dart';
import 'map_parts.dart';

/// 장소 상세의 지도. 이 장소는 큰 ★ 핀, 가까운 곳은 작은 번호 핀(아래 "가까운 곳" 목록 번호와 같음). (웹의 PlaceMap)
class PlaceMap extends StatelessWidget {
  const PlaceMap({super.key, required this.place, required this.nearby});
  final CoastPlace place;
  final List<Nearby> nearby;

  @override
  Widget build(BuildContext context) {
    final here = LatLng(place.lat, place.lng);
    final points = [here, for (final n in nearby) LatLng(n.place.lat, n.place.lng)];
    return FlutterMap(
      // 다른 장소로 넘어가면 지도를 새로 만들어 범위를 다시 잡습니다.
      key: ValueKey(place.id),
      options: MapOptions(
        initialCenter: here,
        initialZoom: 12,
        // 이 장소와 가까운 곳이 모두 보이도록 범위를 맞춥니다.
        initialCameraFit: CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.all(36), maxZoom: 13),
        interactionOptions: mapInteraction,
        minZoom: mapMinZoom,
        maxZoom: mapMaxZoom,
        cameraConstraint: jejuCameraConstraint,
      ),
      children: [
        ...osmLayers(),
        MarkerLayer(
          markers: [
            for (var i = 0; i < nearby.length; i++)
              Marker(
                point: points[i + 1],
                width: 24,
                height: 24,
                child: Tooltip(message: nearby[i].place.title, child: NumberPin(label: '${i + 1}', size: 24)),
              ),
            Marker(
              point: here,
              width: 34,
              height: 34,
              child: Tooltip(message: place.title, child: const NumberPin(label: '★', meal: true, size: 34)),
            ),
          ],
        ),
        const MapZoomButtons(),
        osmAttribution,
      ],
    );
  }
}
