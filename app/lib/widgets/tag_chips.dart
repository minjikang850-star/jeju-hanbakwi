import 'package:flutter/material.dart';

import '../theme.dart';

/// 해시태그 칩 줄 (가로로 넘김). 메인 "제주 바다 모아 보기" 와 추천코스가 함께 씁니다. (웹의 ChipRow)
/// 손가락이나 마우스로 끌어 넘기고, 양 끝의 ◀ ▶ 버튼으로도 넘깁니다. 같은 칩을 다시 누르면 풉니다.
class TagChips extends StatefulWidget {
  const TagChips({super.key, required this.tags, required this.selected, required this.onToggle});
  final List<String> tags;
  final String? selected;
  final ValueChanged<String> onToggle;

  @override
  State<TagChips> createState() => _TagChipsState();
}

class _TagChipsState extends State<TagChips> {
  final _scroll = ScrollController();
  bool _atStart = true;
  bool _atEnd = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_update);
    // 처음 그린 뒤에야 줄 길이를 알 수 있어서, 그때 ▶ 를 보일지 정합니다.
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  void _update() {
    if (!mounted || !_scroll.hasClients) return;
    final pos = _scroll.position;
    final start = pos.pixels <= 4;
    final end = pos.pixels >= pos.maxScrollExtent - 4;
    if (start != _atStart || end != _atEnd) {
      setState(() {
        _atStart = start;
        _atEnd = end;
      });
    }
  }

  // 보이는 폭의 80% 만큼 넘깁니다.
  void _move(int dir) {
    final pos = _scroll.position;
    final to = (pos.pixels + dir * pos.viewportDimension * 0.8).clamp(0.0, pos.maxScrollExtent);
    _scroll.animateTo(to, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      // 화면 폭이 바뀌어도 버튼을 다시 맞춥니다.
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _update());
        return false;
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in widget.tags)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(label: Text('#$t'), selected: widget.selected == t, onSelected: (_) => widget.onToggle(t)),
                  ),
              ],
            ),
          ),
          if (!_atStart) Positioned(left: 0, child: _Arrow(icon: Icons.chevron_left, tooltip: '앞으로', onTap: () => _move(-1))),
          if (!_atEnd) Positioned(right: 0, child: _Arrow(icon: Icons.chevron_right, tooltip: '더 보기', onTap: () => _move(1))),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
      elevation: 2,
      child: IconButton(
        tooltip: '해시태그 $tooltip',
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
