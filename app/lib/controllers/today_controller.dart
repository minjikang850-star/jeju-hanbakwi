import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/today_pick.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 오늘의 바당 추천을 서버(GET /coast/today)에서 받아 옵니다. 웹의 hooks/useTodayPick 과 같습니다.
/// 서버가 꺼져 있으면 status 가 error — 화면은 이 칸만 "다시 시도"로 바뀌고 메인의 나머지는 그대로입니다.
class TodayController extends ChangeNotifier with SafeNotifier {
  TodayController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.idle;
  TodayPick? pick;

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final loaded = await api.getTodayPick();
      if (isDisposed) return;
      pick = loaded;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
