// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 새 서버 주소를 쓰려면 docs/api.md 를 먼저 고치고 이 파일에 메서드를 하나 더하세요.
// (웹의 web/src/lib/api.ts 와 같은 주소를 부릅니다)

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/chat.dart';
import '../models/coast_place.dart';
import '../models/coast_route.dart';
import '../models/consent.dart';
import '../models/my_course.dart';
import '../models/sea_state.dart';
import '../models/sun_times.dart';
import '../models/today_pick.dart';
import '../models/travel_info.dart';

/// 서버가 돌려준 오류(또는 서버에 닿지 못한 상황)를 한국어 메시지로 담습니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null
  final String? code; // 서버가 준 오류 종류 (예: "free_limit", docs/api.md). 401 이면 "login"

  const ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => message;
}

/// 서버(FastAPI)와 통하는 **유일한 문**. docs/api.md 의 주소를 하나씩 메서드로 만들었습니다.
/// 서버 오류는 모두 한국어 메시지를 담은 [ApiException] 으로 바뀌어 나옵니다.
/// [client] 를 밖에서 넣을 수 있게 해 두면 테스트에서 가짜 서버를 꽂을 수 있습니다.
class ApiClient {
  final http.Client _client;
  final String baseUrl;

  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? Config.apiUrl;

  /// 해안·포구 전체 (GET /coast). 50곳이 안 되어 한 번에 받아 화면에서 거릅니다.
  Future<List<CoastPlace>> getCoastPlaces() async {
    final json = await _get('/coast') as Map<String, dynamic>;
    final places = <CoastPlace>[];
    for (final item in json['items'] as List) {
      final place = CoastPlace.fromJson(item as Map<String, dynamic>);
      // 좌표가 없는 곳(null)은 지도·거리 계산을 못 해서 뺍니다.
      if (place != null) places.add(place);
    }
    return places;
  }

  /// 오늘(한국 날짜) 제주 일출·일몰 (GET /coast/sun). 서버에 인증키가 없으면 503 → ApiException
  Future<SunTimes> getSunTimes() async => SunTimes.fromJson(await _get('/coast/sun') as Map<String, dynamic>);

  /// 지금 바다 상태 — 권역별 파도 · 수온 · 물때 (GET /coast/sea). 못 받으면 503 → ApiException
  Future<SeaState> getSeaState() async => SeaState.fromJson(await _get('/coast/sea') as Map<String, dynamic>);

  /// 오늘의 바당 추천 — 지금 시각 · 계절 · 날씨로 서버가 고른 주제와 장소 (GET /coast/today)
  Future<TodayPick> getTodayPick() async => TodayPick.fromJson(await _get('/coast/today') as Map<String, dynamic>);

  /// 장소 한 곳의 운영시간·쉬는 날·주차 … (GET /coast/{id}/info). 서버가 못 구하면(503) ApiException
  Future<TravelInfo> getPlaceInfo(int id) async => TravelInfo.fromJson(await _get('/coast/$id/info') as Map<String, dynamic>);

  /// 들르는 순서대로 장소 번호 2~10개의 실제 도로 거리·시간 (GET /coast/route). mode 는 car · transit · walk
  /// 서버가 못 구하면(503) ApiException 을 던지고, 화면은 직선 어림값을 씁니다.
  Future<CoastRoute> getCoastRoute(List<int> ids, {String mode = 'car'}) async =>
      CoastRoute.fromJson(await _get('/coast/route', query: {'ids': ids.join(','), 'mode': mode}) as Map<String, dynamic>);

  // ---- 바당 도우미 (로그인 필요, docs/api.md 의 POST /coast/chat) ----
  // token: 로그인 토큰(Authorization: Bearer). aiKey: 이 폰에 보관한 내 Gemini 키(X-Gemini-Key) — 서버는 이 요청에만 씁니다.

  /// 바당 도우미에게 묻기. 무료를 다 썼으면 code "free_limit", 너무 빠르면 "rate_limit", 키가 틀리면 "bad_key" 인 ApiException.
  /// AI 가 도구를 부르며 답을 만들어서 다른 주소보다 오래 기다립니다.
  Future<ChatReply> sendChat(String message, List<ChatTurn> history, {required String token, String? aiKey}) async {
    final body = {'message': message, 'history': [for (final t in history) t.toJson()]};
    final json = await _post('/coast/chat', body, timeout: const Duration(seconds: 60), headers: _auth(token, aiKey));
    return ChatReply.fromJson(json as Map<String, dynamic>);
  }

  /// 무료 남은 횟수 · 오늘 쓴 횟수 (GET /coast/chat/quota)
  Future<ChatQuota> getChatQuota(String token) async =>
      ChatQuota.fromJson(await _get('/coast/chat/quota', headers: _auth(token, null)) as Map<String, dynamic>);

  /// 내 키를 쓸 수 있는지 (POST /coast/chat/key-check). 키는 저장되지 않습니다.
  Future<KeyCheck> checkAiKey(String token, String aiKey) async => KeyCheck.fromJson(
        await _post('/coast/chat/key-check', null, timeout: const Duration(seconds: 20), headers: _auth(token, aiKey))
            as Map<String, dynamic>,
      );

  // ---- 나만의 바당길 (로그인 필요, docs/api.md 의 /me/courses) ----

  /// 내가 저장한 바당길 한 묶음(20개). 새로 저장한 것이 먼저. cursor 는 앞 묶음의 nextCursor (커서 페이징)
  Future<CoursePage> getMyCourses(String token, {int? cursor}) async {
    final query = {'size': '20', if (cursor != null) 'cursor': '$cursor'};
    final json = await _get('/me/courses', query: query, headers: _auth(token, null)) as Map<String, dynamic>;
    return CoursePage.fromJson(json);
  }

  /// 저장. 없는 장소면 404, 너무 많이 저장했으면 code "too_many" 인 ApiException
  Future<MyCourse> saveMyCourse(String token, String title, List<int> placeIds) async => MyCourse.fromJson(
        await _post('/me/courses', {'title': title, 'place_ids': placeIds}, timeout: const Duration(seconds: 20), headers: _auth(token, null))
            as Map<String, dynamic>,
      );

  Future<void> deleteMyCourse(String token, int id) async {
    final uri = Uri.parse('$baseUrl/me/courses/$id');
    await _send(() => _client.delete(uri, headers: {'Accept': 'application/json', ..._auth(token, null)}), const Duration(seconds: 20));
  }

  // ---- 찜한 곳 (로그인 필요, docs/api.md 의 /me/saved-places) ----

  /// 내가 찜한 장소 번호 전부. 최근에 찜한 것이 먼저.
  /// 하트를 그리려면 전부가 필요해서 next_cursor 가 null 이 될 때까지 50개씩 이어 받습니다. (찜은 200곳까지)
  Future<List<int>> getSavedPlaces(String token) async {
    final ids = <int>[];
    int? cursor;
    for (var i = 0; i < 20; i++) { // 서버가 잘못돼 끝나지 않을 때를 막는 안전장치
      final query = {'size': '50', if (cursor != null) 'cursor': '$cursor'};
      final json = await _get('/me/saved-places', query: query, headers: _auth(token, null)) as Map<String, dynamic>;
      ids.addAll([for (final item in json['items'] as List) ((item as Map)['place_id'] as num).toInt()]);
      final next = (json['next_cursor'] as num?)?.toInt();
      if (next == null || next == cursor) break;
      cursor = next;
    }
    return ids;
  }

  /// 찜하기 (이미 찜했으면 그대로). 너무 많으면 code "too_many" 인 ApiException
  Future<void> savePlace(String token, int placeId) async {
    final uri = Uri.parse('$baseUrl/me/saved-places/$placeId');
    await _send(() => _client.put(uri, headers: {'Accept': 'application/json', ..._auth(token, null)}), const Duration(seconds: 20));
  }

  Future<void> unsavePlace(String token, int placeId) async {
    final uri = Uri.parse('$baseUrl/me/saved-places/$placeId');
    await _send(() => _client.delete(uri, headers: {'Accept': 'application/json', ..._auth(token, null)}), const Duration(seconds: 20));
  }

  // ---- 개인정보 수집·이용 동의 (로그인 필요, docs/api.md 의 /me/consent) ----

  /// 지금 동의서 버전과 내가 마지막으로 동의한 버전
  Future<ServerConsent> getConsent(String token) async =>
      ServerConsent.fromJson(await _get('/me/consent', headers: _auth(token, null)) as Map<String, dynamic>);

  /// 동의 기록 남기기 (같은 버전을 다시 보내도 한 번만 남음). 옛 버전이면 code "old_version" 인 ApiException
  Future<ServerConsent> putConsent(String token, String version) async {
    final uri = Uri.parse('$baseUrl/me/consent');
    final headers = {'Accept': 'application/json', 'Content-Type': 'application/json; charset=utf-8', ..._auth(token, null)};
    final json = await _send(() => _client.put(uri, headers: headers, body: utf8.encode(jsonEncode({'version': version}))), const Duration(seconds: 20));
    return ServerConsent.fromJson(json as Map<String, dynamic>);
  }

  // ---- 계정 삭제 · 탈퇴 (로그인 필요, docs/api.md 의 DELETE /me) ----

  /// 내 기록과 로그인 계정을 모두 지웁니다. 실패하면 code "delete_failed" 인 ApiException
  Future<void> deleteAccount(String token) async {
    final uri = Uri.parse('$baseUrl/me');
    await _send(() => _client.delete(uri, headers: {'Accept': 'application/json', ..._auth(token, null)}), const Duration(seconds: 30));
  }

  Map<String, String> _auth(String token, String? aiKey) => {
        'Authorization': 'Bearer $token',
        if (aiKey != null) 'X-Gemini-Key': aiKey,
      };

  // ---- 공통 처리 ----

  Future<dynamic> _get(String path, {Map<String, String>? query, Map<String, String>? headers}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    return _send(() => _client.get(uri, headers: {'Accept': 'application/json', ...?headers}), const Duration(seconds: 30));
  }

  Future<dynamic> _post(String path, Object? body, {required Duration timeout, Map<String, String>? headers}) {
    final uri = Uri.parse('$baseUrl$path');
    final all = {'Accept': 'application/json', 'Content-Type': 'application/json; charset=utf-8', ...?headers};
    return _send(() => _client.post(uri, headers: all, body: body == null ? null : utf8.encode(jsonEncode(body))), timeout);
  }

  Future<dynamic> _send(Future<http.Response> Function() request, Duration timeout) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } catch (_) {
      // 서버가 꺼져 있거나 주소가 틀린 경우. 앱이 죽지 않고 안내 문구를 보여 주게 합니다.
      throw const ApiException('서버에 연결할 수 없어요. 잠시 후 다시 시도해 주세요.');
    }

    // 한글이 깨지지 않도록 바이트를 직접 UTF-8 로 풉니다.
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return text.isEmpty ? null : jsonDecode(text);
    }
    final status = response.statusCode;
    throw ApiException(_detailOf(text, status), statusCode: status, code: status == 401 ? 'login' : _codeOf(text));
  }

  /// 오류 본문 `{detail: {code, message}}` 의 code (docs/api.md). 없으면 null.
  String? _codeOf(String text) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is Map && json['detail']['code'] is String) return json['detail']['code'] as String;
    } catch (_) {}
    return null;
  }

  /// 오류 본문 `{detail: "..."}` 에서 설명을 꺼냅니다. 모양이 다르면 기본 문구.
  String _detailOf(String text, int status) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is String) return json['detail'] as String;
      if (json is Map && json['detail'] is Map && json['detail']['message'] is String) return json['detail']['message'] as String;
    } catch (_) {}
    if (status == 404) return '찾을 수 없어요.';
    if (status == 503) return '지금은 이 기능을 쓸 수 없어요. 잠시 후 다시 시도해 주세요.';
    return '문제가 생겼어요. (오류 $status)';
  }

  void close() => _client.close();
}
