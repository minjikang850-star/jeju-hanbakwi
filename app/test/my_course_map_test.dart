import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/widgets/map_parts.dart' show MapZoomButtons, mapTilesEnabled;
import 'package:jeju_hanbakwi/widgets/my_course_map.dart';

void main() {
  setUpAll(() => mapTilesEnabled = false); // 지도 바탕 그림을 받으러 인터넷에 나가지 않게

  // 점은 위젯이 아니라 한 번에 그리므로(CircleLayer), 지도를 누른 곳에서 가까운 점을 찾아 고르는지 확인합니다.
  testWidgets('나만의 바당길 지도: 점 가까이를 누르면 그 장소, 먼 곳을 누르면 아무것도 안 고름', (tester) async {
    const beach = CoastPlace(id: 7, title: '서쪽 해변', kind: '해변', area: '서부', lat: 33.30, lng: 126.20, tags: ['물가 체험']);
    final tapped = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: MyCourseMap(places: const [beach], stops: const [], roadPath: null, active: null, fitKey: 0, onTap: tapped.add),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // 장소가 하나면 지도가 그 점을 가운데에 둡니다.
    final center = tester.getCenter(find.byType(MyCourseMap));
    await tester.tapAt(center + const Offset(10, -8)); // 점에서 손가락 반지름(22) 안
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, [7]);

    await tester.tapAt(center + const Offset(80, 60)); // 점과 멀리
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, [7], reason: '먼 곳을 누르면 고르지 않음');
  });

  testWidgets('지도 확대 · 축소 버튼: + 를 누르면 확대가 1 커지고 − 를 누르면 돌아옴', (tester) async {
    const beach = CoastPlace(id: 7, title: '서쪽 해변', kind: '해변', area: '서부', lat: 33.30, lng: 126.20, tags: ['물가 체험']);
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: MyCourseMap(places: const [beach], stops: const [], roadPath: null, active: null, fitKey: 0, onTap: (_) {}),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    double zoom() => MapCamera.of(tester.element(find.byType(MapZoomButtons))).zoom;
    final before = zoom();
    await tester.tap(find.bySemanticsLabel(MapText.zoomIn));
    await tester.pumpAndSettle();
    expect(zoom(), closeTo(before + 1, 0.001));
    await tester.tap(find.bySemanticsLabel(MapText.zoomOut));
    await tester.pumpAndSettle();
    expect(zoom(), closeTo(before, 0.001));
  });
}
