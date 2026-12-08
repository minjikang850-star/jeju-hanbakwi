import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/story.dart';
import '../models/coast_place.dart';
import '../theme.dart';
import 'external_link.dart';
import '../logic/keep_all.dart';

/// 해녀 테마(#해녀)를 골랐을 때 결과 위에 붙는 짧은 안내 (웹의 components/HaenyeoStory.tsx 의 HaenyeoNote).
/// 해녀 문화 한 줄 + 지켜 줄 것 + 출처. 해녀와 이어지는 곳은 아래 결과 카드로 보여 줍니다.
class HaenyeoNote extends StatelessWidget {
  const HaenyeoNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepAll(StoryText.title), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(keepAll(StoryText.body.first), style: const TextStyle(fontSize: 13, height: 1.5)),
          const SizedBox(height: 6),
          for (final rule in StoryText.rules) _Note(icon: Icons.visibility_outlined, text: rule, warm: true),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(StoryText.sourceLabel, style: TextStyle(fontSize: 12, color: AppColors.muted)),
              for (final src in StoryText.sources) LinkText(label: src.label, url: src.url),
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
                Text(keepAll(story), style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 2),
                Text(keepAll(StoryText.rules.first), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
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
                  keepAll(text),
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
