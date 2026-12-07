// 숫자·날짜·문자열 변환 도우미

/// AI가 숫자를 문자열("3,000원")로 줘도 안전하게 int로 변환
int toInt(dynamic v) {
  if (v is num) return v.toInt();
  if (v is String) {
    return int.tryParse(v.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
  }
  return 0;
}

/// 12000 -> "12,000원"
String won(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}${buf.toString()}원';
}

/// DateTime -> "2026-11-23"
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "2026-11-23" 이 오늘로부터 며칠 전인지
int daysSince(String date) {
  final d = DateTime.tryParse(date);
  if (d == null) return 0;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return today.difference(DateTime(d.year, d.month, d.day)).inDays;
}

/// 고유 id (시간 기반)
String newId() => DateTime.now().microsecondsSinceEpoch.toString();

/// 가게 이름 비교용 (띄어쓰기 무시)
String storeKey(String s) => s.replaceAll(RegExp(r'\s'), '');
