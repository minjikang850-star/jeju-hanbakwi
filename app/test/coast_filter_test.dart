import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/brand.dart';
import 'package:jeju_hanbakwi/logic/coast_filter.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';

import 'support.dart';

// 웹의 web/src/lib/coast.test.ts 와 같은 내용을 시험합니다.

CoastPlace place(int id, String kind, String area, List<String> tags, {CoastImage? image}) =>
    CoastPlace(id: id, title: '곳$id', kind: kind, area: area, lat: 33.4, lng: 126.5, tags: tags, image: image);

void main() {
  final places = [
    place(1, '해변', '서부', ['노을', '해수욕']),
    place(2, '포구', '서부', ['배 타기']),
    place(3, '해안 명소', '동부', ['노을']),
  ];
  List<int> ids(List<CoastPlace> list) => [for (final p in list) p.id];

  group('filterCoast', () {
    test('조건이 없으면 모두 돌려준다', () {
      expect(filterCoast(places), hasLength(3));
    });
    test('권역과 태그를 함께 건다', () {
      expect(ids(filterCoast(places, area: '서부', tag: '노을')), [1]);
    });
    test('맞는 곳이 없으면 빈 목록', () {
      expect(filterCoast(places, area: '제주시'), isEmpty);
    });
  });

  group('검색어 (matchesQuery · filterCoast 의 query)', () {
    const sea = CoastPlace(
      id: 9,
      title: '월정리해수욕장',
      kind: '해변',
      area: '동부',
      address: '제주시 구좌읍',
      lat: 33.4,
      lng: 126.5,
      oneLiner: '카페가 늘어선 해변',
      tags: ['노을'],
    );
    test('이름·주소·소개·태그·종류·권역 어디에 있어도 찾는다', () {
      for (final q in ['월정리', '구좌읍', '카페', '노을', '해변', '동부']) {
        expect(matchesQuery(sea, q), isTrue, reason: q);
      }
    });
    test('낱말마다 따로 찾아 모두 맞아야 한다 (# 는 무시)', () {
      expect(matchesQuery(sea, '월정리 해변'), isTrue);
      expect(matchesQuery(sea, '#노을 카페'), isTrue);
      expect(matchesQuery(sea, '월정리 서부'), isFalse);
    });
    test('없는 말이면 걸리지 않고, 빈 검색어는 모두 남긴다', () {
      expect(matchesQuery(sea, '한라산'), isFalse);
      expect(filterCoast(places, query: '  '), hasLength(3));
    });
    test('실제 데이터에서도 낱말을 나눠 찾는다', () {
      final found = filterCoast(samplePlaces(), query: '월정리 해변');
      expect(found.map((p) => p.title), contains('월정리해수욕장'));
    });
    test('검색어와 권역을 함께 건다', () {
      expect(ids(filterCoast([...places, sea], area: '동부', query: '노을')), [3, 9]);
    });
  });

  group('areaCovers', () {
    const img = CoastImage(src: 's', author: 'a', license: 'CC0', page: 'p');
    test('권역마다 사진이 있는 첫 곳을 고르고, 없으면 null', () {
      final covers = areaCovers([place(1, '해변', '서부', []), place(2, '포구', '서부', [], image: img), place(3, '해변', '서부', [], image: img)]);
      expect(covers['서부']?.id, 2);
      expect(covers['제주시'], isNull);
    });
    test('시험용 데이터는 네 권역 모두 대표 사진이 있다', () {
      final covers = areaCovers(samplePlaces());
      for (final a in coastAreas) {
        expect(covers[a], isNotNull, reason: a);
      }
    });
  });

  test('테마 배너의 해시태그가 데이터에 있다 (brand.dart)', () {
    final tags = popularTags(samplePlaces());
    for (final t in CoastText.themes) {
      for (final x in tagsOf(t.tag)) {
        expect(tags, contains(x));
      }
    }
  });

  test('포구·맛집 배너는 #포구 #맛집 #카페 로 나눠 보이고, 셋 중 하나만 있어도 걸린다', () {
    expect(tagLabel('포구·맛집'), '#포구 #맛집 #카페');
    expect(tagLabel('노을'), '#노을');
    final hits = filterCoast(samplePlaces(), tag: '포구·맛집');
    expect(hits.any((p) => p.kind == '포구'), isTrue);
    expect(hits.any((p) => p.tags.contains('카페')), isTrue);
  });

  test('맛집 76곳은 모두 사진과 출처가 있다', () {
    final food = samplePlaces().where((p) => p.kind == '맛집');
    expect(food, hasLength(76));
    expect([for (final p in food) if (p.image == null || p.image!.author.isEmpty) p.title], isEmpty);
  });

  group('sectionOf · groupBySection · countByArea · popularTags', () {
    test('섹션은 하러 가는 일로 나눈다 (웹과 같은 규칙)', () {
      expect(sectionOf(kind: '해변', tags: ['해수욕', '물가 체험']), '물놀이');
      expect(sectionOf(kind: '포구', tags: ['스노클링', '물가 체험']), '물놀이');
      expect(sectionOf(kind: '포구', tags: ['배 타기', '배·물 체험']), '배 타기');
      expect(sectionOf(kind: '포구', tags: ['배 타기', '배·물 체험', '포구']), '포구·이야기'); // 배가 뜨는 항구
      expect(sectionOf(kind: '해안 명소', tags: ['산책', '지질·풍경']), '해안 절경');
      expect(sectionOf(kind: '해안 명소', tags: ['해녀']), '포구·이야기');
      expect(sectionOf(kind: '맛집', tags: ['물가 체험']), '맛집');
      // 카드 이름표: 맛집 섹션은 식당이면 맛집, #카페면 카페. 다른 섹션은 섹션 이름 그대로
      expect(badgeOf(kind: '맛집', tags: ['회', '맛집']), '맛집');
      expect(badgeOf(kind: '맛집', tags: ['카페']), '카페');
      expect(badgeOf(kind: '해변', tags: ['물가 체험', '카페']), '물놀이');
    });
    test('실제 135곳: 물놀이 14 · 배 타기 9 · 해안 절경 17 · 포구·이야기 19 · 맛집 76', () {
      final g = groupBySection(samplePlaces());
      expect({for (final e in g.entries) e.key: e.value.length}, {'물놀이': 14, '배 타기': 9, '해안 절경': 17, '포구·이야기': 19, '맛집': 76});
      // 맛집은 음식 종류(첫 태그)마다 4곳 이상 있어 고를 수 있습니다.
      const kinds = ['한식', '해산물', '갈치', '회', '국수', '해장국', '흑돼지·고기', '중식', '일식', '양식', '버거·분식', '카페'];
      for (final k in kinds) {
        expect(g['맛집']!.where((p) => p.tags.first == k).length, greaterThanOrEqualTo(4), reason: k);
      }
      expect(g['맛집']!.every((p) => kinds.contains(p.tags.first)), isTrue);
      expect(g['배 타기']!.map((p) => p.title), contains('우도 잠수함'));
      expect(g['포구·이야기']!.map((p) => p.title), containsAll(['제주해녀박물관', '하도리 철새도래지', '한림항']));
    });
    test('권역 개수를 센다 (없는 권역은 0)', () {
      expect(countByArea(places), {'제주시': 0, '동부': 1, '서귀포시': 0, '서부': 2});
    });
    test('많이 쓰인 태그가 앞에 오고, 같으면 가나다순', () {
      expect(popularTags(places), ['노을', '배 타기', '해수욕']);
    });
  });
}
