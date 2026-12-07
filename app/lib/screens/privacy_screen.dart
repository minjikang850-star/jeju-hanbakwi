import 'package:flutter/material.dart';

import '../brand.dart';
import '../theme.dart';
import '../logic/keep_all.dart';

/// 개인정보 처리방침 (원문 docs/privacy.md, 웹 /privacy 와 같은 글).
/// 로그인 동의 창의 "처리방침 전문 보기" 와 모든 화면 아래 링크가 이 화면으로 옵니다.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacyScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(PrivacyText.pageTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(keepAll(PrivacyText.effective), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.sand, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Text(keepAll(PrivacyText.notice), style: const TextStyle(fontSize: 13)),
          ),
          for (final section in PrivacyText.sections) ...[
            const SizedBox(height: 20),
            Text(keepAll(section.heading), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            if (section.table != null) ...[
              const SizedBox(height: 8),
              PrivacyTableView(table: section.table!),
            ],
            for (final p in section.paragraphs) ...[
              const SizedBox(height: 6),
              Text(keepAll(p), style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ],
        ],
      ),
    );
  }
}

/// 처리방침의 표 (머리줄 + 줄들). 좁은 화면에서도 글이 줄바꿈되도록 칸 너비를 나눕니다.
class PrivacyTableView extends StatelessWidget {
  const PrivacyTableView({super.key, required this.table, this.fontSize = 13});
  final PrivacyTable table;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    Widget cell(String text, {bool head = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Text(keepAll(text), style: TextStyle(fontSize: fontSize, fontWeight: head ? FontWeight.w700 : FontWeight.w400)),
        );
    return Table(
      border: TableBorder.all(color: AppColors.line),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        TableRow(decoration: const BoxDecoration(color: AppColors.sand), children: [for (final h in table.head) cell(h, head: true)]),
        for (final row in table.rows) TableRow(children: [for (final c in row) cell(c)]),
      ],
    );
  }
}
