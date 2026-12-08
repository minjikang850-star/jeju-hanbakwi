// 계정 삭제(탈퇴)의 순수 계산 (웹 lib/account.ts 와 같은 규칙).

/// 실수로 누르지 않게, 확인 낱말을 똑같이 써야 지우기 버튼이 눌립니다. (앞뒤 공백은 봐줌)
bool confirmMatches(String input, String word) => input.trim() == word;
