import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/meal_record.dart';
import '../../models/store_summary.dart';
import '../../services/feedback_store.dart';
import '../../services/record_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import '../../widgets/common_widgets.dart';
import 'feedback_write_page.dart';
import 'store_detail_page.dart';

// ============================================================
// 배달 지출 분석 (기록 탭의 배달 지출 상자를 누르면 열림)
// ============================================================

/// 어디서든 배달 지출 분석 화면 열기
void openDeliveryAnalysis(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const DeliveryAnalysisPage()),
);

class DeliveryAnalysisPage extends StatefulWidget {
  const DeliveryAnalysisPage({super.key});

  @override
  State<DeliveryAnalysisPage> createState() => _DeliveryAnalysisPageState();
}

class _DeliveryAnalysisPageState extends State<DeliveryAnalysisPage>
    with DataReload<DeliveryAnalysisPage> {
  List<MealRecord> _pending = [];
  List<StoreSummary> _stores = [];
  int _monthSpent = 0;
  int _monthCount = 0;

  @override
  Future<void> reload() async {
    final records = await RecordStore.load();
    final feedbacks = await FeedbackStore.load();
    final done = feedbacks.map((f) => f.recordId).toSet();
    final pending = records
        .where((r) =>
    r.type == 'delivery' &&
        !done.contains(r.id) &&
        daysSince(r.date) <= 30)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final now = DateTime.now();
    final prefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final monthDel = records
        .where((r) => r.type == 'delivery' && r.date.startsWith(prefix));

    if (!mounted) return;
    setState(() {
      _pending = pending;
      _stores = buildStoreSummaries(records, feedbacks);
      _monthSpent = monthDel.fold<int>(0, (s, r) => s + r.amount);
      _monthCount = monthDel.length;
    });
  }

  void _write({MealRecord? record}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FeedbackWritePage(record: record)),
    );
  }

  /// 가게 카드: 이름 / 별점·주문수·쓴 돈 / 한 줄 평
  Widget _storeCard(StoreSummary s) {
    final last = s.latest;
    final oneLine = last == null
        ? '아직 한 줄 평이 없어요'
        : (last.memo.isNotEmpty
        ? '"${last.memo}"'
        : (last.tags.isNotEmpty ? last.tags.join('  ') : '메모 없음'));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftBox(
        color: kGray,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StoreDetailPage(storeName: s.name)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(s.name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                if (last != null)
                  Pill(last.reorder ? '👍 또 시킬래' : '🙅 안 시킬래',
                      bg: last.reorder ? kMint : kPeach),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (s.feedbacks.isNotEmpty)
                  '★ ${s.avgRating.toStringAsFixed(1)}',
                if (s.orders > 0) '주문 ${s.orders}번 · ${won(s.spent)}',
              ].join('   '),
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Text(oneLine,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontStyle: last != null && last.memo.isNotEmpty
                        ? FontStyle.italic
                        : FontStyle.normal,
                    color: last == null ? Colors.black45 : kInk)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avg = _monthCount == 0 ? 0 : (_monthSpent / _monthCount).round();
    final noAgain =
        _stores.where((s) => s.latest != null && !s.latest!.reorder).length;

    return Scaffold(
      appBar: AppBar(title: const Text('📊 배달 지출 분석')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _write(),
        icon: const Icon(Icons.edit),
        label: const Text('한 줄 평 쓰기'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          // 이번 달 배달 요약
          SoftBox(
            color: kButter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                boxHeader(Icons.delivery_dining, '이번 달 배달 지출'),
                const SizedBox(height: 14),
                bigWon(_monthSpent),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill('$_monthCount번 주문'),
                    Pill('한 번에 평균 ${won(avg)}'),
                    if (noAgain > 0) Pill('🙅 안 시킬 가게 $noAgain곳'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_pending.isNotEmpty) ...[
            Text('✍️ 한 줄 평을 기다리는 주문 (${_pending.length})',
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ..._pending.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SoftBox(
                color: kSky,
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                child: Row(
                  children: [
                    const Text('🛵', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.menu,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700)),
                          Text(
                              '${r.store.isEmpty ? '가게 미입력' : r.store} · ${r.date}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => _write(record: r),
                      child: const Text('쓰기'),
                    ),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 16),
          ],

          const Text('🏪 가게별 한 줄 평',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (_stores.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                '아직 기록된 배달집이 없어요.\n배달을 기록하거나 한 줄 평을 남기면 여기에 쌓여요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black45),
              ),
            ),
          ..._stores.map(_storeCard),
        ],
      ),
    );
  }
}
