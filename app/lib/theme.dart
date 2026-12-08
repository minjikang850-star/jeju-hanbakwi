import 'package:flutter/material.dart';

/// 디자인 토큰(docs/design.md). 이 값 몇 개만 바꾸면 브랜드 색이 통째로 바뀝니다.
class AppColors {
  // 바당올레 색: deep ocean · sea glass · sand beige · warm ivory · jeju stone · forest green (웹 globals.css 와 같은 값)
  static const primary = Color(0xFF164B55); // deep ocean: 주요 버튼, 선택된 칩, 구경할 곳 핀, 코스 선
  static const primaryDark = Color(0xFF0F3A42); // 더 깊은 바다: 버튼 눌림
  static const secondary = Color(0xFF9A6342); // jeju stone 을 한 단계 진하게: 링크·태그 글자, 식사 핀
  static const jejustone = Color(0xFFB77B55); // jeju stone: 일출·일몰, 주의 같은 따뜻한 강조 바탕
  static const seaglass = Color(0xFF83BFC0); // sea glass: 해변·바다 느낌의 옅은 강조
  static const ink = Color(0xFF34433C); // forest green: 본문 글자, 어두운 바탕
  static const muted = Color(0xFF63706A); // 보조 글자
  static const line = Color(0xFFE8E3D7); // sand beige: 테두리
  static const sand = Color(0xFFF7F5EF); // warm ivory: 페이지 바탕
  static const surface = Color(0xFFFFFFFF); // 카드 바탕
  static const heart = Color(0xFFE11D48); // 찜(♥): 지도 · 버튼에서 한눈에 보이는 진한 빨강

  /// 나만의 바당길 지도의 점 색 — 장소 종류(logic/map_category.dart)마다 하나. 하트 빨강과 겹치지 않게 골랐습니다.
  static const category = {
    'water': Color(0xFF1E88C8), // 물놀이
    'boat': Color(0xFF6A4FC0), // 배 타기
    'cliff': Color(0xFF2E8B57), // 해안 절경
    'port': primary, // 포구·이야기
    'food': secondary, // 맛집
    'cafe': Color(0xFFD08A12), // 카페
  };
}

class AppRadius {
  static const double card = 16;
  static const double pill = 999;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    outline: AppColors.line,
  );
  const pill = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.sand,
    // 글꼴은 앱에 함께 넣은 Pretendard 를 씁니다. (pubspec.yaml 의 fonts)
    fontFamily: 'Pretendard',
    // textTheme 은 따로 주지 않습니다. (기본 글자색은 위 colorScheme 의 onSurface 에서 옵니다)
    // Typography.xxx 를 넣으면 그 안의 Roboto 글꼴이 fontFamily 를 덮어써 한글 너비가 틀어집니다.
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sand,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        backgroundColor: WidgetStateProperty.resolveWith(
          // 눌 수 없는 버튼은 웹(disabled:opacity-50)처럼 흐리게 — 동의 창처럼 "아직 못 누름" 이 보여야 해서
          (s) => s.contains(WidgetState.disabled)
              ? AppColors.primary.withValues(alpha: 0.5)
              : s.contains(WidgetState.pressed)
                  ? AppColors.primaryDark
                  : AppColors.primary,
        ),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? Colors.white70 : Colors.white),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(pill),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      // 칩 글자 스타일에는 글꼴과 크기를 꼭 함께 적습니다.
      // 색만 적으면 칩이 기본 글꼴로 너비를 재서, 웹 실행에서 한글이 잘려 보입니다.
      labelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: AppColors.ink),
      secondaryLabelStyle: const TextStyle(fontFamily: 'Pretendard', fontSize: 14, color: Colors.white),
      checkmarkColor: Colors.white,
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.15),
    ),
  );
}
