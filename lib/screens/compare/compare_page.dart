import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/analysis.dart';
import '../../models/meal_record.dart';
import '../../models/store_feedback.dart';
import '../../services/feedback_store.dart';
import '../../services/record_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import '../../widgets/common_widgets.dart';
import '../cook/cook_checklist_page.dart';

// ============================================================
// 비교 2단계: 결과 + 선택 — 목적: "비교 보고 고르기"
// ============================================================

class ComparePage extends StatefulWidget {
  final Analysis analysis;
  const ComparePage({super.key, required this.analysis});

  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  List<StoreFeedback> _storeFeedbacks = [];

  @override
  void initState() {
    super.initState();
    _loadStoreFeedback();
  }

  Future<void> _loadStoreFeedback() async {
    final list = await FeedbackStore.forStore(widget.analysis.storeName);
    if (!mounted) return;
    setState(() => _storeFeedbacks = list);
  }

  /// [배달 주문 확정] → 되묻기 → 기록 → 기록 탭으로
  Future<void> _confirmDelivery() async {
    final a = widget.analysis;
    final storeCtrl = TextEditingController(text: a.storeName);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                      color: kButter, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Text('🥺', style: TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('진짜 배달 시킬 건가요?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('해 먹으면 ${won(a.savedPerMeal)} 아낄 수 있어요!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SoftBox(
                      color: kButter,
                      radius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('🛵 배달',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                          const SizedBox(height: 4),
                          Text(won(a.deliveryTotal),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SoftBox(
                      color: kMint,
                      radius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('🍳 해 먹기',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                          const SizedBox(height: 4),
                          Text(won(a.cookUnitPrice),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: storeCtrl,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.storefront_outlined),
                  labelText: '가게 이름',
                  helperText: '기록 > 배달 지출 분석에서 한 줄 평을 남길 수 있어요',
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('🍳 아니요, 해 먹을래요',
                      style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('네, 그래도 시킬래요'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;

    await RecordStore.add(MealRecord(
      date: dateKey(DateTime.now()),
      type: 'delivery',
      menu: a.menuName,
      store: storeCtrl.text.trim(),
      amount: a.deliveryTotal,
    ));
    if (!mounted) return;
    goToTab(context, 3,
        message:
        '🛵 ${a.menuName} 배달 ${won(a.deliveryTotal)} 기록! 다 먹고 [배달 지출 분석]에 한 줄 평 남겨주세요.');
  }

  void _startCook() {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => CookChecklistPage(analysis: widget.analysis)),
    );
  }

  /// 상자 안 정보 한 줄 (흰색 둥근 줄, 세로로 쌓임)
  Widget _infoRow(String label, String value) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.75),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, color: Colors.black54)),
        const Spacer(),
        Text(value,
            style:
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    ),
  );

  Widget _storeFeedbackCard() {
    final list = _storeFeedbacks;
    if (list.isEmpty) return const SizedBox.shrink();
    final avg = list.fold<int>(0, (s, f) => s + f.rating) / list.length;
    final last = list.last;
    final warn = !last.reorder;
    return Card(
      color: warn ? kPeach : kSky,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📝 내가 남긴 "${widget.analysis.storeName}" 평가',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('★ ${avg.toStringAsFixed(1)}  (${list.length}번 평가)'),
            if (warn)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('⚠️ 지난번에 "다신 안 시켜요"라고 남겼어요!',
                    style: TextStyle(
                        color: Colors.red, fontWeight: FontWeight.w600)),
              ),
            if (last.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(last.tags.join('  ')),
              ),
            if (last.memo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('"${last.memo}" (${last.date})',
                    style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.analysis;
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: CircleBtn(
              icon: Icons.arrow_back_ios_new_rounded,
              size: 42,
              outlined: true,
              onTap: () => Navigator.pop(context),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text('비교 결과',
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: kInk)),
          const SizedBox(height: 4),
          Text(
            '${a.menuName}${a.storeName.isNotEmpty ? ' · ${a.storeName}' : ''}',
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 16),

          // 배달 상자
          SoftBox(
            color: kButter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                boxHeader(Icons.delivery_dining, '배달 주문 시'),
                const SizedBox(height: 16),
                bigWon(a.deliveryTotal),
                const SizedBox(height: 14),
                _infoRow('🍽️ 음식값', won(a.menuPrice)),
                _infoRow('🛵 배달비', won(a.deliveryFee)),
                _infoRow('⏱️ 대기 시간', '${a.deliveryWaitMin}분'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 해먹기 상자
          SoftBox(
            color: kMint,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                boxHeader(Icons.soup_kitchen_outlined, '직접 해 먹을 때 (1인분)'),
                const SizedBox(height: 16),
                bigWon(a.cookUnitPrice),
                const SizedBox(height: 14),
                _infoRow('⏱️ 조리 시간', '${a.cookTimeMin}분'),
                _infoRow('🛒 첫 장보기', won(a.initialGroceryCost)),
                _infoRow('📈 이득 시점', '${a.breakEvenMeals}끼부터'),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // AI 판정 상자 (사진의 Results 느낌)
          SoftBox(
            color: kGray,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: kSkyDeep, width: 6),
                  ),
                  alignment: Alignment.center,
                  child: const Text('💰', style: TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('한 끼 ${won(a.savedPerMeal)} 절약',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(a.verdict,
                          style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                              height: 1.4)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Pill('🛵 ${won(a.deliveryTotal)}', bg: kButter),
                          Pill('🍳 ${won(a.cookUnitPrice)}', bg: kMint),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          _storeFeedbackCard(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: OutlinedButton(
                    onPressed: _confirmDelivery,
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black26, width: 1.5),
                        textStyle: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    child: const Text('🛵 배달 시킬래요'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: FilledButton(
                    onPressed: _startCook,
                    style: FilledButton.styleFrom(
                        textStyle: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    child: const Text('🍳 해 먹기 도전!'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
