import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/controllers/coast_controller.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/sun_controller.dart';

import '../support.dart';

void main() {
  group('CoastController', () {
    test('불러오면 ready, 전체 목록 · 권역 개수 · 배너 사진이 채워진다', () async {
      final c = CoastController(api: FakeApi());
      expect(c.status, LoadStatus.loading);
      await c.load();
      expect(c.status, LoadStatus.ready);
      expect(c.filtered, hasLength(c.places.length));
      expect(c.areaCounts.values.reduce((a, b) => a + b), c.places.length);
      expect(c.hero?.image, isNotNull);
      expect(c.isFiltered, isFalse);
    });

    test('서버가 꺼져 있으면 error 와 안내 문구, 다시 시도하면 ready', () async {
      final api = FakeApi(failPlaces: true);
      final c = CoastController(api: api);
      await c.load();
      expect(c.status, LoadStatus.error);
      expect(c.error, isNotNull);
      api.failPlaces = false;
      await c.load();
      expect(c.status, LoadStatus.ready);
      expect(api.placeCalls, 2);
    });

    test('권역·태그·검색어로 거르고, 같은 칩을 다시 누르면 풀고, reset 으로 모두 푼다', () async {
      final c = CoastController(api: FakeApi());
      await c.load();
      c.toggleArea('서부');
      expect(c.filtered.every((p) => p.area == '서부'), isTrue);
      c.toggleTag('노을');
      expect(c.filtered.every((p) => p.area == '서부' && p.tags.contains('노을')), isTrue);
      c.toggleArea('서부');
      expect(c.area, isNull);
      c.search('  협재해수욕장  ');
      expect(c.query, '협재해수욕장');
      expect(c.filtered.map((p) => p.title), ['협재해수욕장']);
      expect(c.groups['물놀이']!.single.title, '협재해수욕장');
      c.reset();
      expect([c.area, c.tag, c.query, c.isFiltered], [null, null, '', false]);
    });

    test('pickTag 는 다시 눌러도 풀지 않는다 (테마 배너)', () async {
      final c = CoastController(api: FakeApi());
      await c.load();
      c.pickTag('일출');
      c.pickTag('일출');
      expect(c.tag, '일출');
    });

    test('화면이 닫힌 뒤 늦게 온 응답은 무시한다', () async {
      final c = CoastController(api: FakeApi());
      final pending = c.load();
      c.dispose();
      await pending; // 오류 없이 끝나야 함
    });
  });

  group('SunController', () {
    test('공식 시각을 받으면 ready', () async {
      final s = SunController(api: FakeApi());
      expect(s.status, LoadStatus.idle);
      await s.load();
      expect(s.status, LoadStatus.ready);
      expect(s.times?.sunrise, '07:24');
    });
    test('서버가 503 이면 error 이고 시각을 지어내지 않는다', () async {
      final s = SunController(api: FakeApi(failSun: true));
      await s.load();
      expect(s.status, LoadStatus.error);
      expect(s.times, isNull);
    });
  });
}
