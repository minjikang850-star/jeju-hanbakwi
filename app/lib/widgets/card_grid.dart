import 'package:flutter/widgets.dart';

/// 카드 바둑판. 한 줄의 카드는 가장 긴 카드에 맞춰 모두 같은 높이, 칸 폭과 간격도 모두 같게 둡니다.
/// (Wrap 은 카드마다 글 길이에 따라 높이가 달라 줄이 들쭉날쭉해 보였습니다)
/// 마지막 줄이 덜 차도 빈 칸을 두어 카드 폭이 다른 줄과 같습니다.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.columns, required this.gap, required this.children});
  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var i = start; i < start + columns; i++) {
        if (i > start) cells.add(SizedBox(width: gap));
        cells.add(Expanded(child: i < children.length ? children[i] : const SizedBox.shrink()));
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      // IntrinsicHeight: 줄에서 가장 긴 카드의 높이를 재어 나머지 카드도 그 높이로 늘립니다.
      rows.add(IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}
