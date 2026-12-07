import '../utils/format.dart';
import 'meal_record.dart';
import 'store_feedback.dart';

/// 가게별 요약 (배달 지출 분석 화면용)
class StoreSummary {
  final String name;
  int orders = 0;
  int spent = 0;
  String lastDate = '';
  final List<StoreFeedback> feedbacks = [];

  StoreSummary(this.name);

  double get avgRating => feedbacks.isEmpty
      ? 0
      : feedbacks.fold<int>(0, (s, f) => s + f.rating) / feedbacks.length;

  StoreFeedback? get latest => feedbacks.isEmpty ? null : feedbacks.last;
}

List<StoreSummary> buildStoreSummaries(
    List<MealRecord> records, List<StoreFeedback> feedbacks) {
  final map = <String, StoreSummary>{};
  for (final r in records.where((r) => r.type == 'delivery')) {
    final k = storeKey(r.store);
    if (k.isEmpty) continue;
    final s = map.putIfAbsent(k, () => StoreSummary(r.store.trim()));
    s.orders++;
    s.spent += r.amount;
    if (r.date.compareTo(s.lastDate) > 0) s.lastDate = r.date;
  }
  for (final f in feedbacks) {
    final k = storeKey(f.storeName);
    if (k.isEmpty) continue;
    final s = map.putIfAbsent(k, () => StoreSummary(f.storeName.trim()));
    s.feedbacks.add(f);
    if (f.date.compareTo(s.lastDate) > 0) s.lastDate = f.date;
  }
  final list = map.values.toList()
    ..sort((a, b) => b.lastDate.compareTo(a.lastDate));
  return list;
}
