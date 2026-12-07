import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../api/api_client.dart';
import '../auth/auth_service.dart';
import '../brand.dart';
import '../logic/course.dart';
import '../logic/my_course.dart';
import '../models/coast_place.dart';
import '../models/coast_route.dart';
import '../models/my_course.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// "나만의 바당길 만들기" 화면의 상태: 고른 장소 순서(ids) · 코스 이름 · 거리/시간 · 저장한 바당길.
/// 웹의 hooks/useMyCourse 와 같은 일을 합니다. (공유는 웹 주소 링크 — 화면이 클립보드에 복사)
class MyCourseController extends ChangeNotifier with SafeNotifier {
  MyCourseController({required this.api, required this.auth, this.roadWait = const Duration(milliseconds: 400)}) {
    auth.addListener(_onAuth);
  }

  final ApiClient api;
  final AuthService auth;

  /// 순서를 빠르게 바꿀 때마다 묻지 않도록 잠깐 기다렸다가 마지막 순서만 묻습니다. (테스트에서는 0)
  final Duration roadWait;

  LoadStatus status = LoadStatus.loading;
  List<CoastPlace> places = [];
  List<int> ids = [];
  String title = '';

  /// 목록에서 고른 장소 번호(id). 지도가 그곳으로 옮겨 갑니다.
  int? active;

  /// 코스를 열 때마다 1씩 늘어, 지도가 그 코스에 맞춰 보여 줍니다.
  int fitKey = 0;

  /// 저장·오류 안내 한 줄
  String? message;
  bool messageIsError = false;
  bool saving = false;

  List<MyCourse> saved = [];
  LoadStatus savedStatus = LoadStatus.idle;
  int? _savedNext; // 커서 페이징: 다음 묶음 (null 이면 끝)
  bool savedMoreBusy = false;
  bool get savedHasMore => _savedNext != null;

  // 도로 정보: 어떤 순서(key)에 대한 결과인지 함께 들고 있어서, 순서가 바뀐 뒤 늦게 온 옛 결과를 쓰지 않습니다.
  String _roadKey = '';
  CoastRoute? _route;
  bool _roadFailed = false;
  Timer? _timer;
  String? _savedFor; // 어느 토큰으로 목록을 불렀는지 (같은 로그인으로 여러 번 부르지 않게)

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final loaded = await api.getCoastPlaces();
      if (isDisposed) return;
      places = loaded;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
    _onAuth();
  }

  bool get loggedIn => auth.loggedIn;
  bool get full => ids.length >= myCourseMax;

  /// 보여 줄 코스: 도로 정보가 있으면 그 거리·시간으로, 없으면 직선 어림.
  Course get course => buildMyCourse(places, ids, _route?.legs, mode, timetable);

  /// 시간표 다듬기 (출발 시각 · 장소별 머무는 시간). 이 화면에서만 쓰고 서버에는 저장하지 않음
  Timetable timetable = defaultTimetable;
  bool get timetableChanged => timetable.start != defaultTimetable.start || timetable.stays.isNotEmpty;

  void setStart(int start) {
    timetable = (start: start, stays: timetable.stays);
    notifyListeners();
  }

  void changeStay(int placeId, int minutes) {
    for (final p in places) {
      if (p.id == placeId) timetable = setStay(timetable, p, minutes);
    }
    notifyListeners();
  }

  void resetTimetable() {
    timetable = defaultTimetable;
    notifyListeners();
  }

  /// 이동수단 (car · transit · walk)
  String mode = 'car';

  void setMode(String value) {
    if (value == mode) return;
    mode = value;
    _askRoad();
    notifyListeners();
  }
  CourseSummary get summary => summarizeCourse(course);

  LoadStatus get roadStatus {
    if (ids.length < 2) return LoadStatus.idle;
    if (_route != null) return LoadStatus.ready;
    return _roadFailed ? LoadStatus.error : LoadStatus.loading;
  }

  List<LatLng>? get roadPath => course.isRoad ? _route?.path : null;

  String get finalTitle => title.trim().isEmpty ? MyCourseText.defaultTitle : title.trim();

  /// 공유 링크 (웹의 /coast/my). [webUrl] 은 Config.webUrl 을 넘깁니다.
  String shareUrl(String webUrl) => '$webUrl${sharePath(ids, finalTitle)}';

  // ---- 고르기 ----

  void toggle(int id) => _change(ids.contains(id) ? removeStop(ids, id) : addStop(ids, id));
  void add(int id) => _change(addStop(ids, id));
  void remove(int id) => _change(removeStop(ids, id));
  void move(int index, int dir) => _change(moveStop(ids, index, dir));

  /// 가까운 순서로 정리한 뒤 얼마나 줄었는지 한 줄 (다른 고치기를 하면 지움)
  String? sortNote;

  void sortNear() {
    final next = sortNearest(places, ids);
    final before = pathKm(places, ids);
    final changed = !identical(next, ids); // _change 가 ids 를 바꾸기 전에 비교
    _change(next);
    sortNote = changed ? MyCourseText.sorted(before, pathKm(places, next)) : MyCourseText.alreadySorted;
    notifyListeners();
  }

  void clear() {
    title = '';
    timetable = defaultTimetable;
    _change([]);
  }

  void setTitle(String value) {
    title = value;
    // 이름만 바꿀 때는 다시 그릴 것이 없어서 알리지 않습니다. (입력 칸이 스스로 그림)
  }

  /// 같은 장소를 다시 누르면 고른 것을 풉니다.
  void select(int id) {
    active = active == id ? null : id;
    notifyListeners();
  }

  void _change(List<int> next) {
    final same = identical(next, ids);
    ids = next;
    message = null;
    if (!same) sortNote = null;
    if (active != null && !ids.contains(active)) active = null;
    _askRoad();
    notifyListeners();
  }

  void _askRoad() {
    final key = '${ids.join(',')}|$mode';
    if (key == _roadKey) return;
    _roadKey = key;
    _route = null;
    _roadFailed = false;
    _timer?.cancel();
    if (ids.length < 2) return;
    final asked = [...ids];
    final askedMode = mode;
    _timer = Timer(roadWait, () async {
      try {
        final route = await api.getCoastRoute(asked, mode: askedMode);
        if (isDisposed || key != _roadKey) return;
        _route = route;
      } on ApiException {
        if (isDisposed || key != _roadKey) return;
        _roadFailed = true;
      }
      notifyListeners();
    });
  }

  // ---- 저장 ----

  /// 로그인하면 저장한 목록을 불러오고, 로그아웃하면 비웁니다.
  void _onAuth() {
    final token = auth.accessToken;
    if (token == null) {
      _savedFor = null;
      saved = [];
      savedStatus = LoadStatus.idle;
      notifyListeners();
      return;
    }
    if (_savedFor == token) return;
    _savedFor = token;
    loadSaved();
  }

  Future<void> loadSaved() async {
    final token = auth.accessToken;
    if (token == null) return;
    savedStatus = LoadStatus.loading;
    notifyListeners();
    try {
      final page = await api.getMyCourses(token);
      if (isDisposed) return;
      saved = page.items;
      _savedNext = page.nextCursor;
      savedStatus = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      savedStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  /// "더 보기": 앞 묶음의 nextCursor 다음부터 받아 뒤에 붙입니다. (같은 번호는 한 번만)
  Future<void> loadMoreSaved() async {
    final token = auth.accessToken;
    final cursor = _savedNext;
    if (token == null || cursor == null || savedMoreBusy) return;
    savedMoreBusy = true;
    notifyListeners();
    try {
      final page = await api.getMyCourses(token, cursor: cursor);
      if (isDisposed) return;
      final seen = {for (final c in saved) c.id};
      saved = [...saved, for (final c in page.items) if (!seen.contains(c.id)) c];
      _savedNext = page.nextCursor;
    } on ApiException catch (e) {
      if (isDisposed) return;
      _say(e.message, error: true);
    }
    savedMoreBusy = false;
    notifyListeners();
  }

  /// 로그인 전이면 구글 로그인부터. 로그인했으면 서버에 저장하고 목록 맨 앞에 넣습니다.
  Future<void> save() async {
    if (ids.isEmpty || saving) return;
    final token = auth.accessToken;
    if (token == null) {
      await auth.signInWithGoogle();
      return;
    }
    saving = true;
    notifyListeners();
    try {
      final item = await api.saveMyCourse(token, finalTitle, ids);
      if (isDisposed) return;
      saved = [item, ...saved];
      savedStatus = LoadStatus.ready;
      _say(MyCourseText.saved, error: false);
    } on ApiException catch (e) {
      if (isDisposed) return;
      _say(e.message, error: true);
    } finally {
      if (!isDisposed) {
        saving = false;
        notifyListeners();
      }
    }
  }

  void open(MyCourse item) {
    title = item.title;
    fitKey += 1;
    _change(knownIds(places, item.placeIds));
  }

  Future<void> deleteSaved(MyCourse item) async {
    final token = auth.accessToken;
    if (token == null) return;
    try {
      await api.deleteMyCourse(token, item.id);
      if (isDisposed) return;
      saved = [for (final x in saved) if (x.id != item.id) x];
      notifyListeners();
    } on ApiException catch (e) {
      if (isDisposed) return;
      _say(e.message, error: true);
      notifyListeners();
    }
  }

  /// 공유 링크를 복사했다는 안내 (복사는 화면이 Clipboard 로 함)
  void sayCopied() {
    _say(MyCourseText.copied, error: false);
    notifyListeners();
  }

  void _say(String text, {required bool error}) {
    message = text;
    messageIsError = error;
  }

  @override
  void dispose() {
    _timer?.cancel();
    auth.removeListener(_onAuth);
    super.dispose();
  }
}
