// 서버와 통하는 유일한 문: 화면과 컨트롤러는 http 를 직접 부르지 않고 여기 메서드만 씁니다.
// 새 서버 주소를 쓰려면 docs/api.md 를 먼저 고치고 이 파일에 메서드를 하나 더하세요.
// (웹의 web/src/lib/api.ts 와 같은 주소를 부릅니다)

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/chat.dart';
import '../models/coast_place.dart';
import '../models/coast_route.dart';
import '../models/sun_times.dart';

/// 서버가 돌려준 오류(또는 서버에 닿지 못한 상황)를 한국어 메시지로 담습니다.
class ApiException implements Exception {
  final String message;
  final int? statusCode; // 서버에 닿지 못했으면 null

  const ApiException(this.message, {this.statusCode});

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

  /// 들르는 순서대로 장소 번호 2~10개의 실제 도로 거리·시간 (GET /coast/route).
  /// 서버가 못 구하면(503) ApiException 을 던지고, 화면은 직선 어림값을 씁니다.
  Future<CoastRoute> getCoastRoute(List<int> ids) async =>
      CoastRoute.fromJson(await _get('/coast/route', query: {'ids': ids.join(',')}) as Map<String, dynamic>);

  /// 바당 도우미에게 묻기 (POST /coast/chat). 서버에 AI 키가 없거나 AI 가 못 답하면 503 → ApiException.
  /// AI 가 도구를 부르며 답을 만들어서 다른 주소보다 오래 기다립니다.
  Future<ChatReply> sendChat(String message, List<ChatTurn> history) async {
    final body = {'message': message, 'history': [for (final t in history) t.toJson()]};
    return ChatReply.fromJson(await _post('/coast/chat', body, timeout: const Duration(seconds: 60)) as Map<String, dynamic>);
  }

  // ---- 공통 처리 ----

  Future<dynamic> _get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);
    return _send(() => _client.get(uri, headers: {'Accept': 'application/json'}), const Duration(seconds: 30));
  }

  Future<dynamic> _post(String path, Object body, {required Duration timeout}) {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {'Accept': 'application/json', 'Content-Type': 'application/json; charset=utf-8'};
    return _send(() => _client.post(uri, headers: headers, body: utf8.encode(jsonEncode(body))), timeout);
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
    throw ApiException(_detailOf(text, response.statusCode), statusCode: response.statusCode);
  }

  /// 오류 본문 `{detail: "..."}` 에서 설명을 꺼냅니다. 모양이 다르면 기본 문구.
  String _detailOf(String text, int status) {
    try {
      final json = jsonDecode(text);
      if (json is Map && json['detail'] is String) return json['detail'] as String;
    } catch (_) {}
    if (status == 404) return '찾을 수 없어요.';
    if (status == 503) return '지금은 이 기능을 쓸 수 없어요. 잠시 후 다시 시도해 주세요.';
    return '문제가 생겼어요. (오류 $status)';
  }

  void close() => _client.close();
}
