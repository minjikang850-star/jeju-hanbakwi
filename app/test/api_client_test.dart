import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';

import 'support.dart';

/// 한글이 깨지지 않도록 UTF-8 로 응답을 만들어 주는 도우미.
http.Response jsonResponse(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('GET /coast', () {
    test('목록을 읽고, 사진 출처 "지은이 · 라이선스" 를 둘로 나눈다', () async {
      late Uri seen;
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen = req.url;
          final items = sampleCoastJson();
          return jsonResponse({'items': items, 'total': items.length});
        }),
      );
      final places = await api.getCoastPlaces();
      expect(seen.toString(), 'http://fake/coast');
      expect(places, hasLength(sampleCoastJson().length));
      final hamdeok = placeByTitle(places, '함덕해수욕장');
      expect(hamdeok.image?.author, 'Hong Da Hyeon');
      expect(hamdeok.image?.license, 'CC0');
      expect(hamdeok.image?.page, startsWith('https://commons.wikimedia.org/wiki/File:'));
      // 공공데이터(TourAPI) 사진: "한국관광공사 · 공공누리 제1유형"
      final hyeopjae = placeByTitle(places, '협재해수욕장');
      expect(hyeopjae.image?.author, '한국관광공사');
      expect(hyeopjae.image?.license, '공공누리 제1유형');
      // 비짓제주 오픈 API(공공데이터포털, 이용허락범위 제한 없음) 사진
      final soonok = placeByTitle(places, '순옥이네명가');
      expect(soonok.image?.author, '제주관광공사(비짓제주)');
      expect(soonok.image?.license, '공공데이터 이용허락 제한 없음');
      // 공공데이터 어디에도 사진이 없는 맛집은 저작권 없는(CC0) 음식 사진을 "예시 사진" 이라고 밝혀 씀
      final haebyeon = placeByTitle(places, '해변횟집 (애월)');
      expect(haebyeon.image?.author, endsWith('(음식 예시 사진)'));
      expect(haebyeon.image?.license, 'CC0');
    });

    test('좌표가 없는 곳은 뺀다 (지도·거리 계산을 못 해서)', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async => jsonResponse({
              'items': [
                {'id': 1, 'title': '좌표 있음', 'kind': '해변', 'area': '동부', 'lat': 33.5, 'lng': 126.6, 'tags': <String>[]},
                {'id': 2, 'title': '좌표 없음', 'kind': '해변', 'area': '동부', 'lat': null, 'lng': null, 'tags': <String>[]},
              ],
              'total': 2,
            })),
      );
      final places = await api.getCoastPlaces();
      expect(places.map((p) => p.title), ['좌표 있음']);
    });
  });

  test('여행 정보: GET /coast/{id}/info 를 부르고 없는 칸은 null', () async {
    late Uri asked;
    final api = ApiClient(baseUrl: 'http://fake', client: MockClient((req) async {
      asked = req.url;
      return jsonResponse(infoJson(7));
    }));
    final info = await api.getPlaceInfo(7);
    expect(asked.path, '/coast/7/info');
    expect(info.hasFields, isTrue);
    expect(info.fields['hours'], '07:00~19:00');
    expect(info.fields['fee'], isNull);
    expect(info.updated, '2026-11-24');
  });

  test('GET /coast/sun: 일출·일몰 시각을 읽는다', () async {
    final api = ApiClient(baseUrl: 'http://fake', client: MockClient((req) async => jsonResponse(sunJson)));
    final sun = await api.getSunTimes();
    expect([sun.sunrise, sun.sunset, sun.date], ['07:24', '17:25', '2026-12-01']);
  });

  test('GET /coast/route: ids 를 쉼표로 이어 보내고 구간·경로 선을 읽는다', () async {
    late Uri seen;
    final api = ApiClient(
      baseUrl: 'http://fake',
      client: MockClient((req) async {
        seen = req.url;
        return jsonResponse({
          'source': 'osrm',
          'legs': [
            {'from_id': 12, 'to_id': 9, 'km': 24.5, 'minutes': 28},
          ],
          'path': [
            [33.4, 126.3],
            [33.39, 126.31],
          ],
          'total_km': 24.5,
          'total_minutes': 28,
        });
      }),
    );
    final route = await api.getCoastRoute([12, 9]);
    expect(seen.path, '/coast/route');
    expect(seen.queryParameters['ids'], '12,9');
    expect(route.legs.single.km, 24.5);
    expect(route.path.first.latitude, 33.4);
  });

  group('오류', () {
    test('서버가 준 detail 을 그대로 메시지로', () async {
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async => jsonResponse({'detail': '일출·일몰 시각을 지금 가져올 수 없습니다.'}, 503)),
      );
      await expectLater(
        api.getSunTimes(),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 503)
            .having((e) => e.message, 'message', '일출·일몰 시각을 지금 가져올 수 없습니다.')),
      );
    });
    test('서버에 닿지 못하면 statusCode 없이 안내 문구', () async {
      final api = ApiClient(baseUrl: 'http://fake', client: MockClient((req) async => throw http.ClientException('down')));
      await expectLater(
        api.getCoastPlaces(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', isNull)),
      );
    });
  });

  group('나만의 바당길 /me/courses', () {
    test('목록 · 저장 · 지우기(본문 없는 204)에 토큰을 붙이고, 넘치면 too_many', () async {
      final seen = <String>[];
      final api = ApiClient(
        baseUrl: 'http://fake',
        client: MockClient((req) async {
          seen.add('${req.method} ${req.url.path} ${req.headers['Authorization']}');
          final item = {'id': 3, 'title': '동쪽 바다', 'place_ids': [1, 7], 'created_at': '2026-12-04T09:00:00+00:00'};
          if (req.method == 'GET') return jsonResponse({'items': [item]});
          if (req.method == 'DELETE') return http.Response('', 204);
          final body = jsonDecode(utf8.decode(req.bodyBytes)) as Map;
          if ((body['place_ids'] as List).length > 2) {
            return jsonResponse({'detail': {'code': 'too_many', 'message': '바당길은 30개까지 저장할 수 있어요.'}}, 400);
          }
          return jsonResponse({...item, 'title': body['title'], 'place_ids': body['place_ids']}, 201);
        }),
      );
      final page = await api.getMyCourses('tok');
      expect(page.items.single.placeIds, [1, 7]);
      expect(page.nextCursor, isNull);
      final saved = await api.saveMyCourse('tok', '서쪽', [2, 9]);
      expect(saved.title, '서쪽');
      expect(saved.placeIds, [2, 9]);
      await api.deleteMyCourse('tok', 3);
      expect(seen, ['GET /me/courses Bearer tok', 'POST /me/courses Bearer tok', 'DELETE /me/courses/3 Bearer tok']);
      await expectLater(
        api.saveMyCourse('tok', '많이', [1, 2, 3]),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'too_many')),
      );
    });
  });

  group('커서 페이징 (docs/api.md 의 /me/courses · /me/saved-places)', () {
    test('바당길은 cursor · size 를 보내고 next_cursor 를 돌려준다', () async {
      final queries = <Map<String, String>>[];
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((req) async {
          queries.add(req.url.queryParameters);
          final item = {'id': 41, 'title': '한 바퀴', 'place_ids': [1], 'created_at': '2026-12-07T09:00:00+00:00'};
          return jsonResponse({'items': [item], 'next_cursor': 41});
        }),
      );
      final first = await api.getMyCourses('tok');
      expect(first.nextCursor, 41);
      await api.getMyCourses('tok', cursor: 41);
      expect(queries, [{'size': '20'}, {'size': '20', 'cursor': '41'}]);
    });

    test('찜은 next_cursor 가 null 이 될 때까지 이어 받아 전부 모은다', () async {
      final asked = <String?>[];
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((req) async {
          final cursor = req.url.queryParameters['cursor'];
          asked.add(cursor);
          return switch (cursor) {
            null => jsonResponse({'items': [{'place_id': 9}, {'place_id': 7}], 'next_cursor': 30}),
            '30' => jsonResponse({'items': [{'place_id': 3}], 'next_cursor': null}),
            _ => jsonResponse({'items': [], 'next_cursor': null}),
          };
        }),
      );
      expect(await api.getSavedPlaces('tok'), [9, 7, 3]);
      expect(asked, [null, '30']);
    });

    test('서버가 같은 커서를 계속 주어도 멈춘다', () async {
      var calls = 0;
      final api = ApiClient(
        baseUrl: 'http://test',
        client: MockClient((req) async {
          calls += 1;
          return jsonResponse({'items': [{'place_id': 1}], 'next_cursor': 5});
        }),
      );
      await api.getSavedPlaces('tok');
      expect(calls, 2);
    });
  });
}
