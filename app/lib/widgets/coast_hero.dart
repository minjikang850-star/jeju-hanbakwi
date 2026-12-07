import 'package:flutter/material.dart';

import '../brand.dart';
import '../logic/keep_all.dart';
import '../theme.dart';

/// 메인 맨 위의 큰 사진 배너 + 검색칸. (웹의 CoastHero)
/// 사진은 웹과 같은 brand.dart 의 HeroImage 이고, 불러오는 중이거나 못 불러오면 바다색 배경이 보입니다.
class CoastHero extends StatelessWidget {
  const CoastHero({super.key, required this.search, required this.onSearch});
  final TextEditingController search;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        constraints: const BoxConstraints(minHeight: 380),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primary, AppColors.ink]),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.network(
                HeroImage.src,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null ? child : const SizedBox.shrink(),
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ),
            // 사진 위 글자가 잘 읽히도록 아래쪽을 어둡게 덮습니다.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      AppColors.ink.withValues(alpha: 0.85),
                      AppColors.ink.withValues(alpha: 0.35),
                      AppColors.ink.withValues(alpha: 0.1),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 64, 20, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(CoastText.eyebrow, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.85))),
                  const SizedBox(height: 8),
                  Text(
                    keepAll(CoastText.title),
                    style: const TextStyle(fontSize: 30, height: 1.25, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(keepAll(CoastText.titleMeaning), style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.7))),
                  const SizedBox(height: 6),
                  Text(keepAll(CoastText.subtitle), style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                  const SizedBox(height: 20),
                  _SearchBox(controller: search, onSearch: onSearch),
                ],
              ),
            ),
            Positioned(
              right: 10,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(color: AppColors.ink.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(4)),
                child: const Text(
                  '사진: ${HeroImage.caption} · ${HeroImage.author} · ${HeroImage.license}',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 흰 알약 모양 검색칸 + "검색하기" 버튼
class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller, required this.onSearch});
  final TextEditingController controller;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSearch,
              decoration: const InputDecoration(
                hintText: CoastText.searchPlaceholder,
                // 바깥 흰 상자가 테두리 역할을 하므로 입력칸 자체의 테두리·바탕은 없앱니다.
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => onSearch(controller.text),
            style: const ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 12))),
            child: const Text(CoastText.searchButton, style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
