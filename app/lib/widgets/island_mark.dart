import 'package:flutter/widgets.dart';

import '../theme.dart';

/// 바당올레 로고 그림: 제주 섬 모양 가운데에 흰 한라산, 그 아래로 바다빛 바닷길.
/// 섬은 실제 해안선의 주요 지점(고산 · 애월 · 제주시 · 성산 · 서귀포 …)을 이은 곡선이고, 웹 components/BrandLogo.tsx 와 같은 좌표입니다.
/// 그림 파일이나 패키지 없이 그려서 어느 크기에서도 또렷합니다.
class IslandMark extends StatelessWidget {
  const IslandMark({super.key, this.width = 52});
  final double width;

  @override
  Widget build(BuildContext context) {
    // 웹 SVG 의 viewBox(-3 -3 106 64) 와 같은 비율
    return SizedBox(width: width, height: width * 64 / 106, child: const CustomPaint(painter: _IslandPainter()));
  }
}

class _IslandPainter extends CustomPainter {
  const _IslandPainter();

  // 해안선: 시작점 다음, 곡선마다 (조절점1, 조절점2, 끝점)
  static const _start = Offset(2.4, 40.3);
  static const _curves = [
    [Offset(2.8, 36.7), Offset(8.8, 31.0), Offset(12, 27.4)],
    [Offset(15.2, 23.8), Offset(17.4, 21.3), Offset(21.6, 18.7)],
    [Offset(25.8, 16.1), Offset(33.2, 13.2), Offset(37.2, 11.5)],
    [Offset(41.2, 9.8), Offset(41.6, 9.8), Offset(45.6, 8.6)],
    [Offset(49.6, 7.4), Offset(56.6, 5.2), Offset(61.2, 4.3)],
    [Offset(65.8, 3.4), Offset(69.0, 2.2), Offset(73.2, 2.9)],
    [Offset(77.4, 3.6), Offset(83.0, 6.7), Offset(86.4, 8.6)],
    [Offset(89.8, 10.5), Offset(91.8, 12.9), Offset(93.6, 14.4)],
    [Offset(95.4, 15.9), Offset(97.0, 16.3), Offset(97.2, 17.3)],
    [Offset(97.4, 18.3), Offset(95.8, 19.5), Offset(94.8, 20.2)],
    [Offset(93.8, 20.9), Offset(93.0, 19.0), Offset(91.2, 21.6)],
    [Offset(89.4, 24.2), Offset(87.6, 32.4), Offset(84, 36)],
    [Offset(80.4, 39.6), Offset(75.2, 41.0), Offset(69.6, 43.2)],
    [Offset(64.0, 45.4), Offset(56.4, 48.0), Offset(50.4, 49)],
    [Offset(44.4, 50.0), Offset(38.8, 48.0), Offset(33.6, 49)],
    [Offset(28.4, 50.0), Offset(23.2, 54.7), Offset(19.2, 54.7)],
    [Offset(15.2, 54.7), Offset(12.4, 51.4), Offset(9.6, 49)],
    [Offset(6.8, 46.6), Offset(2.0, 43.9), Offset(2.4, 40.3)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 106);
    canvas.translate(3, 3);

    final island = Path()..moveTo(_start.dx, _start.dy);
    for (final c in _curves) {
      island.cubicTo(c[0].dx, c[0].dy, c[1].dx, c[1].dy, c[2].dx, c[2].dy);
    }
    canvas.drawPath(island..close(), Paint()..color = AppColors.primary);

    // 바닷길: 섬 아래쪽을 가로지르는 물결 한 줄
    final road = Path()
      ..moveTo(28, 36)
      ..cubicTo(36, 26, 44, 34, 52, 30)
      ..cubicTo(60, 26, 66, 22, 72, 28);
    canvas.drawPath(
      road,
      Paint()
        ..color = AppColors.seaglass
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );

    // 한라산: 가운데 흰 산
    final peak = Path()
      ..moveTo(42.5, 30)
      ..lineTo(46.8, 23)
      ..lineTo(51.1, 30)
      ..close();
    canvas.drawPath(peak, Paint()..color = AppColors.surface);
  }

  @override
  bool shouldRepaint(_IslandPainter oldDelegate) => false;
}
