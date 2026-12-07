import 'package:flutter/material.dart';
import '../../services/taste_store.dart';
import '../../state/app_state.dart';

/// 입맛 반영 화면 — 목적: "AI에게 내 입맛을 한 번에 알려주기"
class TastePage extends StatefulWidget {
  const TastePage({super.key});

  @override
  State<TastePage> createState() => _TastePageState();
}

class _TastePageState extends State<TastePage> {
  final TextEditingController _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    TasteStore.load().then((t) {
      if (mounted) _ctrl.text = t.note;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await TasteStore.save(_ctrl.text);
    if (!mounted) return;
    Navigator.pop(context);
    showSnack(_ctrl.text.trim().isEmpty
        ? '입맛 메모를 비웠어요.'
        : '🧂 저장! 다음 레시피부터 반영할게요.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🧂 입맛 반영')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('AI에게 말하듯이 적어 주세요.\n레시피를 만들 때마다 이 내용을 참고해요.',
              style: TextStyle(color: Colors.black54, height: 1.4)),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            minLines: 8,
            maxLines: 14,
            decoration: const InputDecoration(
              hintText: '예)\n'
                  '나는 짜게 먹는 걸 좋아해. 지난번 김치볶음밥은 너무 싱거웠어.\n'
                  '맵기는 신라면 정도로 해줘.\n'
                  '오이랑 고수는 빼줘.',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: _save,
              child: const Text('저장하기'),
            ),
          ),
        ),
      ),
    );
  }
}
