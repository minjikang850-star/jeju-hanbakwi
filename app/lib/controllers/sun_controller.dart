import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/sun_times.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 오늘 제주 일출·일몰(한국천문연구원 공식 값)을 서버에서 받아 옵니다. 웹의 hooks/useSunTimes 와 같습니다.
/// 서버에 인증키가 없거나 공식 서비스가 답하지 않으면 status 가 error — 화면은 공식 사이트 링크로 안내합니다.
/// 시각을 지어내지 않습니다.
class SunController extends ChangeNotifier with SafeNotifier {
  SunController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.idle;
  SunTimes? times;

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final loaded = await api.getSunTimes();
      if (isDisposed) return;
      times = loaded;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
