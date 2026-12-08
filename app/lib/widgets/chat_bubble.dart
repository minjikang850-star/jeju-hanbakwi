import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/chat.dart';
import '../models/chat.dart';
import '../theme.dart';
import 'external_link.dart';
import '../logic/keep_all.dart';

/// 바당 도우미 말풍선 하나 (웹의 components/ChatBubble.tsx).
/// 내 말은 오른쪽, 도우미 답은 왼쪽에 장소 카드 · 코스 순서 · 참고 자료를 붙입니다.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message, required this.onRetry, required this.canRetry, required this.onPlace});

  final ChatMessage message;
  final VoidCallback onRetry;
  final bool canRetry;
  final void Function(ChatPlace place) onPlace;

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.85;
    if (message.fromUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(AppRadius.card),
              topRight: Radius.circular(AppRadius.card),
              bottomLeft: Radius.circular(AppRadius.card),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(keepAll(message.text), style: const TextStyle(color: Colors.white)),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppRadius.card),
            topRight: Radius.circular(AppRadius.card),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(AppRadius.card),
          ),
        ),
        child: message.failed ? _failed() : _answer(),
      ),
    );
  }

  Widget _failed() {
    // 무엇 때문에 못 받았는지에 따라 문구가 다릅니다 (무료 끝 · 속도 제한 · 키 · 로그인 · 서버/AI)
    final text = ChatText.failures[message.failure]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.cloud_off, size: 18, color: AppColors.muted),
            const SizedBox(width: 6),
            Flexible(child: Text(keepAll(text.title), style: const TextStyle(fontWeight: FontWeight.w700))),
          ],
        ),
        const SizedBox(height: 4),
        Text(keepAll(text.hint), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        if (canRetry) ...[
          const SizedBox(height: 8),
          FilledButton(onPressed: onRetry, child: const Text(ChatText.retry)),
        ],
      ],
    );
  }

  Widget _answer() {
    final places = message.places;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(keepAll(message.text), style: const TextStyle(height: 1.5)),
        if (places.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            message.isCourse ? ChatText.courseLabel : ChatText.placesLabel,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary),
          ),
          if (message.isCourse) ...[
            const SizedBox(height: 2),
            Text(keepAll(courseLine(places)), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
          const SizedBox(height: 6),
          for (var i = 0; i < places.length; i++) _PlaceTile(place: places[i], number: message.isCourse ? i + 1 : null, onTap: () => onPlace(places[i])),
        ],
        // 바뀌는 정보(운항·바다 날씨·운영 안내 …)는 공식 링크로 (서버가 고른 링크)
        if (message.links.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(ChatText.linksLabel, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.secondary)),
          Wrap(spacing: 12, children: [for (final l in message.links) LinkText(label: l.label, url: l.url)]),
        ],
        if (message.sources.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(keepAll('${ChatText.sourcesLabel}: ${message.sources.join(' · ')}'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ],
    );
  }
}

/// 답에 나온 장소 한 줄. 누르면 상세 화면. 코스면 번호를 붙입니다.
class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.place, required this.number, required this.onTap});

  final ChatPlace place;
  final int? number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: AppColors.sand,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.line),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.primary,
                  child: number == null
                      ? const Icon(Icons.place, size: 14, color: Colors.white)
                      : Text('$number', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(place.title, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                      Text('${place.kind} · ${place.area}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
