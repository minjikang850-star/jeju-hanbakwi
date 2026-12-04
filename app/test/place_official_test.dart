import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/logic/official.dart';
import 'package:jeju_hanbakwi/logic/place.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';

import 'support.dart';

// 웹의 web/src/lib/place.test.ts · official.test.ts 와 같은 내용을 시험합니다.

void main() {
  final places = samplePlaces();
  CoastPlace byTitle(String t) => placeByTitle(places, t);
  PlaceGuide? guide(CoastPlace p) => guideFor(title: p.title, tags: p.tags, kind: p.kind);

  group('sunSpots (일출·일몰 명소)', () {
    test('#일출 은 일출 명소, #노을 은 일몰 명소, 둘 다 없으면 빈 목록', () {
      expect(sunSpots(byTitle('성산일출봉')), ['일출']);
      expect(sunSpots(byTitle('협재해수욕장')), ['일몰']);
      expect(sunSpots(byTitle('김녕해수욕장')), isEmpty);
    });
    test('일출·일몰 문구가 모두 있다', () {
      for (final s in ['일출', '일몰']) {
        expect(PlaceText.sunHeading[s], isNotNull);
        expect(PlaceText.sunTimeLabel[s], isNotNull);
      }
    });
  });

  group('nearbyPlaces', () {
    final seongsan = byTitle('성산일출봉');
    final near = nearbyPlaces(places, seongsan);
    test('자기 자신은 빼고, 가까운 순서로 4곳', () {
      expect(near, hasLength(4));
      expect(near.map((n) => n.place.id), isNot(contains(seongsan.id)));
      for (var i = 1; i < near.length; i++) {
        expect(near[i].km, greaterThanOrEqualTo(near[i - 1].km));
      }
    });
    test('성산일출봉 가까이에는 성산포항에서 떠나는 배(우도 잠수함)가 있다', () {
      expect(near.map((n) => n.place.title), contains('우도 잠수함'));
    });
  });

  test('카카오맵 링크: 이름과 좌표가 들어간 공개 주소', () {
    final p = byTitle('성산항');
    expect(kakaoMapUrl(p), 'https://map.kakao.com/link/map/${Uri.encodeComponent('성산항')},${p.lat},${p.lng}');
    expect(kakaoDirectionsUrl(p).startsWith('https://map.kakao.com/link/to/'), isTrue);
  });

  group('guideFor (공식 안내·주의)', () {
    test('표의 이름은 모두 실제 데이터에 있다 (이름이 바뀌면 안내가 조용히 사라지지 않게)', () {
      final titles = places.map((p) => p.title).toSet();
      for (final t in guidedTitles) {
        expect(titles, contains(t));
      }
    });
    test('링크는 확인한 공식 사이트(비짓제주 · 해운조합) 또는 참고자료의 공식 링크로만 간다', () {
      final allowed = RegExp(r'^https://(www\.visitjeju\.net/kr/detail/view\?contentsid=|island\.theksa\.co\.kr/)');
      final fromReference = {for (final l in referenceLinks.values) l.url}; // 참고자료의 공식 링크 칸
      for (final p in places) {
        for (final link in guide(p)?.links ?? const <OfficialLink>[]) {
          expect(allowed.hasMatch(link.url) || fromReference.contains(link.url), isTrue, reason: link.url);
          expect(link.label, isNotEmpty);
        }
      }
    });
    test('확인할 것이 있으면 공식 링크도 반드시 있다', () {
      for (final p in places) {
        final g = guide(p);
        if (g != null && g.needs.isNotEmpty) expect(g.links, isNotEmpty, reason: p.title);
      }
    });
    test('배를 타는 포구는 운항 시간 안내가 있다', () {
      for (final p in places.where((p) => p.kind == '포구' && p.tags.contains('배 타기'))) {
        expect(guide(p)?.needs.join(' '), contains('운항 시간'), reason: p.title);
      }
    });
    test('해녀 태그가 있는 포구는 표에 없어도 해녀 주의가 붙고, 해녀 식당가(맛집)는 붙지 않는다', () {
      expect(guide(byTitle('법환포구'))?.cautions, ['해녀']);
      expect(guide(byTitle('김녕항'))?.cautions, ['해녀']);
      expect(guide(byTitle('세화 해녀 식당가')), isNull);
    });
    test('보호구역은 보호구역 주의, 아무 안내도 없는 곳은 null', () {
      expect(guide(byTitle('성산일출봉'))?.cautions, contains('보호구역'));
      expect(guide(byTitle('토끼섬 문주란 자생지'))?.cautions, ['보호구역']);
      expect(guide(byTitle('제주해녀박물관'))?.cautions, isEmpty, reason: '전시관이라 해녀 "보기만" 주의 없음');
      expect(guide(byTitle('하도어촌체험휴양마을'))?.cautions, ['해녀']);
      expect(guide(byTitle('함덕해수욕장')), isNull);
    });
    test('주의 종류마다 화면 문구가 있다', () {
      expect(GuideText.cautions.keys, containsAll([cautionHaenyeo, cautionProtected]));
    });
  });
}
