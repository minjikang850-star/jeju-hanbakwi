import 'package:flutter/material.dart';

import '../brand.dart';
import '../theme.dart';
import '../screens/account_screen.dart';
import '../screens/privacy_screen.dart';
import 'story_widgets.dart';
import '../logic/keep_all.dart';

/// 화면 맨 아래의 "학습용 결과물(공식 안내 아님)" 안내. 웹의 layout.tsx footer 와 같은 문구입니다.
class FooterNote extends StatelessWidget {
  const FooterNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepAll(Brand.disclaimer), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(keepAll(Brand.disclaimerDetail), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 8),
          const OfficialLinksRow(),
          const SizedBox(height: 4),
          Text(keepAll(Brand.reference), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 8),
          const _PrivacyLink(),
        ],
      ),
    );
  }
}

/// 모든 화면 아래의 "개인정보 처리방침 · 계정 삭제" 링크 (웹 layout.tsx 의 footer 링크와 같음)
class _PrivacyLink extends StatelessWidget {
  const _PrivacyLink();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => PrivacyScreen.open(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(PrivacyText.link, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ),
        ),
        const Text(' · ', style: TextStyle(fontSize: 12, color: AppColors.muted)),
        InkWell(
          onTap: () => AccountScreen.open(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(AccountText.link, style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
        ),
      ],
    );
  }
}

/// 섹션 제목 (굵은 큰 글자)
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.action});
  final String text;
  final String? trailing; // 오른쪽 작은 글자 (예: "5곳")
  final Widget? action; // 그 옆 버튼 (예: 전체보기)

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(keepAll(text), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          if (trailing != null) Text(trailing!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          if (action != null) ...[const SizedBox(width: 4), action!],
        ],
      ),
    );
  }
}
