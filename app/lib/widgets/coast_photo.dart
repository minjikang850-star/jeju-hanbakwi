import 'package:flutter/material.dart';

import '../models/coast_place.dart';
import '../theme.dart';

/// 종류마다의 아이콘과 대체 그림 색. 색은 theme.dart 의 토큰만 씁니다. (웹의 CoastCard 의 LOOK 과 같음)
class KindLook {
  final IconData icon;
  final List<Color> colors;
  const KindLook(this.icon, this.colors);

  static KindLook of(String kind) => switch (kind) {
        '해변' => const KindLook(Icons.waves, [AppColors.primary, AppColors.seaglass]),
        '해안 명소' => KindLook(Icons.landscape, [AppColors.jejustone, AppColors.ink.withValues(alpha: 0.7)]),
        '포구' => const KindLook(Icons.anchor, [AppColors.ink, AppColors.primary]),
        _ => KindLook(Icons.restaurant, [AppColors.secondary, AppColors.jejustone.withValues(alpha: 0.7)]), // 맛집
      };
}

/// 장소 사진. 사진이 없거나 불러오기에 실패하면 종류별 색과 아이콘(대체 그림)을 보여 줍니다.
class CoastPhoto extends StatelessWidget {
  const CoastPhoto({super.key, required this.place, this.iconSize = 44, this.alignment = Alignment.center});
  final CoastPlace place;
  final double iconSize;

  /// 칸보다 사진이 클 때 어느 쪽을 남길지 (예: 납작한 칸의 바다 사진은 아래쪽)
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final look = KindLook.of(place.kind);
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: look.colors),
      ),
      child: Center(child: Icon(look.icon, size: iconSize, color: Colors.white.withValues(alpha: 0.8))),
    );
    final image = place.image;
    if (image == null) return fallback;
    return Image.network(
      image.src,
      fit: BoxFit.cover,
      alignment: alignment,
      // 한국관광공사 사진 서버는 CORS 허용을 보내지 않아, 웹 빌드에서는 <img> 로 대신 그립니다. (휴대폰 앱에는 영향 없음)
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      // 사진을 받아 오는 동안에도 대체 그림을 깔아 두면 빈 칸이 보이지 않습니다.
      loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      errorBuilder: (context, error, stack) => fallback,
    );
  }
}

/// 사진 위 작은 출처 글자 "사진: 지은이 · 라이선스". 사진이 없으면 아무것도 그리지 않습니다.
class PhotoCredit extends StatelessWidget {
  const PhotoCredit({super.key, required this.place, this.prefix = '사진: '});
  final CoastPlace place;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final image = place.image;
    if (image == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: AppColors.ink.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(4)),
      child: Text(
        '$prefix${image.credit}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10, color: Colors.white),
      ),
    );
  }
}
