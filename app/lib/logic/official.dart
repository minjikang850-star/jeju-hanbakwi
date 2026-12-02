// 공식 안내 링크와 "보기만 해 주세요" 주의를 붙이는 표. 웹의 web/src/lib/official.ts 를 옮겼습니다.
// 운항 시간·요금·개방 여부처럼 자주 바뀌는 정보는 이 서비스가 적지 않고, 공식 안내로 보냅니다.
// 장소를 더하면 아래 _guides 표에 한 줄을 더합니다. (웹의 표와 같이 고칩니다)

class OfficialLink {
  final String label;
  final String url;
  const OfficialLink(this.label, this.url);
}

/// 해녀: 해녀 작업장·마을어장 / 보호구역: 천연기념물·지질명소처럼 보호하는 곳
const cautionHaenyeo = '해녀';
const cautionProtected = '보호구역';

class PlaceGuide {
  final List<String> needs; // 공식 안내에서 확인할 것 (예: "운항 시간", "요금")
  final List<OfficialLink> links;
  final List<String> cautions;
  const PlaceGuide({this.needs = const [], this.links = const [], this.cautions = const []});
}

// 공식 안내 사이트. 비짓제주 = 제주관광공사 공식 관광정보 포털, 여객선예매 = 한국해운조합
OfficialLink _visitJeju(String label, String contentsId) =>
    OfficialLink(label, 'https://www.visitjeju.net/kr/detail/view?contentsid=$contentsId');
const _ferry = OfficialLink('여객선 운항·예매 (한국해운조합)', 'https://island.theksa.co.kr/');

// 장소 이름 → 안내. 이름은 DB 의 title 과 같아야 합니다.
final _guides = <String, PlaceGuide>{
  '성산일출봉': PlaceGuide(
    needs: ['관람 시간', '입장료'],
    links: [_visitJeju('비짓제주 · 성산일출봉', 'CONT_000000000500349')],
    cautions: [cautionProtected],
  ),
  '용머리해안': PlaceGuide(
    needs: ['개방 여부(물때·날씨)', '입장료'],
    links: [_visitJeju('비짓제주 · 용머리해안', 'CONT_000000000500471')],
    cautions: [cautionProtected],
  ),
  '대포동 주상절리대': PlaceGuide(
    needs: ['관람 시간', '입장료'],
    links: [_visitJeju('비짓제주 · 대포해안 주상절리대', 'CNTS_000000000020476')],
    cautions: [cautionProtected],
  ),
  '쇠소깍': PlaceGuide(needs: ['배 타기 운항 시간', '요금'], links: [_visitJeju('비짓제주 · 쇠소깍', 'CONT_000000000500384')]),
  '한림항': PlaceGuide(needs: ['비양도 배 운항 시간', '요금'], links: [_visitJeju('비짓제주 · 비양도', 'CONT_000000000500267'), _ferry]),
  '모슬포항': PlaceGuide(
    needs: ['가파도·마라도 배 운항 시간', '요금'],
    links: [
      _visitJeju('비짓제주 · 마라도 정기여객선', 'CNTS_200000000007473'),
      _visitJeju('비짓제주 · 가파도', 'CNTS_000000000018432'),
      _ferry,
    ],
  ),
  '성산항': PlaceGuide(needs: ['우도 배 운항 시간', '요금'], links: [_visitJeju('비짓제주 · 성산항', 'CNTS_000000000000978'), _ferry]),
  '자구내포구': PlaceGuide(needs: ['차귀도 배 운항 시간', '요금'], links: [_visitJeju('비짓제주 · 차귀도', 'CONT_000000000500612')]),
  '화순금모래해수욕장': PlaceGuide(needs: ['담수풀장 개방 기간'], links: [_visitJeju('비짓제주 · 화순 담수풀장', 'CNTS_000000000018798')]),
  '사계해안': PlaceGuide(cautions: [cautionProtected]), // 사람·동물 발자국 화석 지대
  '수월봉': PlaceGuide(cautions: [cautionProtected]), // 지질명소
  '광치기해변': PlaceGuide(cautions: [cautionHaenyeo]), // 썰물 때 드러나는 바위 해안이 마을어장
};

/// 안내 표에 있는 장소 이름 목록 (테스트용)
List<String> get guidedTitles => _guides.keys.toList();

/// 한 장소의 공식 안내와 주의. 표에 없고 해녀 태그도 없으면 null.
/// 해시태그 "해녀" 가 붙은 곳(해녀 마을 포구 등)은 표에 없어도 해녀 주의를 붙입니다.
PlaceGuide? guideFor({required String title, required List<String> tags, required String kind}) {
  final row = _guides[title] ?? const PlaceGuide();
  final cautions = <String>{...row.cautions};
  // 해녀 식당가(맛집)는 작업장이 아니므로 뺍니다.
  if (tags.contains('해녀') && kind != '맛집') cautions.add(cautionHaenyeo);
  final guide = PlaceGuide(needs: row.needs, links: row.links, cautions: cautions.toList());
  return guide.needs.isNotEmpty || guide.links.isNotEmpty || guide.cautions.isNotEmpty ? guide : null;
}
