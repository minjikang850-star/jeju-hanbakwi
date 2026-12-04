import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../auth/auth_service.dart';
import '../brand.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 찜한 곳(♥). 장소 상세의 하트와 나만의 바당길 지도가 함께 쓰도록 앱에 하나만 둡니다(AppScope.saved).
/// 웹의 hooks/useSavedPlaces 와 같은 일: 로그인하면 서버(GET /me/saved-places)에서 받아 오고,
/// 하트를 누르면 화면을 먼저 바꾼 뒤 서버에 알립니다. 실패하면 원래대로 되돌리고 [error] 에 글을 둡니다.
class SavedPlacesController extends ChangeNotifier with SafeNotifier {
  SavedPlacesController({required this.api, required this.auth}) {
    auth.addListener(_onAuth);
    _onAuth();
  }

  final ApiClient api;
  final AuthService auth;

  List<int> ids = []; // 최근에 찜한 것이 먼저
  LoadStatus status = LoadStatus.idle;
  String? error;
  String? _loadedFor; // 어느 토큰으로 받았는지 (같은 로그인으로 여러 번 부르지 않게)

  bool get loggedIn => auth.loggedIn;
  bool isSaved(int placeId) => ids.contains(placeId);

  void _onAuth() {
    final token = auth.accessToken;
    if (token == null) {
      _loadedFor = null;
      ids = [];
      status = LoadStatus.idle;
      notifyListeners();
      return;
    }
    if (_loadedFor == token) return;
    _loadedFor = token;
    load();
  }

  Future<void> load() async {
    final token = auth.accessToken;
    if (token == null) return;
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final list = await api.getSavedPlaces(token);
      if (isDisposed) return;
      ids = list;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// 로그인 전이면 구글 로그인부터. 로그인했으면 찜 ↔ 풀기.
  Future<void> toggle(int placeId) async {
    final token = auth.accessToken;
    if (token == null) {
      await auth.signInWithGoogle();
      return;
    }
    final wasSaved = isSaved(placeId);
    error = null;
    ids = wasSaved ? [for (final x in ids) if (x != placeId) x] : [placeId, ...ids];
    notifyListeners();
    try {
      if (wasSaved) {
        await api.unsavePlace(token, placeId);
      } else {
        await api.savePlace(token, placeId);
      }
    } on ApiException catch (e) {
      if (isDisposed) return;
      ids = wasSaved ? [placeId, ...ids] : [for (final x in ids) if (x != placeId) x];
      error = e.message.isEmpty ? SavedText.error : e.message;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    auth.removeListener(_onAuth);
    super.dispose();
  }
}
