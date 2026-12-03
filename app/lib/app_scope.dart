import 'package:flutter/material.dart';

import 'api/api_client.dart';

/// 하단 탭 이동을 맡는 작은 컨트롤러. (0 = 바다 둘러보기, 1 = 나만의 코스 만들기, 2 = 바당 도우미)
class ShellController extends ChangeNotifier {
  static const coastTab = 0;
  static const courseTab = 1;
  static const chatTab = 2;

  int tab = coastTab;

  void goTab(int index) {
    tab = index;
    notifyListeners();
  }
}

/// 화면 어디서든 api 와 탭 컨트롤러를 꺼내 쓰게 해 주는 통로.
/// (provider 같은 패키지 없이 Flutter 기본 InheritedWidget 만 씁니다.)
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.api, required this.shell, required super.child});

  final ApiClient api;
  final ShellController shell;

  /// 안의 객체가 바뀌지 않으므로 "다시 그려 달라" 는 등록 없이 꺼내기만 합니다. (그래서 initState 에서도 쓸 수 있음)
  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope 가 위젯 트리에 없어요.');
    return scope!;
  }

  // 안에 든 객체들은 바뀌지 않으므로 다시 그릴 필요가 없습니다.
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
