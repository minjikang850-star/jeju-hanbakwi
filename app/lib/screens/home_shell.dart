import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../theme.dart';
import '../widgets/island_mark.dart';
import 'chat_screen.dart';
import 'coast_screen.dart';
import 'course_screen.dart';
import 'my_course_screen.dart';

/// 탭 4개를 담는 틀. 좁은 화면은 하단 탭(짧은 이름), 넓은 화면(웹)은 왼쪽 메뉴. (웹의 Header 와 같은 네 메뉴)
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _tabs = [
    (icon: Icons.waves_outlined, selected: Icons.waves, label: CoastText.menu, short: CoastText.menu),
    (icon: Icons.route_outlined, selected: Icons.route, label: CourseText.menu, short: CourseText.short),
    (icon: Icons.add_location_alt_outlined, selected: Icons.add_location_alt, label: MyCourseText.menu, short: MyCourseText.short),
    (icon: Icons.chat_bubble_outline, selected: Icons.chat_bubble, label: ChatText.menu, short: ChatText.menu),
  ];

  @override
  Widget build(BuildContext context) {
    final shell = AppScope.of(context).shell;
    return ListenableBuilder(
      listenable: shell,
      builder: (context, _) {
        // IndexedStack: 탭을 바꿔도 각 화면이 상태(고른 조건, 스크롤 위치)를 유지합니다.
        final body = IndexedStack(index: shell.tab, children: const [CoastScreen(), CourseScreen(), MyCourseScreen(), ChatScreen()]);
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
              for (final t in _tabs)
                NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selected), label: t.short, tooltip: t.label),
            ],
          ),
        );
      },
    );
  }
}

/// 로고: 제주 섬 + 한라산 + 바닷길 그림(widgets/island_mark.dart), 옆에 이름과 한 줄 소개. (웹 components/BrandLogo.tsx 와 같은 모양)
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IslandMark(width: 52),
        SizedBox(width: 8),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Brand.name, style: TextStyle(fontSize: 18, height: 1.15, fontWeight: FontWeight.w800, color: AppColors.ink)),
            Text(Brand.tagline, style: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w500, color: AppColors.muted)),
          ],
        ),
      ],
    );
  }
}

