import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/travel_info.dart';
import 'load_status.dart';
import 'safe_notifier.dart';

/// 장소 상세의 운영시간·쉬는 날·주차 … 를 서버(GET /coast/{id}/info)에서 받아 옵니다. 웹의 hooks/useTravelInfo 와 같습니다.
/// 서버가 꺼져 있거나 공식 서비스가 답하지 않으면 status 가 error — 화면은 기본 정보만 보여 주고 죽지 않습니다.
class PlaceInfoController extends ChangeNotifier with SafeNotifier {
  PlaceInfoController({required this.api});

  final ApiClient api;

  LoadStatus status = LoadStatus.idle;
  TravelInfo? info;

  Future<void> load(int placeId) async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      final loaded = await api.getPlaceInfo(placeId);
      if (isDisposed) return;
      info = loaded;
      status = LoadStatus.ready;
    } on ApiException {
      if (isDisposed) return;
      status = LoadStatus.error;
    }
    notifyListeners();
  }
}
