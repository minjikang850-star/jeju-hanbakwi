import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/logic/coast_filter.dart' show tagsOf;
import 'package:jeju_hanbakwi/logic/story.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/widgets/map_parts.dart';

import 'screens_test.dart' show pumpApp, placesWithoutPhotos;
import 'support.dart';

void main() {
  setUpAll(() => mapTilesEnabled = false);

  group('이야기 한 꼭지: 제주 해녀 (트윈쉽스 참고자료 3.6, 웹 story.ts 와 같음)', () {
    test('이어지는 장소는 모두 바당올레 장소 목록 안에 있다', () {
      final titles = {for (final p in samplePlaces()) p.title};
      for (final s in haenyeoPlaces) {
        expect(titles, contains(s.title));
      }
    });

    test('참고자료의 사실과 지킬 것이 들어 있다', () {
      final text = [...StoryText.body, ...StoryText.rules].join(' ');
      expect(text, contains('2016년 유네스코 인류무형문화유산'));
      expect(text, contains('불턱'));
      expect(text, contains('동의'));
      expect(text, contains('보기만'));
      expect(storyLineFor('법환포구'), contains('해녀'));
      expect(storyLineFor('협재해수욕장'), isNull);
    });

    test('안전 문구: 배 타는 곳은 결항·물가, 바닷가는 물가, 맛집은 없음 (참고자료 3.7)', () {
      expect(safetyFor(tags: ['배 타기'], kind: '포구'), [Safety.ferry, Safety.waterside]);
      expect(safetyFor(tags: ['해수욕'], kind: '해변'), [Safety.waterside]);
      expect(safetyFor(tags: ['시장'], kind: '맛집'), isEmpty);
      expect(SafetyText.ferry.body, contains('신분증'));
      expect(SafetyText.waterside.body, contains('구명조끼'));
      expect(OfficialLinks.items.map((l) => l.url).join(' '), allOf(contains('komsa.or.kr'), contains('weather.go.kr')));
    });

    test('메인 테마 8개(웹과 같은 순서): 참고자료 7개 분류 + 일출·일몰, 테마마다 장소가 있다', () {
      expect(CoastText.themes.map((t) => t.tag), ['배·물 체험', '물가 체험', '해녀', '지질·풍경', '일출·일몰', '이야기', '생태', '포구·맛집']);
      final places = samplePlaces();
      for (final t in CoastText.themes) {
        expect(places.where((p) => tagsOf(t.tag).any(p.tags.contains)), isNotEmpty, reason: t.tag);
      }
    });

    test('챗봇 답의 links 를 읽고, 옛 서버(links 없음)면 빈 목록', () {
      final withLinks = ChatReply.fromJson({...chatJson, 'links': [{'label': '오늘 배가 뜨나요?', 'url': 'https://komsa.or.kr/'}]});
      expect(withLinks.links.single.url, 'https://komsa.or.kr/');
      expect(ChatMessage.fromReply(1, withLinks).links, hasLength(1));
      expect(ChatReply.fromJson(chatJson).links, isEmpty);
    });
  });

  testWidgets('메인 테마 #해녀: 누르면 해녀 4곳 + 짧은 해녀 안내, 카드 → 상세에 해녀 한 줄 · 안전 문구', (tester) async {
    await pumpApp(tester, FakeApi(places: placesWithoutPhotos()), size: const Size(420, 2400));
    expect(find.text(StoryText.title), findsNothing, reason: '메인에 큰 해녀 섹션 없음');
    await tester.ensureVisible(find.text('해녀가 일구는 바다'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('해녀가 일구는 바다'));
    await tester.pumpAndSettle();
    expect(find.text(StoryText.title), findsOneWidget, reason: '해녀 테마일 때만 짧은 안내');
    expect(find.textContaining('#해녀'), findsWidgets);
    await tester.scrollUntilVisible(find.text('법환포구').last, 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('법환포구').last);
    await tester.pumpAndSettle();
    expect(find.text(StoryText.placeNoteTitle), findsOneWidget);
    expect(find.text(SafetyText.waterside.body), findsOneWidget);
  });

  test('메인 배너 사진·검색 문구는 웹 brand.ts 와 같다', () {
    final web = File('../web/src/lib/brand.ts').readAsStringSync();
    expect(web, contains(HeroImage.src));
    expect(web, contains(HeroImage.author));
    expect(web, contains('searchPlaceholder: "${CoastText.searchPlaceholder}"'));
  });
}
