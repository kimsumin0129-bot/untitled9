import 'meal_record.dart';

/// 메뉴별 통계 (AI 추천 화면용)
class MenuStat {
  final String menu;
  int count = 0;
  String lastDate = '';
  MenuStat(this.menu);
}

List<MenuStat> menuStats(List<MealRecord> records, String type) {
  final map = <String, MenuStat>{};
  for (final r in records.where((r) => r.type == type)) {
    final name = r.menu.trim();
    if (name.isEmpty) continue;
    final s = map.putIfAbsent(name, () => MenuStat(name));
    s.count++;
    if (r.date.compareTo(s.lastDate) > 0) s.lastDate = r.date;
  }
  return map.values.toList();
}
