import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../config.dart';
import '../controllers/course_controller.dart';
import '../controllers/load_status.dart';
import '../logic/course.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'place_detail_screen.dart';
import '../widgets/card_grid.dart';
import '../widgets/course_map.dart';
import '../widgets/course_timeline.dart';
import '../widgets/footer_note.dart';
import '../widgets/state_views.dart';
import '../widgets/travel_mode_picker.dart';
import '../logic/keep_all.dart';

/// "바당올레 추천코스". 시간·권역·동행·테마를 고르면 해안 명소 → 포구 → 맛집 일정을 만들어 줍니다. (웹의 /coast/course)
class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key});

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  late final CourseController _c = CourseController(api: AppScope.of(context).api);
  final _mapKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // 일정의 번호를 누르면 지도가 화면에 보이도록 올려 준 뒤 그 장소로 옮깁니다. (휴대폰에서는 지도가 위에 있어서)
  void _selectFromList(int index) {
    _c.select(index);
    final target = _mapKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 400), alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final wide = MediaQuery.sizeOf(context).width >= 1000;
          final choices = _Choices(c: _c);
          final result = _Result(c: _c, mapKey: _mapKey, onSelect: _selectFromList);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CenteredBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    CourseText.eyebrow,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary),
                  ),
                  const SizedBox(height: 4),
                  Text(keepAll(CourseText.title), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(keepAll(CourseText.subtitle), style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 20),
                  // 넓은 화면은 왼쪽에 고르는 곳, 오른쪽에 결과. 좁은 화면은 위아래로.
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 320, child: choices),
                        const SizedBox(width: 24),
                        Expanded(child: result),
                      ],
                    )
                  else ...[
                    choices,
                    const SizedBox(height: 24),
                    result,
                  ],
                  const FooterNote(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 고르는 곳: 얼마나 · 어디로 · 누구와 · 이런 바다
class _Choices extends StatelessWidget {
  const _Choices({required this.c});
  final CourseController c;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ChoiceGroup(
              label: CourseText.durationLabel,
              options: durations,
              display: (d) => '$d 코스',
              isSelected: (d) => c.duration == d,
              onTap: c.setDuration,
            ),
            _ChoiceGroup(label: CourseText.areaLabel, options: coastAreas, isSelected: (a) => c.area == a, onTap: c.setArea),
            _ChoiceGroup(label: CourseText.companionLabel, options: companions, isSelected: (who) => c.companion == who, onTap: c.toggleCompanion),
            TravelModePicker(mode: c.mode, onChanged: c.setMode),
            const SizedBox(height: 16),
            // 취향 → 그 아래 자세한 해시태그. 해시태그가 너무 많아서 큰 취향부터 묻고, 둘 다 여러 개 고를 수 있습니다. (웹과 같음)
            _TastePicker(c: c),
          ],
        ),
      ),
    );
  }
}

/// 취향 칸(2열) → 고른 취향마다 해시태그 칩 묶음 → "취향 모두 풀기"
class _TastePicker extends StatelessWidget {
  const _TastePicker({required this.c});
  final CourseController c;

  @override
  Widget build(BuildContext context) {
    final groups = c.groups;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(CourseText.tasteLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        CardGrid(
          columns: 2,
          gap: 8,
          children: [
            for (final g in groups) _TasteButton(group: g, on: c.chosenTastes.contains(g.key), onTap: () => c.toggleTaste(g.key)),
          ],
        ),
        const SizedBox(height: 10),
        if (c.chosenTastes.isEmpty)
          Text(keepAll(CourseText.tasteHint), style: const TextStyle(fontSize: 12, color: AppColors.muted))
        else ...[
          for (final g in groups.where((g) => c.chosenTastes.contains(g.key)))
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(AppRadius.card)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CourseText.tagLabel(g.label),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final t in g.tags) ChoiceChip(label: Text('#$t'), selected: c.picked.contains(t), onSelected: (_) => c.toggleTag(t))],
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: c.clearTastes, child: const Text(CourseText.clearTastes)),
          ),
        ],
      ],
    );
  }
}

class _TasteButton extends StatelessWidget {
  const _TasteButton({required this.group, required this.on, required this.onTap});
  final TasteGroup group;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: on ? AppColors.primary : AppColors.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.label,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.ink),
                ),
                Text(keepAll(group.hint), style: TextStyle(fontSize: 12, color: on ? Colors.white70 : AppColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({required this.label, required this.options, required this.isSelected, required this.onTap, this.display});
  final String label;
  final List<String> options;
  final bool Function(String) isSelected;
  final ValueChanged<String> onTap;
  final String Function(String)? display;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final o in options) ChoiceChip(label: Text(display?.call(o) ?? o), selected: isSelected(o), onSelected: (_) => onTap(o))],
          ),
        ],
      ),
    );
  }
}

/// 결과: 불러오는 중 · 오류 · 코스 없음 · 코스(합계 → 지도 → 일정)
class _Result extends StatelessWidget {
  const _Result({required this.c, required this.mapKey, required this.onSelect});
  final CourseController c;
  final GlobalKey mapKey;
  final ValueChanged<int> onSelect;

  // 앱에는 공유 창 패키지를 더하지 않고, 웹 주소를 복사해 메신저에 붙여 넣게 합니다. (나만의 바당길 공유와 같음)
  Future<void> _share(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(text: c.shareUrl(Config.webUrl)));
    messenger?.showSnackBar(SnackBar(content: Text(keepAll(CourseText.copied))));
  }

  @override
  Widget build(BuildContext context) {
    if (c.status == LoadStatus.loading) {
      return const SizedBox(height: 200, child: LoadingView(message: CoastText.loading));
    }
    if (c.status == LoadStatus.error) return ErrorView(message: CoastText.error, onRetry: c.load);

    final course = c.course;
    final stops = course.stops;
    final notice = Padding(
      padding: EdgeInsets.only(top: 12),
      child: Text(keepAll(CourseText.notice), style: TextStyle(fontSize: 12, color: AppColors.muted)),
    );
    if (stops.isEmpty) {
      return Column(
        children: [
          const EmptyView(message: CourseText.empty, icon: Icons.route_outlined),
          notice,
        ],
      );
    }

    final summary = c.summary;
    final wide = MediaQuery.sizeOf(context).width >= 768;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keepAll('${c.area} ${c.duration} 코스${c.companion != null ? ' · ${c.companion}' : ''}'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                if (c.tasteLine.isNotEmpty)
                  Text(
                    keepAll(c.tasteLine),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                Text(keepAll(CourseText.orderNote), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(onPressed: () => _share(context), icon: const Icon(Icons.share, size: 18), label: const Text(CourseText.share)),
                FilledButton.icon(onPressed: c.reshuffle, icon: const Icon(Icons.refresh, size: 18), label: const Text(CourseText.reshuffle)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 한눈에 보는 합계
        Card(
          child: IntrinsicHeight(
            child: Row(
              children: [
                _Stat(icon: Icons.schedule, label: '일정', value: '${stops.first.time} ~ ${course.endTime}'),
                const VerticalDivider(width: 1, color: AppColors.line),
                _Stat(icon: Icons.place_outlined, label: '들르는 곳', value: '${stops.length}곳'),
                const VerticalDivider(width: 1, color: AppColors.line),
                _Stat(
                  icon: modeIcon(c.mode),
                  label: '${TravelText.move[c.mode]} 이동 (${course.isRoad ? '도로' : '직선 어림'})',
                  value: '${formatDuration(summary.driveMinutes)} · ${formatKm(summary.driveKm)}km',
                ),
              ],
            ),
          ),
        ),
        if (c.companion != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Text(keepAll(CourseText.companionHints[c.companion] ?? ''), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 12),
        ClipRRect(
          key: mapKey,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: SizedBox(
            height: wide ? 380 : 280,
            child: CourseMap(stops: stops, legs: summary.legs, roadPath: c.roadPath, active: c.active, onSelect: c.select),
          ),
        ),
        const SizedBox(height: 8),
        // 거리·시간이 무엇을 기준으로 했는지 늘 밝힙니다.
        _RoadNote(status: c.roadStatus, mode: c.mode),
        const SizedBox(height: 12),
        CourseTimeline(
          stops: stops,
          legs: summary.legs,
          road: course.isRoad,
          mode: c.mode,
          active: c.active,
          onSelect: onSelect,
          // 카드를 누르면 장소 정보로 (웹의 /coast/번호 와 같음)
          onOpen: (i) => PlaceDetailScreen.open(context, place: stops[i].place, all: c.places),
        ),
        notice,
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: AppColors.muted),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoadNote extends StatelessWidget {
  const _RoadNote({required this.status, required this.mode});
  final LoadStatus status;
  final String mode;

  @override
  Widget build(BuildContext context) {
    var text = switch (status) {
      LoadStatus.idle => '',
      LoadStatus.loading => CourseText.roadLoading,
      LoadStatus.ready => CourseText.roadReady,
      LoadStatus.error => CourseText.roadError,
    };
    if (text.isEmpty) return const SizedBox.shrink();
    text = '$text ${TravelText.note[mode]}';
    final error = status == LoadStatus.error;
    return Text(
      keepAll(text),
      style: TextStyle(fontSize: 12, color: error ? AppColors.secondary : AppColors.muted, fontWeight: error ? FontWeight.w700 : FontWeight.w400),
    );
  }
}
