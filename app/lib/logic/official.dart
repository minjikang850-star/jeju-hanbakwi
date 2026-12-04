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
// 트윈쉽스 참고자료의 "공식 링크" 칸에 있는 운영처 등 (참고자료 그대로라 몇 곳은 http)
const referenceLinks = {
  'seaworld': OfficialLink('운영처 (제주씨월드)', 'https://jejuseaworld.co.kr/'),
  'seongsanpo': OfficialLink('운영처 (성산포유람선)', 'http://www.seongsanpocruise.co.kr/'),
  'gimnyeong': OfficialLink('운영처 (김녕요트투어)', 'http://www.gimnyeongyacht.co.kr/'),
  'sanbang': OfficialLink('운영처 (산방산 유람선)', 'https://www.jejuyr.co.kr/bbs/page.php?hid=page1'),
  'submarine': OfficialLink('운영처 (서귀포 잠수함)', 'https://www.submarine.co.kr/submarine/egovSubmarineList.do'),
  'seogwipo': OfficialLink('운영처 (서귀포 유람선)', 'https://seogwipocruise.com/22'),
  'resom': OfficialLink('운영처 (퍼시픽리솜)', 'https://www.resom.co.kr/pacific/'),
  'jetboat': OfficialLink('운영처 (퍼시픽리솜 제트보트)', 'http://www.resom.co.kr/pacific/jetboat/divingzet.asp'),
  'komsa': OfficialLink('운항현황 (한국해양교통안전공단)', 'https://komsa.or.kr/prog/pssgCurState/kor/sub03_0202/list.do?jbcd=G'),
  'haenyeo': OfficialLink('제주특별자치도 해녀', 'https://www.jeju.go.kr/haenyeo/index.htm'),
};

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
  // ---- 트윈쉽스 참고자료의 해안 장소 (48~73) ----
  '우도 잠수함': PlaceGuide(needs: ['운항 시간', '요금'], links: [_visitJeju('비짓제주 · 우도 잠수함', 'CONT_000000000500476'), referenceLinks['seaworld']!]),
  '성산포 유람선': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['seongsanpo']!]),
  '김녕 요트투어': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['gimnyeong']!]),
  '월정리 투명카약·SUP': PlaceGuide(needs: ['운영 시간', '요금'], links: [_visitJeju('비짓제주 · 월정리 투명카약', 'CNTS_000000000018444')]),
  '판포포구 스노클링': PlaceGuide(needs: ['물때', '이용 구역'], links: [_visitJeju('비짓제주 · 판포포구', 'CNTS_000000000022542')]),
  '산방산 유람선 (화순항)': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['sanbang']!]),
  '서귀포 잠수함 (문섬)': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['submarine']!]),
  '서귀포 유람선': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['seogwipo']!]),
  '중문 요트투어': PlaceGuide(needs: ['운항 시간', '요금'], links: [referenceLinks['resom']!]),
  '중문 제트보트': PlaceGuide(needs: ['운항 시간', '탑승 제한', '요금'], links: [referenceLinks['jetboat']!]),
  '추자도 여객선 (제주항)': PlaceGuide(needs: ['운항 시간', '결항 여부'], links: [referenceLinks['komsa']!]),
  '제주해녀박물관': PlaceGuide(needs: ['관람 시간'], links: [referenceLinks['haenyeo']!]),
  '토끼섬 문주란 자생지': PlaceGuide(cautions: [cautionProtected]), // 천연기념물, 섬 진입·채취 금지
  '문섬 연산호 군락': PlaceGuide(cautions: [cautionProtected]), // 천연기념물, 산호 접촉·채취 금지
  '산방산': PlaceGuide(cautions: [cautionProtected]), // 정상부 출입 제한
};

/// 해녀 태그가 있어도 작업장·마을어장이 아니라 "보기만" 주의를 붙이지 않는 곳 (전시관)
const _notWorkplace = {'제주해녀박물관'};

/// 안내 표에 있는 장소 이름 목록 (테스트용)
List<String> get guidedTitles => _guides.keys.toList();

/// 한 장소의 공식 안내와 주의. 표에 없고 해녀 태그도 없으면 null.
/// 해시태그 "해녀" 가 붙은 곳(해녀 마을 포구 등)은 표에 없어도 해녀 주의를 붙입니다.
PlaceGuide? guideFor({required String title, required List<String> tags, required String kind}) {
  final row = _guides[title] ?? const PlaceGuide();
  final cautions = <String>{...row.cautions};
  // 해녀 식당가(맛집)는 작업장이 아니므로 뺍니다.
  if (tags.contains('해녀') && kind != '맛집' && !_notWorkplace.contains(title)) cautions.add(cautionHaenyeo);
  final guide = PlaceGuide(needs: row.needs, links: row.links, cautions: cautions.toList());
  return guide.needs.isNotEmpty || guide.links.isNotEmpty || guide.cautions.isNotEmpty ? guide : null;
}
