import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../brand.dart';
import '../controllers/load_status.dart';
import '../controllers/place_info_controller.dart';
import '../controllers/sea_controller.dart';
import '../controllers/sun_controller.dart';
import '../logic/place.dart';
import '../logic/sea.dart';
import '../models/coast_place.dart';
import '../models/travel_info.dart';
import '../theme.dart';
import '../widgets/coast_card.dart';
import '../widgets/story_widgets.dart';
import '../widgets/coast_photo.dart';
import '../widgets/external_link.dart';
import '../widgets/footer_note.dart';
import '../widgets/place_guide_notes.dart';
import '../widgets/place_map.dart';
import '../widgets/state_views.dart';
import '../widgets/sea_panels.dart';
import '../widgets/sun_panels.dart';
import '../logic/keep_all.dart';

/// 장소 상세: 카드를 누르면 오는 화면. (웹의 /coast/[id])
/// 사진 → 기본 정보 → 여행할 때 알아 둘 것(일출·일몰, 공식 안내, 길찾기) → 지도 → 가까운 곳
///
/// 목록 화면이 이미 받아 둔 전체 목록([all])을 넘겨받아 가까운 곳을 계산합니다. (서버에 다시 묻지 않음)
class PlaceDetailScreen extends StatefulWidget {
  const PlaceDetailScreen({super.key, required this.place, required this.all});
  final CoastPlace place;
  final List<CoastPlace> all;

  /// 어디서든 이 함수로 상세 화면을 엽니다.
  static Future<void> open(BuildContext context, {required CoastPlace place, required List<CoastPlace> all}) {
    return Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: place, all: all)));
  }

  @override
  State<PlaceDetailScreen> createState() => _PlaceDetailScreenState();
}

class _PlaceDetailScreenState extends State<PlaceDetailScreen> {
  late final List<String> _spots = sunSpots(widget.place);
  late final SunController _sun = SunController(api: AppScope.of(context).api);
  late final SeaController _sea = SeaController(api: AppScope.of(context).api);
  late final PlaceInfoController _info = PlaceInfoController(api: AppScope.of(context).api);

  @override
  void initState() {
    super.initState();
    // 일출·일몰 명소일 때만 공식 시각을 부릅니다.
    if (_spots.isNotEmpty) _sun.load();
    // 바닷가일 때만 지금 바다 상태를 부릅니다. (맛집은 숨김)
    if (showsSea(widget.place.kind)) _sea.load();
    _info.load(widget.place.id);
  }

  @override
  void dispose() {
    _sun.dispose();
    _sea.dispose();
    _info.dispose();
    super.dispose();
  }

  void _goCourse() {
    // 첫 화면(탭 틀)까지 돌아간 뒤 "나만의 바당길 만들기" 탭으로 가서 이 장소를 코스에 넣습니다.
    Navigator.of(context).popUntil((route) => route.isFirst);
    AppScope.of(context).shell.goMyCourse(widget.place.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.place;
    final nearby = nearbyPlaces(widget.all, p);
    return Scaffold(
      appBar: AppBar(title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: CenteredBody(
          maxWidth: 900,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(place: p, spots: _spots),
              const SizedBox(height: 28),
              SectionTitle(PlaceText.basicHeading, action: _SaveHeart(placeId: p.id)),
              ListenableBuilder(
                listenable: _info,
                builder: (context, _) => _BasicInfo(place: p, info: _info.info, status: _info.status),
              ),
              const SizedBox(height: 28),
              const SectionTitle(PlaceText.travelHeading),
              ListenableBuilder(
                listenable: _sea,
                builder: (context, _) => PlaceSeaInfo(kind: p.kind, area: p.area, sea: _sea.sea),
              ),
              ListenableBuilder(
                listenable: _sun,
                builder: (context, _) => PlaceSunInfo(spots: _spots, times: _sun.times, status: _sun.status),
              ),
              if (_spots.isNotEmpty) const SizedBox(height: 12),
              PlaceGuideNotes(place: p),
              const SizedBox(height: 6),
              PlaceSafetyNotes(place: p),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => openExternal(context, kakaoDirectionsUrl(p)),
                    icon: const Icon(Icons.navigation_outlined, size: 18),
                    label: const Text(PlaceText.directions),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => openExternal(context, kakaoMapUrl(p)),
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: const Text(PlaceText.openMap),
                  ),
                  OutlinedButton.icon(
                    onPressed: _goCourse,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(PlaceText.course),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const SectionTitle(PlaceText.mapHeading),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: SizedBox(height: 280, child: PlaceMap(place: p, nearby: nearby)),
              ),
              const SizedBox(height: 28),
              const SectionTitle(PlaceText.nearbyHeading),
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < nearby.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.line),
                      ListTile(
                        leading: CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary,
                          child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                        title: Text(nearby[i].place.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(nearby[i].place.kind, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        trailing: Text(
                          '${PlaceText.nearbyNote} ${nearby[i].km}km',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        onTap: () => PlaceDetailScreen.open(context, place: nearby[i].place, all: widget.all),
                      ),
                    ],
                  ],
                ),
              ),
              const FooterNote(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 사진과 이름 (사진 위에 종류·권역·일출일몰 표시, 이름, 한 줄 소개)
class _Header extends StatelessWidget {
  const _Header({required this.place, required this.spots});
  final CoastPlace place;
  final List<String> spots;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoastPhoto(place: place, iconSize: 64),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppColors.ink.withValues(alpha: 0.85), AppColors.ink.withValues(alpha: 0.2), Colors.transparent],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      KindBadge(kind: place.kind),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          place.area,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                      for (final s in spots) SunBadge(spot: s),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(keepAll(place.title), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(keepAll(place.oneLiner), style: TextStyle(color: Colors.white.withValues(alpha: 0.9))),
                ],
              ),
            ),
            Positioned(right: 8, top: 8, left: 40, child: Align(alignment: Alignment.centerRight, child: _CreditLink(place: place))),
          ],
        ),
      ),
    );
  }
}

/// 사진 출처. 원본 주소가 있으면 누를 수 있게 합니다.
class _CreditLink extends StatelessWidget {
  const _CreditLink({required this.place});
  final CoastPlace place;

  @override
  Widget build(BuildContext context) {
    final page = place.image?.page ?? '';
    final credit = PhotoCredit(place: place);
    if (page.isEmpty) return credit;
    return GestureDetector(onTap: () => openExternal(context, page), child: credit);
  }
}

/// 기본 정보 표 (종류 · 권역 · 주소 · 해시태그) + 서버가 준 운영시간 · 쉬는 날 · 주차 …
/// 정보가 없는 칸은 줄째 빼고, 지어내지 않습니다. (웹의 components/PlaceTravelInfo.tsx)
class _BasicInfo extends StatelessWidget {
  const _BasicInfo({required this.place, required this.info, required this.status});
  final CoastPlace place;
  final TravelInfo? info;
  final LoadStatus status;

  @override
  Widget build(BuildContext context) {
    final ready = status == LoadStatus.ready ? info : null;
    final rows = <(String, Widget)>[
      ('종류', Text(place.kind)),
      ('권역', Text(place.area)),
      ('주소', Text(keepAll(place.address))),
      ('해시태그', TagWrap(tags: place.tags)),
      if (ready != null && ready.hasFields)
        for (final key in travelFieldKeys)
          if (ready.fields[key] case final value? when value.isNotEmpty) (PlaceText.infoLabels[key]!, Text(keepAll(value))),
    ];
    final note = switch (status) {
      LoadStatus.loading => PlaceText.infoLoading,
      LoadStatus.error => PlaceText.infoError,
      _ when ready == null => null,
      _ when ready.status == 'shops' => PlaceText.infoShops,
      _ when ready.status == 'none' => PlaceText.infoNone,
      _ => '${PlaceText.infoSource}${ready.source}${ready.updated != null ? ' · ${ready.updated} 수정' : ''}',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _table(rows),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(keepAll(note), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
      ],
    );
  }

  Widget _table(List<(String, Widget)> rows) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(rows[i].$1, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
                  ),
                  Expanded(child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14), child: rows[i].$2)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 기본 정보 옆 하트(♥). 누르면 찜하고, 다시 누르면 풉니다. 로그인 전이면 구글 로그인부터. (웹의 SaveHeart)
class _SaveHeart extends StatelessWidget {
  const _SaveHeart({required this.placeId});
  final int placeId;

  @override
  Widget build(BuildContext context) {
    final saved = AppScope.of(context).saved;
    return ListenableBuilder(
      listenable: saved,
      builder: (context, _) {
        final on = saved.isSaved(placeId);
        final label = !saved.loggedIn ? SavedText.loginToSave : (on ? SavedText.saved : SavedText.save);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            on
                ? FilledButton.icon(
                    onPressed: () => saved.toggle(placeId),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.heart, visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.favorite, size: 18),
                    label: Text(label),
                  )
                : OutlinedButton.icon(
                    onPressed: saved.auth.configured || saved.loggedIn ? () => saved.toggle(placeId) : null,
                    style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.favorite_border, size: 18, color: AppColors.heart),
                    label: Text(label),
                  ),
            if (saved.error != null)
              Text(keepAll(saved.error!), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
          ],
        );
      },
    );
  }
}
