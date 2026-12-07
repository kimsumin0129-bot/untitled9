import 'package:flutter/material.dart';
import '../../models/meal_record.dart';
import '../../models/store_feedback.dart';
import '../../services/feedback_store.dart';
import '../../services/record_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';

/// 피드백 작성 — 목적: "한 줄 평 남기기"
class FeedbackWritePage extends StatefulWidget {
  final MealRecord? record; // 특정 배달 기록에 대한 평가일 때
  final String? storeName; // 가게 상세에서 들어왔을 때
  const FeedbackWritePage({super.key, this.record, this.storeName});

  @override
  State<FeedbackWritePage> createState() => _FeedbackWritePageState();
}

class _FeedbackWritePageState extends State<FeedbackWritePage> {
  late final TextEditingController _storeCtrl;
  late final TextEditingController _menuCtrl;
  final TextEditingController _memoCtrl = TextEditingController();
  int _rating = 0;
  bool _reorder = true;
  final Set<String> _tags = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _storeCtrl = TextEditingController(
        text: widget.record?.store ?? widget.storeName ?? '');
    _menuCtrl = TextEditingController(text: widget.record?.menu ?? '');
  }

  @override
  void dispose() {
    _storeCtrl.dispose();
    _menuCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = _storeCtrl.text.trim();
    if (store.isEmpty) {
      showSnack('가게 이름을 적어 주세요.');
      return;
    }
    if (_rating == 0) {
      showSnack('별점을 눌러 주세요.');
      return;
    }
    setState(() => _saving = true);

    final r = widget.record;
    // 기록에 가게 이름이 없었거나 달랐으면 함께 고쳐 둠
    if (r != null && r.store != store) {
      await RecordStore.update(r.copyWith(store: store));
    }
    await FeedbackStore.add(StoreFeedback(
      storeName: store,
      menu: _menuCtrl.text.trim(),
      date: r?.date ?? dateKey(DateTime.now()),
      recordId: r?.id ?? '',
      rating: _rating,
      reorder: _reorder,
      tags: kFeedbackTags.where(_tags.contains).toList(),
      memo: _memoCtrl.text.trim(),
    ));
    if (!mounted) return;
    Navigator.pop(context);
    showSnack('📝 $store 한 줄 평 저장! 다음에 이 가게를 비교할 때 보여드릴게요.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('✍️ 한 줄 평 쓰기')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _storeCtrl,
            decoration: const InputDecoration(
              labelText: '가게 이름 (필수)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _menuCtrl,
            decoration: const InputDecoration(
              labelText: '먹은 메뉴',
            ),
          ),
          const SizedBox(height: 20),
          const Text('별점', style: TextStyle(fontWeight: FontWeight.bold)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
                  (i) => IconButton(
                onPressed: () => setState(() => _rating = i + 1),
                icon: Icon(i < _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber, size: 38),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('다음에 또 시킬까요?',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('👍 또 시킬래요')),
              ButtonSegment(value: false, label: Text('🙅 다신 안 시켜요')),
            ],
            selected: {_reorder},
            onSelectionChanged: (s) => setState(() => _reorder = s.first),
          ),
          const SizedBox(height: 20),
          const Text('어땠나요? (여러 개 선택)',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kFeedbackTags
                .map((t) => FilterChip(
              label: Text(t),
              selected: _tags.contains(t),
              onSelected: (v) => setState(
                      () => v ? _tags.add(t) : _tags.remove(t)),
            ))
                .toList(),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _memoCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: '나만 보는 메모 (선택)',
              hintText: '예: 떡 양이 줄었음, 다음엔 덜 맵게 주문하기',
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('저장하기'),
          ),
        ),
      ),
    );
  }
}
