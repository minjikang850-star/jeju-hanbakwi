import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/app.dart';
import 'package:jeju_hanbakwi/auth/ai_key_store.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/sea_state.dart';
import 'package:jeju_hanbakwi/screens/place_detail_screen.dart';
import 'package:jeju_hanbakwi/screens/today_screen.dart';
import 'package:jeju_hanbakwi/theme.dart';
import 'package:jeju_hanbakwi/logic/official.dart';
import 'package:jeju_hanbakwi/widgets/card_grid.dart';
import 'package:jeju_hanbakwi/widgets/coast_card.dart';
import 'package:jeju_hanbakwi/widgets/map_parts.dart';
import 'package:jeju_hanbakwi/widgets/sea_panels.dart';
import 'package:jeju_hanbakwi/widgets/today_card.dart';

import 'package:jeju_hanbakwi/models/chat.dart';

import 'support.dart';

/// 사진 주소를 뺀 시험용 데이터. (위젯 테스트는 인터넷에 나가지 않으므로 대체 그림으로 그립니다)
List<CoastPlace> placesWithoutPhotos() => [
  for (final p in samplePlaces())
    CoastPlace(id: p.id, title: p.title, kind: p.kind, area: p.area, address: p.address, lat: p.lat, lng: p.lng, oneLiner: p.oneLiner, tags: p.tags),
];

/// auth 를 주지 않으면 로그인한 가짜(FakeAuth). 키는 메모리에만.
Future<void> pumpApp(WidgetTester tester, FakeApi api, {Size size = const Size(420, 900), FakeAuth? auth, AiKeyStore? aiKey}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(BadangApp(api: api, auth: auth ?? FakeAuth(), aiKey: aiKey ?? AiKeyStore(MemoryKeyVault())));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => mapTilesEnabled = false); // 지도 바탕 그림을 받으러 인터넷에 나가지 않게

  testWidgets('메인: 제목 · 일출일몰 · 종류별 섹션과 카드가 보인다', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    expect(findText(CoastText.title), findsOneWidget);
    expect(findText('07:24'), findsOneWidget);
    expect(findText('17:25'), findsOneWidget);
    expect(findText(CoastText.sections['물놀이']!), findsOneWidget);
    expect(find.byType(CoastCard), findsWidgets);
    expect(findText(Brand.disclaimer), findsOneWidget);
  });

  testWidgets('메인: 오늘의 바당 추천은 카드 한 장 — 누르면 추천 장소 화면에 장소 카드', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    expect(findText('비·바람 피해 즐기는 바다'), findsOneWidget);
    expect(findText('이슬비 20℃'), findsOneWidget);
    expect(find.byType(TodayCard), findsOneWidget);

    await tester.tap(findText(TodayText.open(2)));
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(TodayScreen), matching: find.byType(CoastCard)), findsNWidgets(2));
    expect(api.todayCalls, 1, reason: '메인이 받은 추천을 넘겨받아 다시 부르지 않음');
  });

  testWidgets('메인: 추천을 못 받으면 그 칸만 안내와 다시 시도', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos())..failToday = true;
    await pumpApp(tester, api);
    expect(findText(TodayText.error), findsOneWidget);
    expect(findText(CoastText.title), findsOneWidget, reason: '메인의 나머지는 그대로');

    api.failToday = false;
    await tester.tap(findText(TodayText.retry));
    await tester.pumpAndSettle();
    expect(find.byType(TodayCard), findsOneWidget);
    expect(findText('비·바람 피해 즐기는 바다'), findsOneWidget);
  });

  testWidgets('메인: 서버가 꺼져 있으면 오류 안내와 "다시 시도" — 누르면 다시 불러온다', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos(), failPlaces: true, failSun: true);
    await pumpApp(tester, api);
    expect(findText(CoastText.error), findsOneWidget);
    expect(findText(PlaceText.sunError), findsOneWidget);
    expect(findText('--:--'), findsNWidgets(2), reason: '시각을 지어내지 않음');

    api.failPlaces = false;
    await tester.ensureVisible(findText('다시 시도'));
    await tester.tap(findText('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsWidgets);
  });

  testWidgets('메인 섹션: 같은 크기 카드가 가로 한 줄, 전체보기를 누르면 바둑판으로 모두 · 접기', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), size: const Size(1280, 900));
    expect(findText(CoastText.viewAll), findsNWidgets(CoastText.sections.length));
    Iterable<Offset> foodCards() =>
        tester.widgetList<CoastCard>(find.byType(CoastCard)).where((c) => c.place.kind == '맛집').map((c) => tester.getTopLeft(find.byWidget(c)));
    // 가로 줄: 맛집 카드가 모두 같은 높이에 있고 폭은 256
    expect(foodCards().map((o) => o.dy).toSet(), hasLength(1));
    expect(tester.getSize(find.byType(CoastCard).first).width, 256);

    final button = findText(CoastText.viewAll).last; // 맨 아래 섹션 = 바닷가 맛집과 카페
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(findText(CoastText.viewLess), findsOneWidget);
    expect(foodCards(), hasLength(76));
    expect(foodCards().map((o) => o.dy).toSet().length, greaterThan(1)); // 여러 줄로 펼침

    await tester.ensureVisible(findText(CoastText.viewLess));
    await tester.tap(findText(CoastText.viewLess));
    await tester.pumpAndSettle();
    expect(findText(CoastText.viewLess), findsNothing);
    expect(foodCards().map((o) => o.dy).toSet(), hasLength(1));
  });

  testWidgets('메인: 검색하면 맞는 곳만 남고, 없으면 "조건 풀기"', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    // (협재해수욕장은 "협재해수욕장 가까이에 있는 …" 맛집도 함께 나와서, 한 곳만 나오는 이름으로 봅니다)
    await tester.enterText(find.byType(TextField), '김녕해수욕장');
    await tester.tap(findText(CoastText.searchButton));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsOneWidget);
    expect(find.descendant(of: find.byType(CoastCard), matching: findText('김녕해수욕장')), findsOneWidget);

    // 검색하면 결과 쪽으로 내려가므로 검색칸을 다시 화면에 올린 뒤 누릅니다.
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '한라산 정상');
    await tester.tap(findText(CoastText.searchButton));
    await tester.pumpAndSettle();
    expect(findText(CoastText.empty), findsOneWidget);
    await tester.ensureVisible(findText(CoastText.reset));
    await tester.tap(findText(CoastText.reset));
    await tester.pumpAndSettle();
    expect(find.byType(CoastCard), findsWidgets);
  });

  testWidgets('카드를 누르면 상세: 기본 정보 · 공식 안내 · 가까운 곳', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    await tester.enterText(find.byType(TextField), '성산일출봉');
    await tester.tap(findText(CoastText.searchButton));
    await tester.pumpAndSettle();
    // 성산포 유람선(배 타기 섹션)도 소개에 성산일출봉이 있어 먼저 나오므로, 이름으로 고릅니다.
    final card = find.widgetWithText(CoastCard, '성산일출봉');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byType(PlaceDetailScreen), findsOneWidget);
    expect(findText(PlaceText.basicHeading), findsOneWidget);
    // 기본 정보: 위도·경도 줄은 없고, 서버가 준 운영시간·쉬는 날과 출처가 보인다
    expect(findText('위치'), findsNothing);
    expect(findText('07:00~19:00'), findsOneWidget);
    expect(findText('샤워실 · 탈의실 있음'), findsOneWidget, reason: '기본 정보에 샤워장');
    expect(findText('매월 첫째 주 월요일'), findsOneWidget);
    expect(findText('입장료'), findsNothing); // 없는 칸은 줄째 뺀다
    expect(findText('길·출입구'), findsNothing); // 서버가 줘도 기본 정보 표에는 넣지 않는 칸
    expect(findText('성산일출봉입구 정류장'), findsNothing);
    expect(findTextContaining('출처: 한국관광공사 관광정보(TourAPI)'), findsOneWidget);
    expect(findText(GuideText.cautions['보호구역']!), findsOneWidget);
    expect(findText('일출 명소'), findsWidgets);
    await tester.scrollUntilVisible(findText('우도 잠수함'), 200);
    expect(findText('우도 잠수함'), findsOneWidget);
  });

  testWidgets('메인: 지금 제주 바다 배너는 없고, 오늘의 추천 칩에 바람 옆 파도', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    expect(findText('지금 제주 바다'), findsNothing);
    expect(findText('파도 1.0~1.6m'), findsOneWidget);
  });

  testWidgets('상세: 바닷가는 그 권역 바다(파도 · 수온 · 물때), 맛집은 숨김', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.enterText(find.byType(TextField), '성산일출봉');
    await tester.tap(findText(CoastText.searchButton));
    await tester.pumpAndSettle();
    final card = find.widgetWithText(CoastCard, '성산일출봉');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    final area = placesWithoutPhotos().firstWhere((p) => p.title == '성산일출봉').area;
    expect(findText(SeaText.placeHeading(area)), findsOneWidget);
    expect(findText(SeaText.tideLink), findsWidgets);

    // 맛집이면 상자를 그리지 않음 (같은 바다 값을 줘도)
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PlaceSeaInfo(kind: '맛집', area: area, sea: SeaState.fromJson(seaJson)))));
    expect(findText(SeaText.placeHeading(area)), findsNothing);
  });

  testWidgets('상세: 여행 정보를 못 받아도 기본 정보는 보이고 안내 문구가 나온다', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos())..failInfo = true;
    await pumpApp(tester, api);
    await tester.enterText(find.byType(TextField), '성산일출봉');
    await tester.tap(findText(CoastText.searchButton));
    await tester.pumpAndSettle();
    final card = find.widgetWithText(CoastCard, '성산일출봉');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(findText('주소'), findsOneWidget);
    expect(findText(PlaceText.infoError), findsOneWidget);
    expect(api.infoCalls, isNotEmpty);
  });

  testWidgets('카드 크기: 메인 가로 줄의 장소 카드는 모두 같은 높이, 바둑판(CardGrid)도 한 줄은 같은 높이', (tester) async {
    final places = placesWithoutPhotos();
    await pumpApp(tester, FakeApi(places: places));
    // 가로로 넘기는 줄: 같은 줄(같은 y)의 카드는 공식 안내 · 태그 수와 상관없이 높이가 같다
    final byRow = <double, Set<double>>{};
    for (final e in find.byType(CoastCard).evaluate()) {
      final box = e.renderObject! as RenderBox;
      byRow.putIfAbsent(box.localToGlobal(Offset.zero).dy, () => {}).add(box.size.height);
    }
    expect(byRow, isNotEmpty);
    for (final heights in byRow.values) {
      expect(heights, hasLength(1));
    }

    // 바둑판: 공식 안내가 있는 곳과 없는 곳을 한 줄에 두어도 같은 높이, 같은 폭
    final guided = places.firstWhere((p) => guideFor(title: p.title, tags: p.tags, kind: p.kind) != null);
    final plain = places.firstWhere((p) => guideFor(title: p.title, tags: p.tags, kind: p.kind) == null);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CardGrid(
              columns: 2,
              gap: 16,
              children: [for (final p in [guided, plain, plain]) CoastCard(place: p, fill: true, onTap: () {})],
            ),
          ),
        ),
      ),
    );
    final sizes = [for (final e in find.byType(CoastCard).evaluate()) (e.renderObject! as RenderBox).size];
    expect(sizes[0], sizes[1]);
    expect(sizes[2].width, sizes[0].width, reason: '덜 찬 마지막 줄도 같은 폭');
  });

  testWidgets('코스 탭: 취향을 고르면 그 아래 해시태그가 나오고, 여러 개 골라 코스 제목 줄에 · 모두 풀기', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    await tester.tap(findText(CourseText.short));
    await tester.pumpAndSettle();
    final page = find.byType(Scrollable).first;
    // 취향을 먼저 고르면 그 아래 해시태그가 나오고, 여러 개 고를 수 있다
    expect(findText(CourseText.tasteHint), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '#카페'), findsNothing);
    await tester.ensureVisible(findText('맛집 · 카페'));
    await tester.tap(findText('맛집 · 카페'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '#카페'));
    await tester.tap(find.widgetWithText(ChoiceChip, '#카페'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '#회'));
    await tester.tap(find.widgetWithText(ChoiceChip, '#회'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '#카페')).selected, isTrue);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '#회')).selected, isTrue);
    await tester.scrollUntilVisible(findText('#카페 · #회'), 200, scrollable: page);
    // 공유 링크 복사: 고른 조건이 웹 주소에 담기고 안내가 뜬다
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.ensureVisible(findText(CourseText.share));
    await tester.tap(findText(CourseText.share));
    await tester.pump();
    expect(findText(CourseText.copied), findsOneWidget);
    expect(Uri.parse(copied!).queryParameters, containsPair('tag', '카페,회'));
    expect(Uri.parse(copied!).path, endsWith('/coast/course'));
    await tester.pumpAndSettle(const Duration(seconds: 5)); // 안내가 사라질 때까지
    // 다시 풀어 두고 나머지를 봅니다
    await tester.ensureVisible(findText(CourseText.clearTastes));
    await tester.tap(findText(CourseText.clearTastes));
    await tester.pumpAndSettle();
    expect(findText(CourseText.tasteHint), findsOneWidget);
  });

  testWidgets('코스 탭: 기본 코스와 도로 기준 안내, 권역을 바꾸면 그 권역 코스', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(findText(CourseText.short));
    await tester.pumpAndSettle();

    expect(findText(CourseText.title), findsOneWidget);
    // 지도 등 다른 Scrollable 이 있어서 화면 전체를 굴리는 것을 짚어 줍니다.
    final page = find.byType(Scrollable).first;
    expect(findText(CourseText.tasteHint), findsOneWidget, reason: '취향을 고르기 전에는 해시태그 대신 안내');
    await tester.scrollUntilVisible(findText('동부 하루 코스'), 200, scrollable: page);
    expect(findTextContaining(CourseText.roadReady), findsOneWidget);
    expect(findTextContaining(TravelText.note['car']!), findsOneWidget);

    // 이동수단: 도보를 고르면 그 시간으로 다시 묻고 구간 글이 "걸어서"
    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, TravelText.modes['walk']!), -200, scrollable: page);
    await tester.tap(find.widgetWithText(ChoiceChip, TravelText.modes['walk']!));
    await tester.pumpAndSettle();
    expect(api.routeModes.last, 'walk');
    await tester.scrollUntilVisible(findTextContaining('걸어서 약').first, 200, scrollable: page);
    expect(findTextContaining('걸어서 약 150분'), findsWidgets);
    expect(findTextContaining(TravelText.note['walk']!), findsOneWidget);

    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, '서부'), -200, scrollable: page);
    await tester.tap(find.widgetWithText(ChoiceChip, '서부'));
    await tester.pumpAndSettle();
    expect(findText('서부 하루 코스'), findsOneWidget);
    expect(api.routeCalls, hasLength(3));
  });

  testWidgets('코스 탭: 장소 카드를 누르면 장소 정보, 뒤로 오면 같은 코스 · 번호를 누르면 지도에서 고르기', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()));
    await tester.tap(findText(CourseText.short));
    await tester.pumpAndSettle();
    final page = find.byType(Scrollable).first;
    final info = find.text(CourseText.placeInfo).first;
    await tester.scrollUntilVisible(info, 200, scrollable: page);
    expect(find.byType(PlaceDetailScreen), findsNothing);
    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(find.byType(PlaceDetailScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(PlaceDetailScreen), findsNothing);
    expect(findText('동부 하루 코스'), findsOneWidget);
    // 번호(1)를 누르면 지도에서 그 장소를 고름 — 장소 정보로 가지 않음
    final no = find.byWidgetPredicate((w) => w is Tooltip && (w.message ?? '').startsWith('1번 ')).first;
    await tester.ensureVisible(no);
    await tester.tap(no);
    await tester.pumpAndSettle();
    expect(find.byType(PlaceDetailScreen), findsNothing);
    final avatar = tester.widget<CircleAvatar>(find.descendant(of: no, matching: find.byType(CircleAvatar)));
    expect(avatar.backgroundColor, AppColors.ink);
  });

  testWidgets('나만의 바당길 탭: 장소를 고르면 지도 아래에 정보 카드(소개 · 넣기 · 자세히 보기)', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(findText(MyCourseText.short));
    await tester.pumpAndSettle();
    expect(findText('해안 절경'), findsWidgets, reason: '지도 아래 점 색 설명');

    final page = find.byType(Scrollable).first;
    final search = find.widgetWithText(TextField, MyCourseText.searchPlaceholder);
    await tester.scrollUntilVisible(search, 200, scrollable: page);
    await tester.enterText(search, '성산일출봉');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '성산일출봉'));
    await tester.pumpAndSettle();

    final seongsan = placeByTitle(api.places, '성산일출봉');
    final detail = find.widgetWithText(TextButton, MyCourseText.detail);
    await tester.scrollUntilVisible(detail, -200, scrollable: page);
    expect(findText(seongsan.oneLiner), findsOneWidget, reason: '누른 곳의 한 줄 소개');
    // 정보 카드의 "코스에 넣기" (찾기 결과 줄의 버튼보다 위에 있는 첫 번째)
    await tester.tap(find.widgetWithText(FilledButton, MyCourseText.add).first);
    await tester.pumpAndSettle();
    expect(findText('1. 성산일출봉'), findsWidgets, reason: '넣으면 카드 이름 앞에 순서');
    expect(find.widgetWithText(OutlinedButton, MyCourseText.remove), findsOneWidget);

    await tester.tap(detail);
    await tester.pumpAndSettle();
    expect(findText(PlaceText.basicHeading), findsOneWidget, reason: '자세히 보기 → 장소 상세');
  });

  testWidgets('나만의 바당길 탭: 찾아서 넣고, 순서 바꾸고, 합계 · 저장 · 저장한 목록', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(findText(MyCourseText.short));
    await tester.pumpAndSettle();
    expect(findText(MyCourseText.title), findsOneWidget);
    // 찾기 칸(TextField) 안에도 Scrollable 이 있어서 화면 전체를 굴리는 것을 짚어 줍니다.
    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(findText(MyCourseText.emptyCourse), 200, scrollable: page);
    expect(findText(MyCourseText.savedEmpty), findsOneWidget, reason: '로그인한 가짜라 저장한 목록(빈) 이 보임');

    // 찾기 칸에서 두 곳 넣기
    final search = find.widgetWithText(TextField, MyCourseText.searchPlaceholder);
    await tester.scrollUntilVisible(search, -200, scrollable: page);
    for (final name in ['함덕해수욕장', '성산일출봉']) {
      await tester.enterText(search, name);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, MyCourseText.add).first);
      await tester.pumpAndSettle();
    }
    expect(find.widgetWithText(FilledButton, MyCourseText.added), findsOneWidget);

    await tester.scrollUntilVisible(findText(MyCourseText.total), 200, scrollable: page);
    expect(findText(MyCourseText.distance), findsOneWidget);
    expect(api.routeCalls.last, hasLength(2));

    // 두 번째를 앞으로
    await tester.tap(find.byTooltip('성산일출봉 ${MyCourseText.up}'));
    await tester.pumpAndSettle();
    final hamdeok = placeByTitle(api.places, '함덕해수욕장').id;
    final seongsan = placeByTitle(api.places, '성산일출봉').id;
    expect(api.routeCalls.last, [seongsan, hamdeok]);

    await tester.scrollUntilVisible(findText(MyCourseText.save), 200, scrollable: page);
    await tester.tap(findText(MyCourseText.save));
    await tester.pumpAndSettle();
    expect(api.myCourses.single.placeIds, [seongsan, hamdeok]);
    expect(api.myCourses.single.title, MyCourseText.defaultTitle);
    expect(findText(MyCourseText.saved), findsOneWidget);
  });

  testWidgets('나만의 바당길 탭: 출발 시각을 고르면 도착 시각이 바뀌고, 머무는 시간 고르기는 없음', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(findText(MyCourseText.short));
    await tester.pumpAndSettle();
    final page = find.byType(Scrollable).first;
    final search = find.widgetWithText(TextField, MyCourseText.searchPlaceholder);
    await tester.scrollUntilVisible(search, 200, scrollable: page);
    for (final name in ['함덕해수욕장', '성산일출봉']) {
      await tester.enterText(search, name);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, MyCourseText.add).first);
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(findText(MyCourseText.startLabel), 200, scrollable: page);
    expect(findTextContaining('09:00 도착'), findsOneWidget);

    // 출발 시각 10:30
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:30').last);
    await tester.pumpAndSettle();
    expect(findTextContaining('10:30 도착'), findsOneWidget);
    // 머무는 시간은 종류별 어림 글자로만 (고르기 없음)
    expect(findTextContaining('10:30 도착 · 해변 · 60분 머무르기'), findsOneWidget);
    expect(find.byType(PopupMenuButton<int>), findsNothing);
  });

  testWidgets('장소 상세: 하트로 찜 → 나만의 바당길에 추가하기 → 그 곳이 코스에, 찜한 곳 줄', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    final hamdeok = placeByTitle(api.places, '함덕해수욕장');
    await tester.scrollUntilVisible(findText('함덕해수욕장').first, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(findText('함덕해수욕장').first);
    await tester.pumpAndSettle();

    await tester.tap(findText(SavedText.save));
    await tester.pumpAndSettle();
    expect(api.savedPlaceIds, [hamdeok.id]);
    expect(findText(SavedText.saved), findsOneWidget);

    final course = findText(PlaceText.course);
    await tester.scrollUntilVisible(course, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(course);
    await tester.pumpAndSettle();
    expect(findText(MyCourseText.title), findsOneWidget);
    expect(findText('1 / 10곳'), findsOneWidget);
    expect(findText('♥ ${SavedText.heading}  1곳'), findsOneWidget);
    expect(find.byTooltip('함덕해수욕장 ${MyCourseText.added}'), findsOneWidget, reason: '찜한 곳 줄에서 코스에 있음으로 보임');

    // 메인으로 돌아가 다른 곳도 추가하면 앞서 넣은 곳 뒤에 더해진다
    await tester.tap(findText(CoastText.menu).last);
    await tester.pumpAndSettle();
    final other = api.places.firstWhere((p) => p.kind == '해변' && p.id != hamdeok.id);
    await tester.scrollUntilVisible(findText(other.title).first, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(findText(other.title).first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(findText(PlaceText.course), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(findText(PlaceText.course));
    await tester.pumpAndSettle();
    expect(findText('2 / 10곳'), findsOneWidget);
  });

  testWidgets('넓은 화면(태블릿·웹)은 왼쪽 메뉴로 그린다', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), size: const Size(1280, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('바당 도우미 탭: 예시 질문을 누르면 답 · 코스 번호 카드, 카드를 누르면 상세', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos());
    await pumpApp(tester, api);
    await tester.tap(findText(ChatText.menu));
    await tester.pumpAndSettle();
    expect(findText(ChatText.title), findsOneWidget);
    expect(findText(ChatText.examples.last), findsOneWidget);

    await tester.tap(findText(ChatText.examples.last));
    await tester.pumpAndSettle();
    expect(api.chatCalls.single.message, ChatText.examples.last);
    expect(findText(ChatText.examples.last), findsOneWidget, reason: '내 말풍선 (예시 칩은 사라짐)');
    expect(findText(ChatText.courseLabel), findsOneWidget);
    expect(findText('협재해수욕장 → 한림항'), findsOneWidget);

    await tester.tap(findText('한림항').last);
    await tester.pumpAndSettle();
    expect(findText(PlaceText.basicHeading), findsOneWidget, reason: '상세 화면');
  });

  testWidgets('바당 도우미 탭: 서버가 못 답하면 오류 말풍선 + 다시 보내기, 입력칸으로 보내기', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos(), failChat: true);
    await pumpApp(tester, api);
    await tester.tap(findText(ChatText.menu));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, ChatText.placeholder), '노을 보기 좋은 포구');
    await tester.pump(); // 글자가 들어간 뒤 한 번 그려야 보내기 버튼이 켜짐
    await tester.tap(find.byTooltip(ChatText.send));
    await tester.pumpAndSettle();
    expect(findText(ChatText.error), findsOneWidget);
    expect(findText(ChatText.retry), findsOneWidget);

    api.failChat = false;
    await tester.tap(findText(ChatText.retry));
    await tester.pumpAndSettle();
    expect(findText(ChatText.error), findsNothing);
    expect(findText(chatJson['reply'] as String), findsOneWidget);
  });

  testWidgets('바당 도우미 탭: 로그인 전에는 안내 카드와 구글로 로그인, 누르면 예시 질문과 입력칸', (tester) async {
    final auth = FakeAuth(loggedIn: false);
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), auth: auth);
    await tester.tap(findText(ChatText.menu));
    await tester.pumpAndSettle();
    expect(findText(ChatText.loginTitle), findsOneWidget);
    expect(find.widgetWithText(TextField, ChatText.placeholder), findsNothing, reason: '로그인 전엔 입력칸 없음');

    // 처음 로그인하면 개인정보 수집·이용 동의 창이 먼저 뜹니다. 필수 두 개를 체크해야 동의 버튼이 켜짐
    await tester.tap(findText(ChatText.loginButton));
    await tester.pumpAndSettle();
    expect(findText(PrivacyText.dialogTitle), findsOneWidget);
    expect(auth.signInCalls, 0, reason: '동의 전에는 로그인하지 않음');
    final agree = find.widgetWithText(FilledButton, PrivacyText.agreeLogin);
    expect(tester.widget<FilledButton>(agree).onPressed, isNull);
    await tester.tap(findText(PrivacyText.checkCollect));
    await tester.pump();
    expect(tester.widget<FilledButton>(agree).onPressed, isNull, reason: '하나만 체크하면 아직 꺼짐');
    await tester.tap(findText(PrivacyText.checkAge14));
    await tester.pump();
    await tester.tap(agree);
    await tester.pumpAndSettle();
    expect(auth.signInCalls, 1);
    expect(findText(ChatText.signedInAs('tester@example.com')), findsOneWidget);
    expect(findText(ChatText.examplesLabel), findsOneWidget);
    expect(findText('무료 3번 남았어요 (전체 3번) · 오늘 0/30번'), findsOneWidget);
  });

  testWidgets('동의 창에서 취소하면 로그인하지 않고, 전문 보기는 처리방침 화면을 엶', (tester) async {
    final auth = FakeAuth(loggedIn: false);
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), auth: auth);
    await tester.tap(findText(ChatText.menu));
    await tester.pumpAndSettle();
    await tester.tap(findText(ChatText.loginButton));
    await tester.pumpAndSettle();

    await tester.tap(findText(PrivacyText.full));
    await tester.pumpAndSettle();
    expect(findText(PrivacyText.notice), findsOneWidget);
    expect(findText(PrivacyText.sections.first.heading), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(findText(PrivacyText.cancel));
    await tester.pumpAndSettle();
    expect(findText(PrivacyText.dialogTitle), findsNothing);
    expect(auth.signInCalls, 0);
    expect(findText(ChatText.loginTitle), findsOneWidget);
  });

  testWidgets('로그인했는데 서버에 동의 기록이 없으면 다시 묻고, 거부하면 로그아웃', (tester) async {
    final auth = FakeAuth();
    final api = FakeApi(places: placesWithoutPhotos())..consentVersion = null;
    await pumpApp(tester, api, auth: auth);
    expect(findText(PrivacyText.afterIntro), findsOneWidget);
    await tester.tap(findText(PrivacyText.declineAfter));
    await tester.pumpAndSettle();
    expect(auth.loggedIn, isFalse);
    expect(api.consentPuts, isEmpty);
  });

  testWidgets('바당 도우미 탭: 무료를 다 쓰면 실패 말풍선 + 내 키 칸, 키를 저장하고 다시 보내면 내 키로 답', (tester) async {
    final api = FakeApi(places: placesWithoutPhotos())..freeUsed = 3;
    final aiKey = AiKeyStore(MemoryKeyVault());
    await pumpApp(tester, api, aiKey: aiKey);
    await tester.tap(findText(ChatText.menu));
    await tester.pumpAndSettle();
    expect(findText(ChatText.quotaFreeUsedUp(3)), findsOneWidget);
    expect(findText(ChatText.keyLabel), findsOneWidget, reason: '무료를 다 썼으면 내 키 칸이 펼쳐져 있음');

    api
      ..failChat = true
      ..failChatCode = 'free_limit';
    await tester.enterText(find.widgetWithText(TextField, ChatText.placeholder), '노을 명소');
    await tester.pump();
    await tester.tap(find.byTooltip(ChatText.send));
    await tester.pumpAndSettle();
    expect(findText(ChatText.failures[ChatFailure.freeLimit]!.title), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, ChatText.keyLabel), 'AIzaUserKey_1234567890-abcdefghij');
    await tester.pump();
    await tester.ensureVisible(findText(ChatText.keySave));
    await tester.tap(findText(ChatText.keySave));
    await tester.pumpAndSettle();
    expect(findText(ChatText.keySaved('AIza…ghij')), findsOneWidget, reason: '앞뒤 4자만 보임');

    api.failChat = false;
    await tester.ensureVisible(findText(ChatText.retry));
    await tester.tap(findText(ChatText.retry));
    await tester.pumpAndSettle();
    expect(api.chatCalls.last.aiKey, 'AIzaUserKey_1234567890-abcdefghij');
    expect(findText(chatJson['reply'] as String), findsOneWidget);
    expect(findTextContaining(ChatText.quotaOwnKey), findsOneWidget);
  });
}
