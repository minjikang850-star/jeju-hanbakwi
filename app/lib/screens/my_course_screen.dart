import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../config.dart';
import '../controllers/load_status.dart';
import '../controllers/my_course_controller.dart';
import '../controllers/saved_places_controller.dart';
import '../logic/coast_filter.dart';
import '../logic/course.dart';
import '../logic/map_category.dart';
import '../logic/my_course.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import '../widgets/coast_photo.dart';
import '../widgets/external_link.dart';
import '../widgets/footer_note.dart';
import '../widgets/map_parts.dart';
import '../widgets/my_course_map.dart';
import '../widgets/state_views.dart';
import '../widgets/travel_mode_picker.dart';
import 'place_detail_screen.dart';
import '../logic/keep_all.dart';

/// "나만의 바당길 만들기" (웹의 /coast/my). 지도·검색에서 가고 싶은 곳을 골라 코스에 넣고, 순서를 바꾸고,
/// 이동거리·예상 소요시간을 보고, 저장(로그인)하거나 공유 링크를 복사합니다.
class MyCourseScreen extends StatefulWidget {
  const MyCourseScreen({super.key});

  @override
  State<MyCourseScreen> createState() => _MyCourseScreenState();
}

class _MyCourseScreenState extends State<MyCourseScreen> {
  late final MyCourseController _c = MyCourseController(api: AppScope.of(context).api, auth: AppScope.of(context).auth);
  final _query = TextEditingController();
  final _title = TextEditingController();
  final _mapKey = GlobalKey();

  late final ShellController _shell = AppScope.of(context).shell;
  late final SavedPlacesController _saved = AppScope.of(context).saved;

  @override
  void initState() {
    super.initState();
    _c.load();
    _shell.addListener(_takePending);
    _takePending();
  }

  // 장소 상세의 "나만의 바당길에 추가하기" 로 넘어온 장소를 만들던 코스에 더하고 지도에서 보여 줍니다.
  void _takePending() {
    final id = _shell.takePendingPlace();
    if (id == null) return;
    _c.add(id);
    if (_c.active != id) _c.select(id);
  }

  @override
  void dispose() {
    _shell.removeListener(_takePending);
    _c.dispose();
    _query.dispose();
    _title.dispose();
    super.dispose();
  }

  // 목록에서 장소를 누르면 지도가 보이게 올린 뒤 그곳으로 옮깁니다.
  void _selectFromList(int id) {
    _c.select(id);
    final target = _mapKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 400), alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    }
  }

  Future<void> _share() async {
    await Clipboard.setData(ClipboardData(text: _c.shareUrl(Config.webUrl)));
    _c.sayCopied();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([_c, _saved]),
        builder: (context, _) {
          // 저장한 코스를 열거나 비우면 이름 칸도 맞춥니다. (입력 중에는 같은 값이라 그대로)
          if (_title.text != _c.title) _title.text = _c.title;
          final wide = MediaQuery.sizeOf(context).width >= 1000;
          final Widget body;
          if (_c.status == LoadStatus.loading) {
            body = const SizedBox(height: 200, child: LoadingView(message: CoastText.loading));
          } else if (_c.status == LoadStatus.error) {
            body = ErrorView(message: CoastText.error, onRetry: _c.load);
          } else {
            final picker = _Picker(c: _c, saved: _saved, query: _query, mapKey: _mapKey, onChanged: () => setState(() {}));
            final mine = _Mine(c: _c, title: _title, onSelect: _selectFromList, onShare: _share);
            body = wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Expanded(child: picker), const SizedBox(width: 24), SizedBox(width: 400, child: mine)],
                  )
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [picker, const SizedBox(height: 24), mine]);
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CenteredBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(MyCourseText.eyebrow, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary)),
                  const SizedBox(height: 4),
                  Text(keepAll(MyCourseText.title), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(keepAll(MyCourseText.subtitle), style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 20),
                  body,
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

/// 고르는 곳: 지도 → 지도에서 누른 장소 카드 → 장소 찾기
class _Picker extends StatelessWidget {
  const _Picker({required this.c, required this.saved, required this.query, required this.mapKey, required this.onChanged});
  final MyCourseController c;
  final SavedPlacesController saved;
  final TextEditingController query;
  final GlobalKey mapKey;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final course = c.course;
    final tapped = c.places.where((p) => p.id == c.active).firstOrNull;
    final results = searchPlaces(c.places, query.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          key: mapKey,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: SizedBox(
            height: wide ? 420 : 300,
            child: MyCourseMap(
              places: c.places,
              stops: course.stops,
              roadPath: c.roadPath,
              active: c.active,
              fitKey: c.fitKey,
              onTap: c.select,
              savedIds: saved.ids,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const MapLegend(),
        const SizedBox(height: 4),
        Text(keepAll(MyCourseText.mapHint), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        if (tapped != null) ...[const SizedBox(height: 8), _TappedCard(c: c, saved: saved, place: tapped)],
        const SizedBox(height: 12),
        _SavedPlaces(c: c, saved: saved),
        const SizedBox(height: 16),
        const Text(MyCourseText.searchLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(
          controller: query,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(hintText: MyCourseText.searchPlaceholder, prefixIcon: Icon(Icons.search)),
        ),
        if (query.text.trim().isNotEmpty)
          if (results.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Text(keepAll(MyCourseText.noResult), style: TextStyle(color: AppColors.muted)),
            )
          else
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  for (final p in results) _ResultRow(c: c, place: p),
                ],
              ),
            ),
        if (c.full)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(keepAll(MyCourseText.full), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
          ),
      ],
    );
  }
}

/// 찜한 곳(♥): 지도에 하트로 보이고, 여기서 바로 코스에 넣을 수 있습니다. (웹의 SavedPlaces)
class _SavedPlaces extends StatelessWidget {
  const _SavedPlaces({required this.c, required this.saved});
  final MyCourseController c;
  final SavedPlacesController saved;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    if (!saved.loggedIn) return Text(keepAll(SavedText.loginHint), style: small);
    final byId = {for (final p in c.places) p.id: p};
    final list = [for (final id in saved.ids) if (byId[id] != null) byId[id]!];
    final Widget body = switch (saved.status) {
      LoadStatus.loading || LoadStatus.idle => Text(keepAll(SavedText.loading), style: small),
      LoadStatus.error => Text(keepAll(SavedText.loadError), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
      LoadStatus.ready when list.isEmpty => Text(keepAll(SavedText.empty), style: small),
      LoadStatus.ready => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final p in list)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: c.ids.contains(p.id)
                      ? InputChip(
                          avatar: const Icon(Icons.check, size: 16),
                          label: Text(p.title),
                          selected: true,
                          onPressed: () => c.select(p.id),
                          tooltip: '${p.title} ${MyCourseText.added}',
                        )
                      : InputChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(p.title),
                          onPressed: c.full ? null : () => c.add(p.id),
                          tooltip: '${p.title} ${MyCourseText.add}',
                        ),
                ),
            ],
          ),
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('♥ ${SavedText.heading}${list.isEmpty ? '' : '  ${list.length}곳'}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        body,
        if (list.isNotEmpty) ...[const SizedBox(height: 4), Text(keepAll(SavedText.mapLegend), style: small)],
      ],
    );
  }
}

/// 넣기 버튼: 이미 있으면 "코스에 있음"(누를 수 없음), 꽉 찼으면 누를 수 없음.
Widget _addButton(MyCourseController c, CoastPlace place) {
  final picked = c.ids.contains(place.id);
  return FilledButton.icon(
    onPressed: picked || c.full ? null : () => c.add(place.id),
    icon: Icon(picked ? Icons.check : Icons.add, size: 16),
    label: Text(picked ? MyCourseText.added : MyCourseText.add),
    style: FilledButton.styleFrom(visualDensity: VisualDensity.compact, textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
  );
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.c, required this.place});
  final MyCourseController c;
  final CoastPlace place;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      onTap: () => c.select(place.id),
      title: Text(place.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${place.kind} · ${place.address}', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: _addButton(c, place),
    );
  }
}

/// 지도에서 누른 장소 (웹의 지도 말풍선): 사진 · 종류 · 이름 · 소개 · 해시태그와 넣기/빼기 · 자세히 보기.
/// 휴대폰 지도는 작아서 말풍선 대신 지도 바로 아래에 카드로 보여 줍니다.
class _TappedCard extends StatelessWidget {
  const _TappedCard({required this.c, required this.saved, required this.place});
  final MyCourseController c;
  final SavedPlacesController saved;
  final CoastPlace place;

  @override
  Widget build(BuildContext context) {
    final no = c.ids.indexOf(place.id);
    final color = AppColors.category[mapCategoryOf(kind: place.kind, tags: place.tags)]!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(width: 84, height: 84, child: CoastPhoto(place: place, iconSize: 28)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${badgeOf(kind: place.kind, tags: place.tags)} · ${place.area}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ),
                          if (saved.isSaved(place.id))
                            const Text('  ♥ ${SavedText.heading}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.heart)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        no >= 0 ? '${no + 1}. ${place.title}' : place.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      if (place.oneLiner.isNotEmpty)
                        Text(keepAll(place.oneLiner), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.muted)),
                      if (place.tags.isNotEmpty)
                        Text(
                          place.tags.take(3).map((t) => '#$t').join(' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.secondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (no >= 0)
                  OutlinedButton(onPressed: () => c.remove(place.id), child: const Text(MyCourseText.remove))
                else if (c.full)
                  const Flexible(child: Text(MyCourseText.full, style: TextStyle(fontSize: 12, color: AppColors.secondary)))
                else
                  _addButton(c, place),
                const Spacer(),
                TextButton(
                  onPressed: () => PlaceDetailScreen.open(context, place: place, all: c.places),
                  child: const Text(MyCourseText.detail),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 내 코스: 합계 → 순서 목록(↑↓✕, 구간) → 이름 · 저장 · 공유 → 저장한 바당길
class _Mine extends StatelessWidget {
  const _Mine({required this.c, required this.title, required this.onSelect, required this.onShare});
  final MyCourseController c;
  final TextEditingController title;
  final ValueChanged<int> onSelect;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final course = c.course;
    final stops = course.stops;
    final summary = c.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text(MyCourseText.listTitle, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            Text('${stops.length} / $myCourseMax곳', style: const TextStyle(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 10),
        if (stops.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Text(keepAll(MyCourseText.emptyCourse), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
          )
        else ...[
          TravelModePicker(mode: c.mode, onChanged: c.setMode),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(children: [
                    _Stat(icon: Icons.place_outlined, label: MyCourseText.distance, value: '${formatKm(summary.driveKm)}km'),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    _Stat(icon: modeIcon(c.mode), label: MyCourseText.drive, value: formatDuration(summary.driveMinutes)),
                  ]),
                ),
                const Divider(height: 1, color: AppColors.line),
                IntrinsicHeight(
                  child: Row(children: [
                    _Stat(icon: Icons.hourglass_bottom, label: MyCourseText.stay, value: formatDuration(summary.stayMinutes)),
                    const VerticalDivider(width: 1, color: AppColors.line),
                    _Stat(
                      icon: Icons.schedule,
                      label: MyCourseText.total,
                      value: '${formatDuration(summary.driveMinutes + summary.stayMinutes)}\n(${stops.first.time}~${course.endTime})',
                    ),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            keepAll('${MyCourseText.stayNote} ${_roadNote(c.roadStatus)} ${TravelText.note[c.mode]}'),
            style: TextStyle(
              fontSize: 12,
              color: c.roadStatus == LoadStatus.error ? AppColors.secondary : AppColors.muted,
              fontWeight: c.roadStatus == LoadStatus.error ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          // 시간표 다듬기: 출발 시각 (머무는 시간은 장소 줄마다)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            children: [
              const Text(MyCourseText.startLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              DropdownButton<int>(
                value: c.timetable.start,
                isDense: true,
                items: [for (final m in startChoices) DropdownMenuItem(value: m, child: Text(formatTime(m)))],
                onChanged: (m) => m == null ? null : c.setStart(m),
              ),
              if (c.timetableChanged) TextButton(onPressed: c.resetTimetable, child: const Text(MyCourseText.resetTimetable)),
            ],
          ),
          const SizedBox(height: 8),
          // 가까운 순서로 정리: 3곳 이상일 때만 의미가 있어 그 전에는 누를 수 없음
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: stops.length < 3 ? null : c.sortNear,
                icon: const Icon(Icons.shuffle, size: 16),
                label: const Text(MyCourseText.sortNear),
              ),
              Text(
                keepAll(c.sortNote ?? MyCourseText.sortHint),
                style: TextStyle(
                  fontSize: 12,
                  color: c.sortNote != null ? AppColors.primary : AppColors.muted,
                  fontWeight: c.sortNote != null ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < stops.length; i++) ...[
            _StopRow(c: c, stop: stops[i], index: i, last: i == stops.length - 1, onSelect: onSelect),
            if (i < summary.legs.length) _LegRow(leg: summary.legs[i], road: course.isRoad, mode: c.mode),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(MyCourseText.titleLabel, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: title,
                    maxLength: myTitleMax,
                    onChanged: c.setTitle,
                    decoration: const InputDecoration(hintText: MyCourseText.titlePlaceholder, counterText: ''),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: c.saving || !c.auth.configured ? null : c.save,
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: Text(c.saving ? MyCourseText.saving : (c.loggedIn ? MyCourseText.save : MyCourseText.loginToSave)),
                      ),
                      OutlinedButton.icon(
                        onPressed: onShare,
                        icon: const Icon(Icons.share_outlined, size: 18),
                        label: const Text(MyCourseText.share),
                      ),
                      TextButton(onPressed: c.clear, child: const Text(MyCourseText.clear)),
                    ],
                  ),
                  if (!c.auth.configured)
                    Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(keepAll(MyCourseText.loginOff), style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                  if (c.message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        keepAll(c.message!),
                        style: TextStyle(
                          fontSize: 13,
                          color: c.messageIsError ? AppColors.secondary : AppColors.primary,
                          fontWeight: c.messageIsError ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (c.loggedIn) ...[const SizedBox(height: 20), _SavedList(c: c)],
      ],
    );
  }
}

String _roadNote(LoadStatus status) => switch (status) {
      LoadStatus.idle => '',
      LoadStatus.loading => CourseText.roadLoading,
      LoadStatus.ready => CourseText.roadReady,
      LoadStatus.error => CourseText.roadError,
    };

class _StopRow extends StatelessWidget {
  const _StopRow({required this.c, required this.stop, required this.index, required this.last, required this.onSelect});
  final MyCourseController c;
  final CourseStop stop;
  final int index;
  final bool last;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final place = stop.place;
    final selected = c.active == place.id;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          NumberPin(label: '${index + 1}', meal: place.kind == '맛집', size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () => onSelect(place.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Row(
                    children: [
                      Flexible(
                        child: Text(keepAll('${stop.time} 도착 · ${place.kind} · '), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ),
                      // 머무는 시간: 누르면 고르기. 바꾸면 뒤 장소들의 도착 시각이 함께 바뀝니다
                      PopupMenuButton<int>(
                        tooltip: MyCourseText.stayLabel(place.title),
                        initialValue: stop.minutes,
                        onSelected: (m) => c.changeStay(place.id, m),
                        itemBuilder: (context) => [
                          for (final m in {...stayChoices, stop.minutes}.toList()..sort())
                            PopupMenuItem(value: m, child: Text(MyCourseText.stayUnit(m))),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                MyCourseText.stayUnit(stop.minutes),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                              ),
                              const Icon(Icons.arrow_drop_down, size: 16, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: '${place.title} ${MyCourseText.up}',
            onPressed: index == 0 ? null : () => c.move(index, -1),
            icon: const Icon(Icons.arrow_upward, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: '${place.title} ${MyCourseText.down}',
            onPressed: last ? null : () => c.move(index, 1),
            icon: const Icon(Icons.arrow_downward, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: '${place.title} ${MyCourseText.remove}',
            onPressed: () => c.remove(place.id),
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _LegRow extends StatelessWidget {
  const _LegRow({required this.leg, required this.road, required this.mode});
  final CourseLeg leg;
  final bool road;
  final String mode;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return Container(
      margin: const EdgeInsets.only(left: 24),
      padding: const EdgeInsets.fromLTRB(16, 8, 0, 8),
      decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.line, width: 2))),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(modeIcon(mode), size: 15),
              const SizedBox(width: 4),
              Text('약 ${leg.minutes}분', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
          Text(road ? '도로 ${formatKm(leg.km)}km' : '직선 ${formatKm(leg.km)}km (어림)', style: small),
          LinkText(label: '길찾기', url: kakaoRouteUrl(leg.from, leg.to)),
        ],
      ),
    );
  }
}

class _SavedList extends StatelessWidget {
  const _SavedList({required this.c});
  final MyCourseController c;

  @override
  Widget build(BuildContext context) {
    final Widget content = switch (c.savedStatus) {
      LoadStatus.idle || LoadStatus.loading => Text(keepAll(MyCourseText.savedLoading), style: const TextStyle(color: AppColors.muted)),
      LoadStatus.error => Row(children: [
          Expanded(child: Text(keepAll(MyCourseText.savedError), style: TextStyle(color: AppColors.secondary))),
          TextButton(onPressed: c.loadSaved, child: const Text('다시 시도')),
        ]),
      LoadStatus.ready when c.saved.isEmpty => Text(keepAll(MyCourseText.savedEmpty), style: const TextStyle(color: AppColors.muted)),
      LoadStatus.ready => Card(
          child: Column(
            children: [
              for (final item in c.saved)
                ListTile(
                  dense: true,
                  title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${item.placeIds.length}곳 · ${item.createdAt.length >= 10 ? item.createdAt.substring(0, 10) : item.createdAt}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(onPressed: () => c.open(item), child: const Text(MyCourseText.open)),
                      IconButton(
                        tooltip: '${item.title} ${MyCourseText.delete}',
                        onPressed: () => c.deleteSaved(item),
                        icon: const Icon(Icons.delete_outline, size: 20),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(MyCourseText.savedTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        content,
        if (c.savedStatus == LoadStatus.ready && c.savedHasMore) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: c.savedMoreBusy ? null : c.loadMoreSaved,
            child: Text(c.savedMoreBusy ? MyCourseText.savedMoreLoading : MyCourseText.savedMore),
          ),
        ],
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
                Flexible(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.muted))),
              ],
            ),
            const SizedBox(height: 2),
            Text(value, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
