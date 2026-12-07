import '../utils/format.dart';

/// 캘린더에 남는 식사 기록 한 건
class MealRecord {
  final String id;
  final String date; // yyyy-MM-dd
  final String type; // 'delivery' | 'cook'
  final String menu;
  final String store; // 배달 가게 이름 (해먹기는 빈 문자열)
  final int amount; // 실제 쓴 돈
  final int saved; // 해먹기로 아낀 돈

  MealRecord({
    String? id,
    required this.date,
    required this.type,
    required this.menu,
    this.store = '',
    required this.amount,
    this.saved = 0,
  }) : id = id ?? newId();

  MealRecord copyWith({String? store}) => MealRecord(
    id: id,
    date: date,
    type: type,
    menu: menu,
    store: store ?? this.store,
    amount: amount,
    saved: saved,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'type': type,
    'menu': menu,
    'store': store,
    'amount': amount,
    'saved': saved,
  };

  factory MealRecord.fromJson(Map<String, dynamic> j) {
    final date = j['date'].toString();
    final menu = (j['menu'] ?? '').toString();
    final amount = toInt(j['amount']);
    return MealRecord(
      // 예전 버전 기록(id 없음)도 항상 같은 id가 나오도록
      id: j['id']?.toString() ?? '${date}_${menu}_$amount',
      date: date,
      type: j['type'].toString(),
      menu: menu,
      store: (j['store'] ?? '').toString(),
      amount: amount,
      saved: toInt(j['saved']),
    );
  }
}
