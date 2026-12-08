import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../api/api_client.dart';
import '../logic/coast_filter.dart';
import '../logic/course.dart';
import '../logic/course_share.dart';
import '../models/coast_place.dart';
import '../models/coast_route.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 코스 짜기 화면의 상태(시간·권역·취향·해시태그·동행·몇 번째 코스)를 들고, 바뀔 때마다 코스를 다시 짭니다.
/// 웹의 hooks/useCourse + useRoadRoute 와 같은 일을 합니다.
///
/// 1) 직선 어림으로 장소와 순서를 정하고 → 2) 그 순서의 실제 도로 거리·시간을 서버에 물어 시각을 다시 맞춥니다.
/// 도로 정보가 오기 전이거나 못 받으면 직선 어림값 코스를 그대로 보여 줍니다.
class CourseController extends ChangeNotifier with SafeNotifier {
  CourseController({required this.api, this.roadWait = const Duration(milliseconds: 400)});

  final ApiClient api;

  /// 조건 칩을 빠르게 바꿀 때마다 묻지 않도록 잠깐 기다렸다가 마지막 순서만 묻습니다. (테스트에서는 0)
  final Duration roadWait;

  LoadStatus status = LoadStatus.loading;
  String? error;
  List<CoastPlace> places = [];

  String duration = '하루';
  String area = '동부';
  List<String> chosenTastes = []; // 고른 취향 (여러 개)
  List<String> picked = []; // 고른 해시태그 (여러 개)
  String? companion;
  int _variant = 0;

  /// 이동수단 (car · transit · walk). 바꿔도 같은 장소로, 시간만 다시 셉니다.
  String mode = 'car';

  /// 일정·지도에서 고른 장소의 순서(0부터). 코스가 바뀌면 고른 것을 풉니다.
  int? active;

  Course _draft = const Course(stops: [], endTime: '09:00', basis: 'straight');

  // 도로 정보: 어떤 순서(key)에 대한 결과인지 함께 들고 있어서, 코스가 바뀐 뒤 늦게 온 옛 결과를 쓰지 않습니다.
  String _roadKey = '';
  CoastRoute? _route;
  bool _roadFailed = false;
  Timer? _timer;

  Future<void> load() async {
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      final loaded = await api.getCoastPlaces();
      if (isDisposed) return;
      places = loaded;
      status = LoadStatus.ready;
      _rebuild();
    } on ApiException catch (e) {
      if (isDisposed) return;
      error = e.message;
      status = LoadStatus.error;
      notifyListeners();
    }
  }

  /// 보여 줄 코스: 도로 정보가 있으면 그 거리·시간으로 다시 맞춘 코스, 없으면 직선 어림 코스.
  Course get course => _route != null ? applyRoadLegs(_draft, _route!.legs) : _draft;

  CourseSummary get summary => summarizeCourse(course);

  /// 취향별 해시태그: 메인 화면과 같은 목록(많이 쓰인 순)을 취향으로 나눈 것
  List<TasteGroup> get groups => tasteGroups(popularTags(places));

  /// 코스에 실제로 쓰는 해시태그 (취향만 고른 경우 그 취향의 태그 전부)
  List<String> get tags => effectiveTags(groups, chosenTastes, picked);

  /// 코스 제목 아래 한 줄 (#노을 · #카페)
  String get tasteLine => tasteSummary(groups, chosenTastes, picked);

  LoadStatus get roadStatus {
    if (_draft.stops.length < 2) return LoadStatus.idle;
    if (_route != null) return LoadStatus.ready;
    return _roadFailed ? LoadStatus.error : LoadStatus.loading;
  }

  /// 지도에 그릴 도로 선. 도로 정보가 없으면 null (지도는 장소끼리 잇는 점선을 그림)
  List<LatLng>? get roadPath => course.isRoad ? _route?.path : null;

  // ---- 고르기 (조건을 바꾸면 첫 번째 코스부터 다시 보여 줍니다) ----

  /// 친구에게 보낼 웹 주소. 받은 사람의 웹 화면이 같은 조건으로 같은 코스를 짭니다.
  String shareUrl(String webUrl) =>
      '$webUrl${courseSharePath(duration: duration, area: area, tastes: chosenTastes, picked: picked, companion: companion, variant: _variant, mode: mode)}';

  void setDuration(String value) => _change(() => duration = value);
  void setArea(String value) => _change(() => area = value);

  /// 취향 · 해시태그는 여러 개. 같은 칩을 다시 누르면 뺍니다. 취향을 빼면 그 아래에서 고른 해시태그도 함께 뺍니다.
  void toggleTaste(String key) => _change(() {
    if (chosenTastes.contains(key)) {
      final own = groups.where((g) => g.key == key).expand((g) => g.tags).toSet();
      picked = picked.where((t) => !own.contains(t)).toList();
      chosenTastes = chosenTastes.where((k) => k != key).toList();
    } else {
      chosenTastes = [...chosenTastes, key];
    }
  });

  void toggleTag(String value) => _change(() => picked = picked.contains(value) ? picked.where((t) => t != value).toList() : [...picked, value]);

  void clearTastes() => _change(() {
    chosenTastes = [];
    picked = [];
  });

  // 같은 칩을 다시 누르면 "고르지 않음"으로 돌아갑니다.
  void toggleCompanion(String value) => _change(() => companion = companion == value ? null : value);

  void setMode(String value) {
    if (value == mode) return;
    mode = value;
    final keep = active; // 같은 장소라 고른 것도 그대로
    _rebuild();
    active = keep;
    notifyListeners();
  }

  void reshuffle() {
    _variant += 1;
    _rebuild();
  }

  /// 같은 장소를 다시 누르면 고른 것을 풉니다.
  void select(int index) {
    active = active == index ? null : index;
    notifyListeners();
  }

  void _change(void Function() update) {
    update();
    _variant = 0;
    _rebuild();
  }

  void _rebuild() {
    active = null;
    _draft = buildCourse(places, CourseOptions(duration: duration, area: area, tags: tags, companion: companion, variant: _variant, mode: mode));
    _askRoad();
    notifyListeners();
  }

  void _askRoad() {
    final ids = [for (final s in _draft.stops) s.place.id];
    final key = '${ids.join(',')}|$mode'; // 이동수단이 바뀌어도 다시 묻습니다
    if (key == _roadKey) return; // 같은 순서면 이미 받았거나 묻는 중
    _roadKey = key;
    _route = null;
    _roadFailed = false;
    _timer?.cancel();
    if (ids.length < 2) return;
    final asked = mode;
    _timer = Timer(roadWait, () async {
      try {
        final route = await api.getCoastRoute(ids, mode: asked);
        if (isDisposed || key != _roadKey) return;
        _route = route;
      } on ApiException {
        if (isDisposed || key != _roadKey) return;
        _roadFailed = true;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
