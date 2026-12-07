import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../logic/keep_all.dart';

/// 공식 안내·카카오맵 같은 바깥 주소를 기본 브라우저(또는 카카오맵 앱)로 엽니다.
/// 열지 못하면 앱이 죽지 않고 아래에 짧게 알려 줍니다.
Future<void> openExternal(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) messenger?.showSnackBar(SnackBar(content: Text(keepAll('링크를 열 수 없어요.'))));
}

/// 누르면 바깥 주소를 여는 작은 글자 링크 (끝에 ↗ 아이콘).
class LinkText extends StatelessWidget {
  const LinkText({super.key, required this.label, required this.url, this.fontSize = 12});
  final String label;
  final String url;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openExternal(context, url),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: AppColors.secondary),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.open_in_new, size: fontSize, color: AppColors.secondary),
          ],
        ),
      ),
    );
  }
}
