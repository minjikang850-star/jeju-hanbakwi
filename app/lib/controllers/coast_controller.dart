import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../logic/coast_filter.dart';
import '../models/coast_place.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 메인(바다 둘러보기) 화면의 상태: 서버에서 받은 해안·포구와 고른 조건(권역·해시태그·검색어).
/// 웹의 hooks/useCoastFilter + useCoastPlaces 와 같은 일을 합니다.
class CoastController extends ChangeNotifier with SafeNotifier {
  CoastController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.loading;
  String? error;
  List<CoastPlace> places = []; // 서버가 준 전체

  String? area;
  String? tag;
  String query = ''; // "검색하기"를 눌러 실제로 거르는 글자

  /// 해안·포구 전체를 불러옵니다. 실패해도 앱이 죽지 않고 status 가 error 가 됩니다.
  Future<void> load() async {
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      final loaded = await api.getCoastPlaces();
      if (isDisposed) return;
      places = loaded;
      status = LoadStatus.ready;
    } on ApiException catch (e) {
      if (isDisposed) return;
      error = e.message;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  void search(String text) {
    query = text.trim();
    notifyListeners();
  }

  // 같은 칩을 다시 누르면 선택을 풉니다.
  void toggleArea(String next) {
    area = area == next ? null : next;
    notifyListeners();
  }

  void toggleTag(String next) {
    tag = tag == next ? null : next;
    notifyListeners();
  }

  /// 테마 배너·일출일몰 버튼은 "다시 누르면 해제" 가 아니라 항상 그 태그로 맞춥니다.
  void pickTag(String next) {
    tag = next;
    notifyListeners();
  }

  void reset() {
    area = null;
    tag = null;
    query = '';
    notifyListeners();
  }

  bool get isFiltered => area != null || tag != null || query.isNotEmpty;

  List<CoastPlace> get filtered => filterCoast(places, area: area, tag: tag, query: query);
  Map<String, List<CoastPlace>> get groups => groupBySection(filtered);
  Map<String, int> get areaCounts => countByArea(places);
  Map<String, CoastPlace?> get covers => areaCovers(places);
  List<String> get tags => popularTags(places);

  /// 큰 배너 사진: 사진이 있는 첫 번째 곳 (없으면 배너가 색 배경만 그림)
  CoastPlace? get hero {
    for (final p in places) {
      if (p.image != null) return p;
    }
    return null;
  }
}
