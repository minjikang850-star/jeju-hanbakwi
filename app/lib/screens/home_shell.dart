import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../theme.dart';
import 'chat_screen.dart';
import 'coast_screen.dart';
import 'course_screen.dart';

/// 탭 3개를 담는 틀. 좁은 화면은 하단 탭, 넓은 화면(웹)은 왼쪽 메뉴. (웹의 Header 와 같은 세 메뉴)
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _tabs = [
    (icon: Icons.waves_outlined, selected: Icons.waves, label: CoastText.menu),
    (icon: Icons.route_outlined, selected: Icons.route, label: CourseText.menu),
    (icon: Icons.chat_bubble_outline, selected: Icons.chat_bubble, label: ChatText.menu),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    return ListenableBuilder(
      listenable: shell,
      builder: (context, _) {
        // IndexedStack: 탭을 바꿔도 각 화면이 상태(고른 조건, 스크롤 위치)를 유지합니다.
        final body = IndexedStack(index: shell.tab, children: const [CoastScreen(), CourseScreen(), ChatScreen()]);
        final wide = MediaQuery.sizeOf(context).width >= 768;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: shell.tab,
                  onDestinationSelected: shell.goTab,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.surface,
                  leading: const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: BrandLogo()),
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: Text(t.label)),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppColors.line),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.tab,
            onDestinationSelected: shell.goTab,
            destinations: [
              for (final t in _tabs) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.label),
            ],
          ),
        );
      },
    );
  }
}

/// 로고: 바당길(올레)을 걷는 사람 + 서비스 이름. (웹은 발자국 아이콘)
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.primary,
          child: Icon(Icons.directions_walk, size: 18, color: Colors.white),
        ),
        SizedBox(width: 6),
        Text(Brand.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ],
    );
  }
}
