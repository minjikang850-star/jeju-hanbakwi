import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/screens/place_detail_screen.dart';
import 'package:jeju_hanbakwi/widgets/coast_card.dart';
import 'package:jeju_hanbakwi/widgets/map_parts.dart';

import 'support.dart';

/// 사진 주소를 뺀 시험용 데이터. (위젯 테스트는 인터넷에 나가지 않으므로 대체 그림으로 그립니다)
List<CoastPlace> placesWithoutPhotos() => [
      for (final p in samplePlaces())
        CoastPlace(
          id: p.id,
          title: p.title,
          kind: p.kind,
          area: p.area,
          address: p.address,
          lat: p.lat,
          lng: p.lng,
          oneLiner: p.oneLiner,
          tags: p.tags,
        ),
    ];

Future<void> pumpApp(WidgetTester tester, FakeApi api, {Size size = const Size(420, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(BadangApp(api: api));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => mapTilesEnabled = false); // 지도 바탕 그림을 받으러 인터넷에 나가지 않게

  testWidgets('메인: 제목 · 일출일몰 · 종류별 섹션과 카드가 보인다', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    expect(find.text(CoastText.title), findsOneWidget);
    expect(find.text('07:24'), findsOneWidget);
    expect(find.text('17:25'), findsOneWidget);
    expect(find.text(CoastText.sections['해변']!), findsOneWidget);
    expect(find.byType(CoastCard), findsWidgets);
    expect(find.text(Brand.disclaimer), findsOneWidget);
  });

  testWidgets('메인: 서버가 꺼져 있으면 오류 안내와 "다시 시도" — 누르면 다시 불러온다', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos(), failPlaces: true, failSun: true);
    await pumpApp(tester, api);
    expect(find.text(CoastText.error), findsOneWidget);
    expect(find.text(PlaceText.sunError), findsOneWidget);
    expect(find.text('--:--'), findsNWidgets(2), reason: '시각을 지어내지 않음');

    api.failPlaces = false;
    await tester.ensureVisible(find.text('다시 시도'));
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsWidgets);
  });

  testWidgets('메인: 검색하면 맞는 곳만 남고, 없으면 "조건 풀기"', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    await tester.enterText(find.byType(TextField), '협재해수욕장');
    await tester.tap(find.text(CoastText.searchButton));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsOneWidget);
    expect(find.descendant(of: find.byType(CoastCard), matching: find.text('협재해수욕장')), findsOneWidget);

    // 검색하면 결과 쪽으로 내려가므로 검색칸을 다시 화면에 올린 뒤 누릅니다.
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '한라산 정상');
    await tester.tap(find.text(CoastText.searchButton));
    await tester.pumpAndSettle();
    expect(find.text(CoastText.empty), findsOneWidget);
    await tester.ensureVisible(find.text(CoastText.reset));
    await tester.tap(find.text(CoastText.reset));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsWidgets);
  });

  testWidgets('카드를 누르면 상세: 기본 정보 · 공식 안내 · 가까운 곳', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    await tester.enterText(find.byType(TextField), '성산일출봉');
    await tester.tap(find.text(CoastText.searchButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CoastCard).first);
    await tester.pumpAndSettle();

    expect(find.byType(PlaceDetailScreen), findsOneWidget);
    expect(find.text(PlaceText.basicHeading), findsOneWidget);
    expect(find.text(GuideText.cautions['보호구역']!), findsOneWidget);
    expect(find.text('일출 명소'), findsWidgets);
    await tester.scrollUntilVisible(find.text('성산항'), 200);
    expect(find.text('성산항'), findsOneWidget);
  });

  testWidgets('코스 탭: 기본 코스와 도로 기준 안내, 권역을 바꾸면 그 권역 코스', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(find.text(CourseText.menu));
    await tester.pumpAndSettle();

    expect(find.text(CourseText.title), findsOneWidget);
    await tester.scrollUntilVisible(find.text('동부 하루 코스'), 200);
    expect(find.text(CourseText.roadReady), findsOneWidget);

    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, '서부'), -200);
    await tester.tap(find.widgetWithText(ChoiceChip, '서부'));
    await tester.pumpAndSettle();
    expect(find.text('서부 하루 코스'), findsOneWidget);
    expect(api.routeCalls, hasLength(2));
  });

  testWidgets('넓은 화면(태블릿·웹)은 왼쪽 메뉴로 그린다', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), size: const Size(1280, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('바당 도우미 탭: 예시 질문을 누르면 답 · 코스 번호 카드, 카드를 누르면 상세', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(find.text(ChatText.menu));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.title), findsOneWidget);
    expect(find.text(ChatText.examples.last), findsOneWidget);

    await tester.tap(find.text(ChatText.examples.last));
    await tester.pumpAndSettle();
    expect(api.chatCalls.single.message, ChatText.examples.last);
    expect(find.text(ChatText.examples.last), findsOneWidget, reason: '내 말풍선 (예시 칩은 사라짐)');
    expect(find.text(ChatText.courseLabel), findsOneWidget);
    expect(find.text('협재해수욕장 → 한림항'), findsOneWidget);

    await tester.tap(find.text('한림항').last);
    await tester.pumpAndSettle();
    expect(find.text(PlaceText.basicHeading), findsOneWidget, reason: '상세 화면');
  });

  testWidgets('바당 도우미 탭: 서버가 못 답하면 오류 말풍선 + 다시 보내기, 입력칸으로 보내기', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos(), failChat: true);
    await pumpApp(tester, api);
    await tester.tap(find.text(ChatText.menu));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, ChatText.placeholder), '노을 보기 좋은 포구');
    await tester.pump(); // 글자가 들어간 뒤 한 번 그려야 보내기 버튼이 켜짐
    await tester.tap(find.byTooltip(ChatText.send));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.error), findsOneWidget);
    expect(find.text(ChatText.retry), findsOneWidget);

    api.failChat = false;
    await tester.tap(find.text(ChatText.retry));
    await tester.pumpAndSettle();
    expect(find.text(ChatText.error), findsNothing);
    expect(find.text(chatJson['reply'] as String), findsOneWidget);
  });
}
