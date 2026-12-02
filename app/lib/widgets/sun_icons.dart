import 'package:flutter/material.dart';

/// 일출 · 일몰 아이콘. 여러 위젯이 같은 그림을 쓰도록 한 곳에 둡니다.
IconData sunIcon(String spot) => spot == '일출' ? Icons.wb_sunny_outlined : Icons.wb_twilight;
