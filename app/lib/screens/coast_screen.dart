import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/coast_controller.dart';
import '../controllers/load_status.dart';
import '../controllers/sea_controller.dart';
import '../controllers/sun_controller.dart';
import '../controllers/today_controller.dart';
import '../logic/coast_filter.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import '../widgets/area_cards.dart';
import '../widgets/card_grid.dart';
import '../widgets/coast_card.dart';
import '../widgets/coast_hero.dart';
import '../widgets/footer_note.dart';
import '../widgets/state_views.dart';
import '../widgets/story_widgets.dart';
import '../widgets/sea_panels.dart';
import '../widgets/sun_panels.dart';
import '../widgets/tag_chips.dart';
import '../widgets/today_card.dart';
import 'home_shell.dart';
import 'place_detail_screen.dart';
import 'today_screen.dart';
import '../logic/keep_all.dart';

/// 메인(바다 둘러보기) 화면. 웹의 메인(/) 과 같은 흐름입니다.
/// 사진 배너 + 검색 → 오늘의 바당 추천 카드 → 오늘 일출·일몰 → 테마 배너 → 권역 사진 카드 → 해시태그 → 종류별 카드
class CoastScreen extends StatefulWidget {
  const CoastScreen({super.key});

  @override
  State<CoastScreen> createState() => _CoastScreenState();
}

class _CoastScreenState extends State<CoastScreen> {
  late final CoastController _coast;
  late final SunController _sun;
  late final SeaController _sea;
  late final TodayController _today;
  final _search = TextEditingController();

  // 고른 뒤 결과가 보이도록 그 자리로 내려 주기 위한 표시
  final _resultsKey = GlobalKey();
  final _sectionKeys = {for (final s in coastSections) s: GlobalKey()};

  @override
  void initState() {
    super.initState();
    final api = AppScope.of(context).api;
    _coast = CoastController(api: api)..load();
    _sun = SunController(api: api)..load();
    _sea = SeaController(api: api)..load();
    _today = TodayController(api: api)..load();
  }

  @override
  void dispose() {
    _coast.dispose();
    _sun.dispose();
    _sea.dispose();
    _today.dispose();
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
        listenable: Listenable.merge([_coast, _sun, _sea, _today]),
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
                    search: _search,
                    onSearch: (text) {
                      c.search(text);
                      _scrollTo(_resultsKey);
                    },
                  ),
                  const SizedBox(height: 20),
                  // 오늘의 바당 추천 + 오늘 제주 일출·일몰 + 지금 바다 — 한 상자로 붙이고 같은 바다색으로 맞춥니다. (웹과 같음)
                  // 추천은 사진 카드 하나만(누르면 추천 장소 화면), 일출·일몰은 누르면 그 명소만 거릅니다.
                  TodayCard(
                    pick: _today.pick,
                    status: _today.status,
                    onRetry: _today.load,
                    onOpen: (pick) => TodayScreen.open(context, pick: pick, all: c.places),
                    footer: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SunTodayPanel(
                          times: _sun.times,
                          status: _sun.status,
                          attached: true,
                          onPick: (tag) {
                            c.pickTag(tag);
                            _scrollTo(_resultsKey);
                          },
                        ),
                        SeaTodayPanel(sea: _sea.sea, status: _sea.status),
                      ],
                    ),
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
                  TagChips(tags: c.tags, selected: c.tag, onToggle: c.toggleTag),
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
      for (final section in coastSections)
        if (groups[section]!.isNotEmpty)
          _PlaceSection(key: _sectionKeys[section], section: section, places: groups[section]!, onOpen: _openPlace),
    ];
  }
}

/// 테마 배너 — 누르면 그 해시태그로 거르고 결과로 내려갑니다.
class _ThemeBanners extends StatelessWidget {
  const _ThemeBanners({required this.onPick});
  final ValueChanged<String> onPick;

  // CoastText.themes 순서와 같게 (웹 CoastMain 의 THEME_TONE 과 같은 색).
  // 모든 칸이 같은 모양(토큰 색 → 흰색 그라데이션 + 같은 색 테두리, 제목은 ink)이라 한 묶음으로 보입니다.
  // 윗줄은 바다(청록 → 깊은 바다 → 숲), 아랫줄은 땅(노을 → 돌 → 바다 유리 → 모래).
  // (바탕 색, 바탕 진하기, 테두리 진하기, #태그·바로가기 글자 색)
  static const _tones = [
    (AppColors.primary, 0.25, 0.2, AppColors.primary), // 배·물 체험
    (AppColors.seaglass, 0.6, 0.5, AppColors.primaryDark), // 물가 체험
    (AppColors.primary, 0.4, 0.3, AppColors.primaryDark), // 해녀
    (AppColors.ink, 0.3, 0.2, AppColors.ink), // 지질·풍경
    (AppColors.jejustone, 0.45, 0.35, AppColors.secondary), // 일출·일몰
    (AppColors.secondary, 0.3, 0.25, AppColors.secondary), // 이야기
    (AppColors.seaglass, 0.4, 0.4, AppColors.ink), // 생태
    (AppColors.jejustone, 0.25, 0.25, AppColors.secondary), // 포구·맛집
  ];

  // 8개를 넓은 화면은 4개씩 2줄, 휴대폰은 2개씩 4줄 (웹과 같음)
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        return CardGrid(
          columns: columns,
          gap: 12,
          children: [
            for (var i = 0; i < CoastText.themes.length; i++)
              _ThemeBanner(
                theme: CoastText.themes[i],
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_tones[i].$1.withValues(alpha: _tones[i].$2), AppColors.surface],
                ),
                border: _tones[i].$1.withValues(alpha: _tones[i].$3),
                accent: _tones[i].$4,
                onPick: onPick,
              ),
          ],
        );
      },
    );
  }
}

class _ThemeBanner extends StatelessWidget {
  const _ThemeBanner({required this.theme, required this.gradient, required this.border, required this.accent, required this.onPick});
  final ({String tag, String title, String body}) theme;
  final Gradient gradient;
  final Color border;
  final Color accent;
  final ValueChanged<String> onPick;

  static const _titleStyle = TextStyle(fontSize: 17, height: 1.3, fontWeight: FontWeight.w800);
  static const _bodyStyle = TextStyle(fontSize: 13, height: 1.4, color: AppColors.muted);

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    double lines(TextStyle s) => scaler.scale(s.fontSize!) * s.height! * 2;
    final radius = BorderRadius.circular(AppRadius.card);
    // 폭 · 높이는 CardGrid 가 줍니다. 한 줄의 배너가 같은 높이가 되고, "보러 가기"는 맨 아래에 맞춰집니다.
    return Ink(
      decoration: BoxDecoration(gradient: gradient, borderRadius: radius, border: Border.all(color: border)),
      child: InkWell(
        onTap: () => onPick(theme.tag),
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: AppColors.ink),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tagLabel(theme.tag), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                const SizedBox(height: 2),
                // 제목 · 설명은 늘 2줄 자리를 두어 8개 배너가 모두 같은 크기가 됩니다.
                SizedBox(
                  height: lines(_titleStyle),
                  child: Text(keepAll(theme.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: _titleStyle),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: lines(_bodyStyle),
                  child: Text(keepAll(theme.body), maxLines: 2, overflow: TextOverflow.ellipsis, style: _bodyStyle),
                ),
                const Spacer(),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(CoastText.themeCta, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
                      Icon(Icons.chevron_right, size: 14, color: accent),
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
      if (c.tag != null) tagLabel(c.tag!),
    ];
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(keepAll('${parts.join(' · ')} — ${c.filtered.length}곳'), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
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

/// 섹션 하나. 모든 섹션은 같은 크기(256) 카드를 가로로 넘기는 줄이고,
/// 오른쪽 "전체보기" 를 누르면 그 섹션의 모든 곳을 같은 크기 카드의 바둑판으로 펼칩니다. (웹의 CoastMain PlaceSection)
class _PlaceSection extends StatefulWidget {
  const _PlaceSection({super.key, required this.section, required this.places, required this.onOpen});
  final String section;
  final List<CoastPlace> places;
  final ValueChanged<CoastPlace> onOpen;

  @override
  State<_PlaceSection> createState() => _PlaceSectionState();
}

class _PlaceSectionState extends State<_PlaceSection> {
  static const _cardWidth = 256.0;
  static const _gap = 16.0;
  bool _all = false;

  void _toggle() {
    // 접을 때는 길게 펼친 목록 아래에 남지 않도록 섹션 머리로 올려 줍니다.
    if (_all) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300));
    setState(() => _all = !_all);
  }

  @override
  Widget build(BuildContext context) {
    final places = widget.places;
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            CoastText.sections[widget.section] ?? widget.section,
            trailing: '${places.length}곳',
            action: TextButton.icon(
              onPressed: _toggle,
              iconAlignment: IconAlignment.end,
              icon: Icon(_all ? Icons.expand_less : Icons.chevron_right, size: 18),
              label: Text(_all ? CoastText.viewLess : CoastText.viewAll),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 32),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (_all)
            LayoutBuilder(
              builder: (context, box) {
                // 가로 줄 카드와 비슷한 크기로: 한 줄에 들어가는 만큼 칸을 나눔 (좁은 화면은 한 칸)
                final columns = ((box.maxWidth + _gap) / (_cardWidth + _gap)).floor().clamp(1, 4);
                return CardGrid(
                  columns: columns,
                  gap: _gap,
                  children: [for (final p in places) CoastCard(place: p, fill: true, onTap: () => widget.onOpen(p))],
                );
              },
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // 줄의 카드를 가장 긴 카드 높이에 맞춰 모두 같은 크기로 (공식 안내가 있는 카드만 길어지지 않게)
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < places.length; i++) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      SizedBox(width: _cardWidth, child: CoastCard(place: places[i], fill: true, onTap: () => widget.onOpen(places[i]))),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
