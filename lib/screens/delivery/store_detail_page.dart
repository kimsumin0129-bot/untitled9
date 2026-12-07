import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/meal_record.dart';
import '../../models/store_feedback.dart';
import '../../models/store_summary.dart';
import '../../services/feedback_store.dart';
import '../../services/record_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import 'feedback_write_page.dart';

/// 가게 상세 — 목적: "한 가게의 평가 기록 보기"
class StoreDetailPage extends StatefulWidget {
  final String storeName;
  const StoreDetailPage({super.key, required this.storeName});

  @override
  State<StoreDetailPage> createState() => _StoreDetailPageState();
}

class _StoreDetailPageState extends State<StoreDetailPage>
    with DataReload<StoreDetailPage> {
  StoreSummary? _summary;
  List<MealRecord> _orders = [];

  @override
  Future<void> reload() async {
    final key = storeKey(widget.storeName);
    final records = (await RecordStore.load())
        .where((r) => r.type == 'delivery' && storeKey(r.store) == key)
        .toList();
    final feedbacks = await FeedbackStore.forStore(widget.storeName);
    final list = buildStoreSummaries(records, feedbacks);
    if (!mounted) return;
    setState(() {
      _summary = list.isEmpty ? null : list.first;
      _orders = records..sort((a, b) => b.date.compareTo(a.date));
    });
  }

  Future<void> _delete(StoreFeedback f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이 평가를 지울까요?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('취소')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('삭제')),
        ],
      ),
    );
    if (ok == true) await FeedbackStore.delete(f.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    final feedbacks = s == null ? <StoreFeedback>[] : s.feedbacks.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.storeName)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => FeedbackWritePage(storeName: widget.storeName)),
        ),
        icon: const Icon(Icons.edit),
        label: const Text('평가 추가'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Card(
            color: kSky,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _miniStat('평균 별점',
                      s == null || s.feedbacks.isEmpty
                          ? '-'
                          : '★ ${s.avgRating.toStringAsFixed(1)}'),
                  _miniStat('주문', '${_orders.length}번'),
                  _miniStat('쓴 돈',
                      won(_orders.fold<int>(0, (a, r) => a + r.amount))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('📝 내 평가 기록',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          if (feedbacks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('아직 평가가 없어요.',
                  style: TextStyle(color: Colors.black45)),
            ),
          ...feedbacks.map((f) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('★' * f.rating + '☆' * (5 - f.rating),
                          style: const TextStyle(color: Colors.amber)),
                      const SizedBox(width: 8),
                      Text(f.reorder ? '👍 또 시킬래' : '🙅 안 시킬래',
                          style: const TextStyle(fontSize: 12)),
                      const Spacer(),
                      Text(f.date,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black45)),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => _delete(f),
                      ),
                    ],
                  ),
                  if (f.menu.isNotEmpty)
                    Text(f.menu,
                        style:
                        const TextStyle(fontWeight: FontWeight.w600)),
                  if (f.tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(f.tags.join('  '),
                          style: const TextStyle(fontSize: 12)),
                    ),
                  if (f.memo.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(f.memo),
                    ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) => Column(
    children: [
      Text(label, style: const TextStyle(color: Colors.black54)),
      const SizedBox(height: 4),
      Text(value,
          style:
          const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    ],
  );
}
