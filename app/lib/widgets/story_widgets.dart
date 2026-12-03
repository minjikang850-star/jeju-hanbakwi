import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/story.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'external_link.dart';

/// 메인의 "이야기 한 꼭지 · 제주 해녀" (웹의 components/HaenyeoStory.tsx).
/// 해녀 문화 한 단락 + 지켜 줄 것 + 이어지는 장소(누르면 상세) + 출처.
class HaenyeoStory extends StatelessWidget {
  const HaenyeoStory({super.key, required this.places, required this.onOpen});

  final List<CoastPlace> places;
  final void Function(CoastPlace place) onOpen;

  @override
  Widget build(BuildContext context) {
    final byTitle = {for (final p in places) p.title: p};
    final linked = [
      for (final s in haenyeoPlaces)
        if (byTitle[s.title] != null) (place: byTitle[s.title]!, line: s.line),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.seaglass.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(StoryText.eyebrow, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondary)),
          const SizedBox(height: 4),
          const Text(StoryText.title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final line in StoryText.body)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, style: const TextStyle(height: 1.5)),
            ),
          const SizedBox(height: 4),
          for (final rule in StoryText.rules) _Note(icon: Icons.visibility_outlined, text: rule, warm: true),
          if (linked.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(StoryText.placesHeading, style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            for (final item in linked)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    side: const BorderSide(color: AppColors.line),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onOpen(item.place),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.place.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(item.line, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(StoryText.sourceLabel, style: TextStyle(fontSize: 12, color: AppColors.muted)),
              for (final s in StoryText.sources) LinkText(label: s.label, url: s.url),
            ],
          ),
        ],
      ),
    );
  }
}

/// 장소 상세의 해녀 한 줄 + 안전 문구(참고자료 3.7)와 공식 링크 (웹의 components/PlaceSafetyNotes.tsx)
class PlaceSafetyNotes extends StatelessWidget {
  const PlaceSafetyNotes({super.key, required this.place});
  final CoastPlace place;

  @override
  Widget build(BuildContext context) {
    final story = storyLineFor(place.title);
    final safety = safetyFor(tags: place.tags, kind: place.kind);
    if (story == null && safety.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (story != null)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.seaglass.withValues(alpha: 0.15),
              border: Border.all(color: AppColors.seaglass),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.groups_outlined, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(StoryText.placeNoteTitle, style: TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(story, style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 2),
                Text(StoryText.rules.first, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
        for (final s in safety)
          _Note(
            icon: s == Safety.ferry ? Icons.directions_boat_outlined : Icons.health_and_safety_outlined,
            text: SafetyText.of(s).body,
            link: SafetyText.of(s).link,
          ),
      ],
    );
  }
}

/// 모든 화면 아래의 "바뀌는 정보는 여기서 확인" 공식 링크 (참고자료 1절)
class OfficialLinksRow extends StatelessWidget {
  const OfficialLinksRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(OfficialLinks.heading, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        for (final l in OfficialLinks.items) LinkText(label: l.label, url: l.url),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.link, this.warm = false});
  final IconData icon;
  final String text;
  final ({String label, String url})? link;
  final bool warm; // 따뜻한 바탕(주의) / 아니면 모래색 바탕(안내)

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: warm ? AppColors.jejustone.withValues(alpha: 0.15) : AppColors.sand,
        border: warm ? null : Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.secondary),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: TextStyle(fontSize: 12, fontWeight: warm ? FontWeight.w700 : FontWeight.w400, color: warm ? AppColors.secondary : AppColors.ink),
                ),
                if (link != null) LinkText(label: link!.label, url: link!.url),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
