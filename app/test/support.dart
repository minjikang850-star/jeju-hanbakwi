import 'dart:convert';
import 'dart:io';

import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/coast_route.dart';
import 'package:jeju_hanbakwi/models/sun_times.dart';

/// 웹의 web/src/lib/coast-sample.json 을 그대로 복사한 시험용 데이터 (DB 시드 supabase/seed_coast.sql 의 원본).
/// 그 파일은 사진을 image: {src, author, license, page} 로 들고 있어서,
/// 서버가 주는 모양(image_url · image_credit · image_source_url)으로 바꿔 돌려줍니다.
List<Map<String, dynamic>> sampleCoastJson() {
  final raw = jsonDecode(File('test/fixtures/coast_sample.json').readAsStringSync()) as List;
  final result = <Map<String, dynamic>>[];
  for (final item in raw.cast<Map<String, dynamic>>()) {
    final image = item['image'] as Map?;
    result.add({
      for (final e in item.entries)
        if (e.key != 'image') e.key: e.value,
      'image_url': image?['src'],
      'image_credit': image == null ? null : '${image['author']} · ${image['license']}',
      'image_source_url': image?['page'],
    });
  }
  return result;
}

/// 위 시험용 데이터를 앱 모양으로.
List<CoastPlace> samplePlaces() => [for (final j in sampleCoastJson()) CoastPlace.fromJson(j)!];

CoastPlace placeByTitle(List<CoastPlace> places, String title) => places.firstWhere((p) => p.title == title);
CoastPlace placeById(List<CoastPlace> places, int id) => places.firstWhere((p) => p.id == id);

const sunJson = {
  'date': '2026-12-01',
  'location': '제주',
  'sunrise': '07:24',
  'sunset': '17:25',
  'source': '한국천문연구원',
  'source_url': 'https://astro.kasi.re.kr/life/pageView/9',
};

/// 서버 없이 컨트롤러·화면을 시험하는 가짜 ApiClient. 무엇이 불렸는지 기록하고, 실패를 흉내 낼 수 있습니다.
class FakeApi extends ApiClient {
  FakeApi({List<CoastPlace>? places, this.failPlaces = false, this.failSun = false, this.failRoute = false, this.failChat = false})
      : places = places ?? samplePlaces(),
        super(baseUrl: 'http://fake');

  List<CoastPlace> places;
  bool failPlaces;
  bool failSun;
  bool failRoute;
  bool failChat;

  int placeCalls = 0;
  int sunCalls = 0;
  final List<List<int>> routeCalls = [];
  final List<({String message, List<ChatTurn> history})> chatCalls = [];

  /// 챗봇의 다음 답. 기본은 협재 → 한림항 코스.
  ChatReply chatReply = ChatReply.fromJson(chatJson);

  static const _down = ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');

  @override
  Future<List<CoastPlace>> getCoastPlaces() async {
    placeCalls++;
    if (failPlaces) throw _down;
    return places;
  }

  @override
  Future<SunTimes> getSunTimes() async {
    sunCalls++;
    if (failSun) throw const ApiException('일출·일몰 시각을 지금 가져올 수 없습니다.', statusCode: 503);
    return SunTimes.fromJson(sunJson);
  }

  /// 구간마다 10km · 12분인 도로를 돌려줍니다.
  @override
  Future<CoastRoute> getCoastRoute(List<int> ids) async {
    routeCalls.add(ids);
    if (failRoute) throw const ApiException('도로 경로를 지금 가져올 수 없습니다.', statusCode: 503);
    final byId = {for (final p in places) p.id: p};
    return CoastRoute.fromJson({
      'source': 'osrm',
      'legs': [
        for (var i = 0; i + 1 < ids.length; i++) {'from_id': ids[i], 'to_id': ids[i + 1], 'km': 10.0, 'minutes': 12},
      ],
      'path': [for (final id in ids) [byId[id]!.lat, byId[id]!.lng]],
      'total_km': 10.0 * (ids.length - 1),
      'total_minutes': 12 * (ids.length - 1),
    });
  }

  @override
  Future<ChatReply> sendChat(String message, List<ChatTurn> history) async {
    chatCalls.add((message: message, history: history));
    if (failChat) throw const ApiException('바당 도우미가 지금 답할 수 없어요.', statusCode: 503);
    return chatReply;
  }
}

/// 서버 POST /coast/chat 의 답 모양 (docs/api.md). 협재(2) → 한림항(17) 코스.
const chatJson = {
  'reply': '협재해수욕장에서 물놀이하고 한림항에서 비양도 배를 구경해요.',
  'places': [
    {'id': 2, 'title': '협재해수욕장', 'kind': '해변', 'area': '서부'},
    {'id': 17, 'title': '한림항', 'kind': '포구', 'area': '서부'},
  ],
  'is_course': true,
  'sources': ['해안·포구 47곳 (바당올레)'],
};
