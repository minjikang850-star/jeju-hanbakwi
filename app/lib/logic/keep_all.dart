// 한국어 문장을 단어(띄어쓰기) 단위로만 줄바꿈하게 만듭니다. (웹 CSS 의 word-break: keep-all 과 같은 효과)
// Flutter 는 한글을 글자마다 끊을 수 있어서 "마심?" 이 "마 / 심?" 처럼 애매하게 두 줄로 나뉘었습니다.
// 단어 안의 글자 사이에 눈에 보이지 않는 "여기서 끊지 마" 표시(U+2060 WORD JOINER)를 넣습니다.
// 화면에 보여 주는 글에만 씁니다. (입력칸 · 복사할 글 · 서버로 보내는 값에는 쓰지 않음)

const wordJoiner = '⁠';

bool _isHangul(int c) =>
    (c >= 0xAC00 && c <= 0xD7A3) || // 완성형 글자
    (c >= 0x1100 && c <= 0x11FF) || // 자모
    (c >= 0x3130 && c <= 0x318F); // 호환 자모

bool _isSpace(int c) => c == 0x20 || c == 0x0A || c == 0x09 || c == 0x3000;

/// "오늘은 어느 바당 가젠 마심?" → 단어 안 글자 사이에 [wordJoiner]. 한글이 낀 자리만 묶습니다
/// (영어 · 숫자는 원래 띄어쓰기에서만 끊기므로 그대로).
String keepAll(String text) {
  final runes = text.runes.toList();
  final out = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    final c = runes[i];
    out.writeCharCode(c);
    if (i + 1 < runes.length) {
      final next = runes[i + 1];
      if (!_isSpace(c) && !_isSpace(next) && (_isHangul(c) || _isHangul(next))) out.write(wordJoiner);
    }
  }
  return out.toString();
}
