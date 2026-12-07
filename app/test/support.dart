import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/auth/auth_service.dart';
import 'package:jeju_hanbakwi/logic/keep_all.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/coast_route.dart';
import 'package:jeju_hanbakwi/models/consent.dart';
import 'package:jeju_hanbakwi/models/my_course.dart';
import 'package:jeju_hanbakwi/models/sea_state.dart';
import 'package:jeju_hanbakwi/models/sun_times.dart';
import 'package:jeju_hanbakwi/models/today_pick.dart';
import 'package:jeju_hanbakwi/models/travel_info.dart';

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

/// GET /coast/sea 의 답 (docs/api.md). 권역 4곳, 동부만 거친 바다
const seaJson = {
  'areas': [
    {'area': '제주시', 'wave_height_m': 1.0, 'wave_period_s': 4.9, 'wave_level': 'moderate', 'water_temp_c': 17.2, 'water_feel': 'cold',
     'tide': {'now_m': 0.1, 'trend': 'rising', 'next_high': '20:00', 'next_low': '02:00'}},
    {'area': '동부', 'wave_height_m': 2.6, 'wave_period_s': 5.8, 'wave_level': 'rough', 'water_temp_c': 19.4, 'water_feel': 'cool', 'tide': null},
    {'area': '서귀포시', 'wave_height_m': 1.3, 'wave_period_s': 6.0, 'wave_level': 'moderate', 'water_temp_c': 20.0, 'water_feel': 'cool',
     'tide': {'now_m': -0.1, 'trend': 'falling', 'next_high': null, 'next_low': '15:00'}},
    {'area': '서부', 'wave_height_m': 1.1, 'wave_period_s': 5.6, 'wave_level': 'moderate', 'water_temp_c': 19.5, 'water_feel': 'cool',
     'tide': {'now_m': 0.2, 'trend': 'falling', 'next_high': '21:00', 'next_low': '16:00'}},
  ],
  'updated': '2026-12-07T14:00',
  'source': 'Open-Meteo Marine',
  'source_url': 'https://open-meteo.com/en/docs/marine-weather-api',
  'tide_url': 'https://www.khoa.go.kr/swtc/main.do',
};

/// GET /coast/today 의 답 (docs/api.md). 장소는 시험용 데이터의 맛집 두 곳 (비·바람 주제).
/// 위젯 테스트가 인터넷에 나가지 않게 사진 주소는 뺍니다.
Map<String, dynamic> todayJson({bool weather = true, bool wave = true}) {
  final food = [
    for (final p in sampleCoastJson().where((p) => p['kind'] == '맛집').take(2)) {...p, 'image_url': null},
  ];
  return {
    'date': '2026-12-07',
    'season': '겨울',
    'time_label': '낮',
    'situation': '지금 제주 · 겨울 낮 · 이슬비 20℃ · 바람 6.4m/s',
    'weather': weather
        ? {'summary': '이슬비', 'temp': 20, 'wind': 6.4, 'rain': true, 'source': 'Open-Meteo', 'source_url': 'https://open-meteo.com/'}
        : null,
    'wave': wave ? {'min_m': 1.0, 'max_m': 1.6, 'level': 'high'} : null,
    'theme': {'key': 'shelter', 'title': '비·바람 피해 즐기는 바다', 'reason': '바닷가를 걷기 어려운 날이에요.', 'tag': '카페'},
    'places': food,
    'sources': ['바당올레 장소 데이터', '날씨: Open-Meteo'],
  };
}

/// GET /coast/{id}/info 의 답 (docs/api.md). 운영시간·쉬는 날·주차만 있고 나머지는 null
Map<String, dynamic> infoJson(int id) => {
      'place_id': id,
      'status': 'official',
      'official_title': '성산일출봉',
      'fields': {
        for (final k in travelFieldKeys) k: null,
        'hours': '07:00~19:00',
        'closed': '매월 첫째 주 월요일',
        'parking': '가능',
        'shower': '샤워실 · 탈의실 있음',
        'access': '경사로 있음', // 기본 정보 표에서는 보여 주지 않는 칸
        'transit': '성산일출봉입구 정류장',
        'contact': '064-783-0959',
      },
      'source': '한국관광공사 관광정보(TourAPI)',
      'updated': '2026-11-24',
    };

/// 서버 없이 컨트롤러·화면을 시험하는 가짜 ApiClient. 무엇이 불렸는지 기록하고, 실패를 흉내 낼 수 있습니다.
class FakeApi extends ApiClient with FakeMyCourses {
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
  final List<String> routeModes = []; // 이동수단 (car · transit · walk)
  final List<({String message, List<ChatTurn> history, String token, String? aiKey})> chatCalls = [];
  final List<String?> keyChecks = [];

  /// 실패를 흉내 낼 때의 서버 오류 code (null 이면 503 "서버·AI 가 답하지 못함")
  String? failChatCode;

  /// 남은 횟수. 서버 키로 답할 때마다 freeUsed 가 늘어납니다 (내 키면 그대로).
  int freeUsed = 0;
  int todayUsed = 0;
  int quotaCalls = 0;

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

  bool failSea = false;
  int seaCalls = 0;

  @override
  Future<SeaState> getSeaState() async {
    seaCalls++;
    if (failSea) throw const ApiException('바다 정보를 지금 가져올 수 없습니다.', statusCode: 503);
    return SeaState.fromJson(seaJson);
  }

  bool failToday = false;
  int todayCalls = 0;

  @override
  Future<TodayPick> getTodayPick() async {
    todayCalls++;
    if (failToday) throw _down;
    return TodayPick.fromJson(todayJson());
  }

  bool failInfo = false;
  final List<int> infoCalls = [];

  @override
  Future<TravelInfo> getPlaceInfo(int id) async {
    infoCalls.add(id);
    if (failInfo) throw const ApiException('여행 정보를 지금 가져올 수 없습니다.', statusCode: 503);
    return TravelInfo.fromJson(infoJson(id));
  }

  /// 구간마다 10km · 12분인 도로를 돌려줍니다. (도보는 150분, 대중교통은 40분 — 서버의 어림과 같은 셈)
  @override
  Future<CoastRoute> getCoastRoute(List<int> ids, {String mode = 'car'}) async {
    routeCalls.add(ids);
    routeModes.add(mode);
    if (failRoute) throw const ApiException('도로 경로를 지금 가져올 수 없습니다.', statusCode: 503);
    final byId = {for (final p in places) p.id: p};
    return CoastRoute.fromJson({
      'source': 'osrm',
      'legs': [
        for (var i = 0; i + 1 < ids.length; i++)
          {'from_id': ids[i], 'to_id': ids[i + 1], 'km': 10.0, 'minutes': const {'walk': 150, 'transit': 40}[mode] ?? 12},
      ],
      'path': [for (final id in ids) [byId[id]!.lat, byId[id]!.lng]],
      'total_km': 10.0 * (ids.length - 1),
      'total_minutes': (const {'walk': 150, 'transit': 40}[mode] ?? 12) * (ids.length - 1),
      'mode': mode,
    });
  }

  @override
  Future<ChatReply> sendChat(String message, List<ChatTurn> history, {required String token, String? aiKey}) async {
    chatCalls.add((message: message, history: history, token: token, aiKey: aiKey));
    if (failChat) {
      final code = failChatCode;
      throw ApiException('시험용 실패', statusCode: code == null ? 503 : 403, code: code ?? 'ai_unavailable');
    }
    if (aiKey == null) freeUsed++;
    todayUsed++;
    return chatReply;
  }

  @override
  Future<ChatQuota> getChatQuota(String token) async {
    quotaCalls++;
    return ChatQuota(freeLimit: 3, freeUsed: freeUsed, freeLeft: (3 - freeUsed).clamp(0, 3), perMinute: 5, perDay: 30, todayUsed: todayUsed);
  }

  @override
  Future<KeyCheck> checkAiKey(String token, String aiKey) async {
    keyChecks.add(aiKey);
    return const KeyCheck(ok: true, message: '쓸 수 있는 키예요.');
  }
}

/// 나만의 바당길을 저장해 두는 가짜 서버 (GET · POST /me/courses, DELETE /me/courses/{id}). 새것이 먼저.
mixin FakeMyCourses on ApiClient {
  final List<MyCourse> myCourses = [];
  final List<String> myCourseTokens = [];
  bool failMyCourses = false;

  /// 진짜 서버처럼 20개씩: id 큰 순(새것 먼저), cursor 보다 작은 것만
  @override
  Future<CoursePage> getMyCourses(String token, {int? cursor}) async {
    myCourseTokens.add(token);
    if (failMyCourses) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    final rows = [for (final c in myCourses) if (cursor == null || c.id < cursor) c]..sort((a, b) => b.id.compareTo(a.id));
    final page = rows.take(20).toList();
    return CoursePage(page, rows.length > 20 ? page.last.id : null);
  }

  @override
  Future<MyCourse> saveMyCourse(String token, String title, List<int> placeIds) async {
    myCourseTokens.add(token);
    if (failMyCourses) throw const ApiException('저장하지 못했어요.', statusCode: 503);
    final nextId = myCourses.fold(0, (m, c) => c.id > m ? c.id : m) + 1;
    final item = MyCourse(id: nextId, title: title, placeIds: placeIds, createdAt: '2026-12-04T09:00:00+00:00');
    myCourses.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteMyCourse(String token, int id) async {
    myCourseTokens.add(token);
    myCourses.removeWhere((c) => c.id == id);
  }

  // 찜한 곳 (GET /me/saved-places, PUT · DELETE /me/saved-places/{id}). 최근 것이 먼저.
  final List<int> savedPlaceIds = [];
  bool failSavedPlaces = false;

  @override
  Future<List<int>> getSavedPlaces(String token) async {
    if (failSavedPlaces) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return [...savedPlaceIds];
  }

  @override
  Future<void> savePlace(String token, int placeId) async {
    if (failSavedPlaces) throw const ApiException('찜을 저장하지 못했어요.', statusCode: 503);
    if (!savedPlaceIds.contains(placeId)) savedPlaceIds.insert(0, placeId);
  }

  @override
  Future<void> unsavePlace(String token, int placeId) async {
    if (failSavedPlaces) throw const ApiException('찜을 풀지 못했어요.', statusCode: 503);
    savedPlaceIds.remove(placeId);
  }

  // 계정 삭제 (DELETE /me)
  final List<String> accountDeletes = [];
  bool failAccountDelete = false;

  @override
  Future<void> deleteAccount(String token) async {
    if (failAccountDelete) throw const ApiException('계정을 지우지 못했어요.', statusCode: 502, code: 'delete_failed');
    accountDeletes.add(token);
  }

  // 개인정보 동의 (GET · PUT /me/consent). 기본은 이미 지금 버전에 동의한 사람이라 창이 뜨지 않습니다.
  String consentCurrent = '2026-12-04';
  String? consentVersion = '2026-12-04';
  bool failConsent = false;
  final List<String> consentPuts = [];

  @override
  Future<ServerConsent> getConsent(String token) async {
    if (failConsent) throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    return ServerConsent(current: consentCurrent, version: consentVersion);
  }

  @override
  Future<ServerConsent> putConsent(String token, String version) async {
    if (failConsent) throw const ApiException('동의를 저장하지 못했어요.', statusCode: 503);
    consentPuts.add(version);
    consentVersion = version;
    return ServerConsent(current: consentCurrent, version: version, agreedAt: '2026-12-04T09:00:00+00:00');
  }
}

/// 로그인한 척하는 가짜 AuthService (Supabase 를 부르지 않음). loggedIn: false 면 로그인 전.
class FakeAuth extends AuthService {
  FakeAuth({bool loggedIn = true}) : _loggedIn = loggedIn, super(configured: true);

  bool _loggedIn;
  int signInCalls = 0;

  @override
  bool get loggedIn => _loggedIn;

  @override
  String? get accessToken => _loggedIn ? 'test-token' : null;

  @override
  String? get email => _loggedIn ? 'tester@example.com' : null;

  @override
  String? get userId => _loggedIn ? 'test-user' : null;

  @override
  void start() {}

  /// 진짜 구글 대신. 동의 창(beforeSignIn)은 그대로 거칩니다.
  @override
  Future<void> startGoogle() async {
    signInCalls++;
    _loggedIn = true;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _loggedIn = false;
    notifyListeners();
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
  'sources': ['바당올레 해안·포구 장소 목록'],
};

/// 화면 글에는 줄바꿈용 보이지 않는 표시(wordJoiner)가 들어 있어, 그 표시를 빼고 원문과 비교합니다.
Finder findText(String text) => find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? w.textSpan?.toPlainText())?.replaceAll(wordJoiner, '') == text,
      description: 'text "$text"',
    );

/// [findText] 의 "포함" 버전. 줄바꿈용 표시를 뺀 글에 [text] 가 들어 있으면 찾습니다.
Finder findTextContaining(String text) => find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? w.textSpan?.toPlainText())?.replaceAll(wordJoiner, '').contains(text) == true,
      description: 'text containing "$text"',
    );
