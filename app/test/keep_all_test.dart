import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/logic/keep_all.dart';

void main() {
  test('한글 단어 안에만 끊지 마 표시, 띄어쓰기는 그대로', () {
    // 기대값의 | 자리에 끊지 마 표시가 들어갑니다.
    String w(String s) => s.replaceAll('|', wordJoiner);
    expect(keepAll('가젠 마심?'), w('가|젠 마|심|?'));
    expect(keepAll('비 20°C'), '비 20°C', reason: '한글이 없는 단어는 그대로');
    expect(keepAll('#해수욕'), w('#|해|수|욕'));
    expect(keepAll('첫 줄\n둘째'), w('첫 줄\n둘|째'), reason: '줄바꿈 문자 앞뒤는 묶지 않음');
    expect(keepAll(''), '');
  });

  test('표시를 빼면 원래 글과 같음 (화면 읽기 · 테스트에서 원문으로 비교할 수 있게)', () {
    const s = '제주의 바다를 발견하고, 나만의 바당길을 만들어 보세요.';
    expect(keepAll(s).replaceAll(wordJoiner, ''), s);
  });
}
