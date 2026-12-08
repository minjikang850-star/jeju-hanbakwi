import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/sea_state.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 지금 제주 바다(파도 · 수온 · 물때)를 서버에서 받아 옵니다. 웹의 hooks/useSeaState 와 같습니다.
/// 못 받으면 status 가 error — 화면은 바다 칸을 숨깁니다. (값을 지어내지 않음)
class SeaController extends ChangeNotifier with SafeNotifier {
  SeaController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.idle;
  SeaState? sea;

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final loaded = await api.getSeaState();
      if (isDisposed) return;
      sea = loaded;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
