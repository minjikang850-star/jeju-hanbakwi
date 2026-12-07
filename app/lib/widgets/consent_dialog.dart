import 'package:flutter/material.dart';

import '../brand.dart';
import '../controllers/consent_controller.dart';
import '../logic/consent.dart';
import '../screens/privacy_screen.dart';
import '../theme.dart';
import '../logic/keep_all.dart';

/// 개인정보 수집·이용 동의 창 (docs/privacy.md 의 2. 동의서, 웹 ConsentDialog.tsx 와 같은 글).
/// 필수 두 개를 체크해야 동의 버튼이 눌립니다. 동의하면 true.
Future<bool> showConsentDialog(BuildContext context, ConsentMode mode, String? error) async {
  final agreed = await showDialog<bool>(
    context: context,
    // 로그인 뒤 창은 동의하거나 로그아웃해야 해서 바깥을 눌러 닫지 않습니다.
    barrierDismissible: mode == ConsentMode.before,
    builder: (_) => ConsentDialog(mode: mode, error: error),
  );
  return agreed ?? false;
}

class ConsentDialog extends StatefulWidget {
  const ConsentDialog({super.key, required this.mode, this.error});
  final ConsentMode mode;
  final String? error;

  @override
  State<ConsentDialog> createState() => _ConsentDialogState();
}

class _ConsentDialogState extends State<ConsentDialog> {
  bool _collect = false;
  bool _age14 = false;

  @override
  Widget build(BuildContext context) {
    final before = widget.mode == ConsentMode.before;
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return AlertDialog(
      title: const Text(PrivacyText.dialogTitle, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(keepAll(before ? PrivacyText.dialogIntro : PrivacyText.afterIntro), style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            const PrivacyTableView(table: PrivacyText.consentTable, fontSize: 12),
            const SizedBox(height: 12),
            Text(keepAll(PrivacyText.refuse), style: small),
            const SizedBox(height: 4),
            Text(keepAll(PrivacyText.overseas), style: small),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: AppColors.secondary),
              onPressed: () => PrivacyScreen.open(context),
              child: const Text(PrivacyText.full, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            _Check(label: PrivacyText.checkCollect, value: _collect, onChanged: (v) => setState(() => _collect = v)),
            _Check(label: PrivacyText.checkAge14, value: _age14, onChanged: (v) => setState(() => _age14 = v)),
            if (widget.error != null) ...[
              const SizedBox(height: 8),
              Text(keepAll(widget.error!), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.secondary)),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(before ? PrivacyText.cancel : PrivacyText.declineAfter),
        ),
        FilledButton(
          onPressed: canAgree(collect: _collect, age14: _age14) ? () => Navigator.of(context).pop(true) : null,
          child: Text(before ? PrivacyText.agreeLogin : PrivacyText.agreeAfter),
        ),
      ],
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      title: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}
