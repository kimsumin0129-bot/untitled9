import '../utils/format.dart';

class AiRec {
  final String menuName;
  final String type; // frequent | forgotten | swap | new
  final String reason;
  final int estCookPrice;
  final int cookTimeMin;

  AiRec(this.menuName, this.type, this.reason, this.estCookPrice,
      this.cookTimeMin);

  factory AiRec.fromJson(Map j) => AiRec(
    (j['menuName'] ?? '').toString(),
    (j['type'] ?? 'new').toString(),
    (j['reason'] ?? '').toString(),
    toInt(j['estCookPrice']),
    toInt(j['cookTimeMin']),
  );
}

const Map<String, String> kRecTypeLabel = {
  'frequent': '🔁 자주 해먹던',
  'forgotten': '🕰️ 오랜만에',
  'swap': '🛵→🍳 배달 대신',
  'new': '✨ 새로운 도전',
};
