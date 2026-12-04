import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/coast_controller.dart';
import '../controllers/load_status.dart';
import '../controllers/sun_controller.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import '../widgets/area_cards.dart';
import '../widgets/coast_card.dart';
import '../widgets/coast_hero.dart';
import '../widgets/coast_photo.dart';
import '../widgets/footer_note.dart';
import '../widgets/state_views.dart';
import '../widgets/story_widgets.dart';
import '../widgets/sun_panels.dart';
import 'home_shell.dart';
import 'place_detail_screen.dart';

/// 메인(바다 둘러보기) 화면. 웹의 메인(/) 과 같은 흐름입니다.
/// 사진 배너 + 검색 → 종류 아이콘 줄 → 오늘 일출·일몰 → 테마 배너 → 권역 사진 카드 → 해시태그 → 종류별 카드
class CoastScreen extends StatefulWidget {
  const CoastScreen({super.key});

  @override
  State<CoastScreen> createState() => _CoastScreenState();
}

class _CoastScreenState extends State<CoastScreen> {
  late final CoastController _coast;
  late final SunController _sun;
  final _search = TextEditingController();

  // 고른 뒤 결과가 보이도록 그 자리로 내려 주기 위한 표시
  final _resultsKey = GlobalKey();
  final _kindKeys = {for (final k in coastKinds) k: GlobalKey()};

  @override
  void initState() {
    super.initState();
    final api = AppScope.of(context).api;
    _coast = CoastController(api: api)..load();
    _sun = SunController(api: api)..load();
  }

  @override
  void dispose() {
    _coast.dispose();
    _sun.dispose();
    _search.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    // 화면을 다시 그린 뒤에 내려갑니다. (거른 결과가 먼저 그려져야 위치가 맞음)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      }
    });
  }

  void _openPlace(CoastPlace place) => PlaceDetailScreen.open(context, place: place, all: _coast.places);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([_coast, _sun]),
        builder: (context, _) {
          final c = _coast;
          // 카드가 많지 않아(50곳 미만) 한 번에 그립니다. 그래야 아래 섹션으로 바로 내려갈 수 있습니다.
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: CenteredBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(padding: EdgeInsets.only(bottom: 12), child: BrandLogo()),
                  CoastHero(
                    hero: c.hero,
                    search: _search,
                    onSearch: (text) {
                      c.search(text);
                      _scrollTo(_resultsKey);
                    },
                  ),
                  const SizedBox(height: 20),
                  _KindIcons(
                    onKind: (kind) => _scrollTo(_kindKeys[kind]!),
                    onCourse: () => AppScope.of(context).shell.goTab(ShellController.courseTab),
                  ),
                  const SizedBox(height: 20),
                  // 오늘 제주 일출·일몰 (한국천문연구원) — 누르면 일출·일몰 명소만 거릅니다.
                  SunTodayPanel(
                    times: _sun.times,
                    status: _sun.status,
                    onPick: (tag) {
                      c.pickTag(tag);
                      _scrollTo(_resultsKey);
                    },
                  ),
                  const SizedBox(height: 32),
                  const SectionTitle(CoastText.themesHeading),
                  _ThemeBanners(
                    onPick: (tag) {
                      c.pickTag(tag);
                      _scrollTo(_resultsKey);
                    },
                  ),
                  const SizedBox(height: 32),
                  const SectionTitle(CoastText.areasHeading),
                  AreaCards(
                    covers: c.covers,
                    counts: c.areaCounts,
                    selected: c.area,
                    onToggle: (area) {
                      c.toggleArea(area);
                      _scrollTo(_resultsKey);
                    },
                  ),
                  const SizedBox(height: 32),
                  SectionTitle(CoastText.resultsHeading, key: _resultsKey),
                  _TagChips(tags: c.tags, selected: c.tag, onToggle: c.toggleTag),
                  const SizedBox(height: 8),
                  _FilterSummary(
                    controller: c,
                    onReset: () {
                      _search.clear();
                      c.reset();
                    },
                  ),
                  // 해녀 테마: 해녀 이야기 짧은 안내 (참고자료 "이야기 한 꼭지")
                  if (c.tag == '해녀') ...[const SizedBox(height: 12), const HaenyeoNote()],
                  const SizedBox(height: 16),
                  ..._results(c),
                  const FooterNote(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // 결과: 불러오는 중 · 오류 · 결과 없음 · 종류별 카드
  List<Widget> _results(CoastController c) {
    if (c.status == LoadStatus.loading) {
      return [const SizedBox(height: 200, child: LoadingView(message: CoastText.loading))];
    }
    if (c.status == LoadStatus.error) {
      return [ErrorView(message: CoastText.error, onRetry: c.load)];
    }
    final groups = c.groups;
    if (groups.values.every((list) => list.isEmpty)) {
      return [
        const EmptyView(message: CoastText.empty),
        Center(
          child: FilledButton(
            onPressed: () {
              _search.clear();
              c.reset();
            },
            child: const Text(CoastText.reset),
          ),
        ),
      ];
    }
    return [
      for (final kind in coastKinds)
        if (groups[kind]!.isNotEmpty)
          _KindSection(key: _kindKeys[kind], kind: kind, places: groups[kind]!, onOpen: _openPlace),
    ];
  }
}

/// 종류 아이콘 줄 — 누르면 그 종류 섹션으로 내려갑니다. 마지막 칸은 코스 짜기.
class _KindIcons extends StatelessWidget {
  const _KindIcons({required this.onKind, required this.onCourse});
  final ValueChanged<String> onKind;
  final VoidCallback onCourse;

  // 색은 theme.dart 토큰만 씁니다. (옅은 바탕 = 토큰 색에 투명도)
  static final _tones = {
    '해변': (AppColors.seaglass.withValues(alpha: 0.3), AppColors.primary),
    '해안 명소': (AppColors.jejustone.withValues(alpha: 0.15), AppColors.secondary),
    '포구': (AppColors.primary.withValues(alpha: 0.1), AppColors.primaryDark),
    '맛집': (AppColors.ink.withValues(alpha: 0.1), AppColors.ink),
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final kind in coastKinds)
          Expanded(
            child: _IconButtonBox(
              icon: KindLook.of(kind).icon,
              label: kind,
              background: _tones[kind]!.$1,
              foreground: _tones[kind]!.$2,
              onTap: () => onKind(kind),
            ),
          ),
        Expanded(
          child: _IconButtonBox(
            icon: Icons.route,
            label: CoastText.courseMenu,
            background: AppColors.primary,
            foreground: Colors.white,
            onTap: onCourse,
          ),
        ),
      ],
    );
  }
}

class _IconButtonBox extends StatelessWidget {
  const _IconButtonBox({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: foreground),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// 테마 배너 — 누르면 그 해시태그로 거르고 결과로 내려갑니다.
class _ThemeBanners extends StatelessWidget {
  const _ThemeBanners({required this.onPick});
  final ValueChanged<String> onPick;

  // CoastText.themes 순서와 같게 (웹 CoastMain 의 THEME_TONE 과 같은 색)
  static final _tones = [
    (AppColors.jejustone.withValues(alpha: 0.15), AppColors.secondary), // 배·물 체험
    (AppColors.seaglass.withValues(alpha: 0.25), AppColors.primaryDark), // 물가 체험
    (AppColors.primary.withValues(alpha: 0.1), AppColors.primary), // 해녀: deep ocean
    (AppColors.ink.withValues(alpha: 0.05), AppColors.ink), // 지질·풍경: forest green
    (AppColors.secondary.withValues(alpha: 0.1), AppColors.secondary), // 일출·일몰
    (AppColors.jejustone.withValues(alpha: 0.25), AppColors.ink), // 이야기: jeju stone
    (AppColors.seaglass.withValues(alpha: 0.4), AppColors.ink), // 생태: sea glass
    (AppColors.surface, AppColors.ink), // 먹거리·포구
  ];

  // 8개를 넓은 화면은 4개씩 2줄, 휴대폰은 2개씩 4줄 (웹과 같음)
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < CoastText.themes.length; i++)
              _ThemeBanner(theme: CoastText.themes[i], width: width, background: _tones[i].$1, foreground: _tones[i].$2, onPick: onPick),
          ],
        );
      },
    );
  }
}

class _ThemeBanner extends StatelessWidget {
  const _ThemeBanner({required this.theme, required this.width, required this.background, required this.foreground, required this.onPick});
  final ({String tag, String title, String body}) theme;
  final double width;
  final Color background;
  final Color foreground;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: () => onPick(theme.tag),
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: width,
          padding: const EdgeInsets.all(18),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: foreground),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('#${theme.tag}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(theme.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(theme.body, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(CoastText.themeCta, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Icon(Icons.chevron_right, size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 해시태그 칩 줄 (가로로 넘김). 같은 칩을 다시 누르면 풉니다.
class _TagChips extends StatelessWidget {
  const _TagChips({required this.tags, required this.selected, required this.onToggle});
  final List<String> tags;
  final String? selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final t in tags)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(label: Text('#$t'), selected: selected == t, onSelected: (_) => onToggle(t)),
            ),
        ],
      ),
    );
  }
}

/// "‘검색어’ · 권역 · #태그 — N곳  [모두 보기]"
class _FilterSummary extends StatelessWidget {
  const _FilterSummary({required this.controller, required this.onReset});
  final CoastController controller;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final parts = [
      if (c.query.isNotEmpty) '"${c.query}"',
      c.area ?? '전체 권역',
      if (c.tag != null) '#${c.tag}',
    ];
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${parts.join(' · ')} — ${c.filtered.length}곳', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        if (c.isFiltered)
          TextButton(
            onPressed: onReset,
            child: const Text(
              CoastText.showAll,
              style: TextStyle(color: AppColors.secondary, decoration: TextDecoration.underline, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

/// 종류 한 섹션. 해변·해안 명소는 가로로 넘기는 줄, 포구·맛집은 바둑판(좁은 화면은 한 줄씩).
class _KindSection extends StatelessWidget {
  const _KindSection({super.key, required this.kind, required this.places, required this.onOpen});
  final String kind;
  final List<CoastPlace> places;
  final ValueChanged<CoastPlace> onOpen;

  @override
  Widget build(BuildContext context) {
    final grid = kind == '포구' || kind == '맛집';
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(CoastText.sections[kind] ?? kind, trailing: '${places.length}곳'),
          if (grid)
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth >= 900 ? 3 : (box.maxWidth >= 560 ? 2 : 1);
                const gap = 16.0;
                final width = (box.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final p in places)
                      SizedBox(width: width, child: CoastCard(place: p, wide: true, onTap: () => onOpen(p))),
                  ],
                );
              },
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in places)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: SizedBox(width: 256, child: CoastCard(place: p, onTap: () => onOpen(p))),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
