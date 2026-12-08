import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'auth/ai_key_store.dart';
import 'auth/auth_service.dart';
import 'controllers/consent_controller.dart';
import 'controllers/saved_places_controller.dart';

/// 하단 탭 이동을 맡는 작은 컨트롤러. (0 = 바다 둘러보기, 1 = 바당올레 추천코스, 2 = 나만의 바당길 만들기, 3 = 바당 도우미)
class ShellController extends ChangeNotifier {
  static const coastTab = 0;
  static const courseTab = 1;
  static const myCourseTab = 2;
  static const chatTab = 3;

  int tab = coastTab;

  /// 장소 상세의 "나만의 바당길에 추가하기" 가 넘긴 장소. 나만의 바당길 화면이 받아서 코스에 넣고 비웁니다.
  int? pendingPlace;

  void goTab(int index) {
    tab = index;
    notifyListeners();
  }

  /// 나만의 바당길 만들기 탭으로 가서 그 장소를 코스에 넣습니다. (웹의 /coast/my?add=번호)
  void goMyCourse(int placeId) {
    pendingPlace = placeId;
    goTab(myCourseTab);
  }

  /// 받아 갈 장소를 꺼내고 비웁니다.
  int? takePendingPlace() {
    final id = pendingPlace;
    pendingPlace = null;
    return id;
  }
}

/// 화면 어디서든 api · 탭 컨트롤러 · 로그인 · 내 키를 꺼내 쓰게 해 주는 통로.
/// (provider 같은 패키지 없이 Flutter 기본 InheritedWidget 만 씁니다.)
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.api,
    required this.shell,
    required this.auth,
    required this.aiKey,
    required this.saved,
    required this.consent,
    required super.child,
  });

  final ApiClient api;
  final ShellController shell;
  final AuthService auth; // 로그인 (바당 도우미)
  final AiKeyStore aiKey; // 이 기기에 보관한 내 Gemini 키 (바당 도우미)
  final SavedPlacesController saved; // 찜한 곳(♥) — 장소 상세와 나만의 바당길이 함께 씀
  final ConsentController consent; // 개인정보 동의 — 계정 삭제 화면이 이 기기의 동의 기록을 지울 때 씀

  /// 안의 객체가 바뀌지 않으므로 "다시 그려 달라" 는 등록 없이 꺼내기만 합니다. (그래서 initState 에서도 쓸 수 있음)
  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없어요.');
    return scope!;
  }

  // 안에 든 객체들은 바뀌지 않으므로 다시 그릴 필요가 없습니다. (상태 변화는 각 객체가 알림)
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
