import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jeju_hanbakwi/api/api_client.dart';
import 'package:jeju_hanbakwi/controllers/load_status.dart';
import 'package:jeju_hanbakwi/controllers/today_controller.dart';
import 'package:jeju_hanbakwi/models/coast_place.dart';
import 'package:jeju_hanbakwi/models/today_pick.dart';

import 'api_client_test.dart' show jsonResponse;
import 'support.dart';

/// 오늘의 바당 추천 (docs/api.md 의 GET /coast/today). 웹의 lib/today.test.ts 와 같은 경우를 봅니다.
void main() {
  CoastPlace place(int id, String kind, {bool photo = true}) => CoastPlace(
        id: id,
        title: '곳$id',
        kind: kind,
        area: '동부',
        lat: 33.5,
        lng: 126.8,
        image: photo ? const CoastImage(src: 'https://example.com/a.jpg', author: '누구', license: 'CC0', page: '') : null,
      );

  TodayPick pickOf(List<CoastPlace> places) {
    final p = TodayPick.fromJson(todayJson());
    return TodayPick(
      date: p.date,
      season: p.season,
      timeLabel: p.timeLabel,
      weather: p.weather,
      themeKey: p.themeKey,
      title: p.title,
      reason: p.reason,
      tag: p.tag,
      places: places,
      sources: p.sources,
    );
  }

  test('서버 답을 읽고, 지금 상황을 칩으로 — 날씨를 못 받으면 계절 · 시각만', () {
    final pick = TodayPick.fromJson(todayJson());
    expect(pick.title, '비·바람 피해 즐기는 바다');
    expect(pick.places, hasLength(2));
    expect(pick.chips, ['겨울 낮', '이슬비 20℃', '바람 6.4m/s', '파도 1.0~1.6m'], reason: '바람 옆에 파도');
    expect(TodayPick.fromJson(todayJson(weather: false, wave: false)).chips, ['겨울 낮']);
    expect(TodayPick.fromJson(todayJson(weather: false)).chips, ['겨울 낮', '파도 1.0~1.6m']);
  });

  test('카드 사진: 추천에 바다가 있으면 바다 사진, 없으면 추천 장소 사진 중 하나, 아무도 없으면 없음', () {
    final food = place(1, '맛집');
    final sea = place(2, '해변');
    final noPhoto = place(3, '해변', photo: false);
    expect(pickOf([food, noPhoto, sea]).cover?.id, 2);
    expect(isSeaPhoto(sea), isTrue);
    expect(pickOf([noPhoto, food]).cover?.id, 1);
    expect(isSeaPhoto(food), isFalse);
    expect(pickOf([noPhoto]).cover, isNull);
  });

  test('GET /coast/today 를 부른다', () async {
    late Uri seen;
    final api = ApiClient(
      baseUrl: 'http://fake',
      client: MockClient((req) async {
        seen = req.url;
        return jsonResponse(todayJson());
      }),
    );
    final pick = await api.getTodayPick();
    expect(seen.path, '/coast/today');
    expect(pick.themeKey, 'shelter');
  });

  test('컨트롤러: 받으면 ready, 서버가 꺼져 있으면 error (앱은 죽지 않음)', () async {
    final ok = TodayController(api: FakeApi())..load();
    await Future<void>.delayed(Duration.zero);
    expect(ok.status, LoadStatus.ready);
    expect(ok.pick?.places, hasLength(2));

    final down = TodayController(api: FakeApi()..failToday = true);
    await down.load();
    expect(down.status, LoadStatus.error);
    expect(down.pick, isNull);
  });

  test('서버에 닿지 못하면 ApiException', () async {
    final api = ApiClient(baseUrl: 'http://fake', client: MockClient((req) async => throw http.ClientException('down')));
    await expectLater(api.getTodayPick(), throwsA(isA<ApiException>()));
  });
}
