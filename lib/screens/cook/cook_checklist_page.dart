import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/analysis.dart';
import '../../utils/format.dart';
import 'shopping_list_page.dart';

// ============================================================
// 해먹기 1단계: 재료 체크리스트 — 목적: "집에 없는 재료 고르기"
// ============================================================

class CookChecklistPage extends StatefulWidget {
  final Analysis analysis;
  const CookChecklistPage({super.key, required this.analysis});

  @override
  State<CookChecklistPage> createState() => _CookChecklistPageState();
}

class _CookChecklistPageState extends State<CookChecklistPage> {
  late List<Ingredient> _ings;
  late List<Ingredient> _seas;
  late List<bool> _ingChecked;
  late List<bool> _seaChecked;
  final Set<Ingredient> _custom = {};

  @override
  void initState() {
    super.initState();
    _ings = [...widget.analysis.ingredients];
    _seas = [...widget.analysis.seasonings];
    _ingChecked = List<bool>.filled(_ings.length, false, growable: true);
    _seaChecked = List<bool>.filled(_seas.length, false, growable: true);
  }

  void _setAll(bool v) {
    setState(() {
      _ingChecked = List<bool>.filled(_ings.length, v, growable: true);
      _seaChecked = List<bool>.filled(_seas.length, v, growable: true);
    });
  }

  Future<void> _addCustomItem() async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final unitCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    bool isSeasoning = false;

    final Ingredient? item = await showDialog<Ingredient>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('재료 직접 추가'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('🥩 재료')),
                    ButtonSegment(value: true, label: Text('🧂 조미료')),
                  ],
                  selected: {isSeasoning},
                  onSelectionChanged: (s) =>
                      setDlg(() => isSeasoning = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: '재료 이름 (필수)',
                    hintText: '예: 치즈, 참기름',
                  ),
                ),
                TextField(
                  controller: amountCtrl,
                  decoration: const InputDecoration(
                    labelText: '필요량 (선택)',
                    hintText: '예: 1장, 1작은술',
                  ),
                ),
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: '마트 구매 단위 (선택)',
                    hintText: '예: 슬라이스 치즈 10매',
                  ),
                ),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '가격 (선택)',
                    suffixText: '원',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  ctx,
                  Ingredient(
                    name,
                    amountCtrl.text.trim(),
                    toInt(priceCtrl.text),
                    unitCtrl.text.trim(),
                  ),
                );
              },
              child: const Text('추가'),
            ),
          ],
        ),
      ),
    );

    if (item == null || !mounted) return;
    setState(() {
      _custom.add(item);
      if (isSeasoning) {
        _seas.add(item);
        _seaChecked.add(true);
      } else {
        _ings.add(item);
        _ingChecked.add(true);
      }
    });
  }

  void _removeCustom(List<Ingredient> items, List<bool> checked, int i) {
    setState(() {
      _custom.remove(items[i]);
      items.removeAt(i);
      checked.removeAt(i);
    });
  }

  void _done() {
    final toBuyIng = <Ingredient>[];
    final toBuySea = <Ingredient>[];
    for (int i = 0; i < _ings.length; i++) {
      if (_ingChecked[i]) toBuyIng.add(_ings[i]);
    }
    for (int i = 0; i < _seas.length; i++) {
      if (_seaChecked[i]) toBuySea.add(_seas[i]);
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShoppingListPage(
          analysis: widget.analysis,
          ingredients: toBuyIng,
          seasonings: toBuySea,
          customIngredients: _ings.where(_custom.contains).toList(),
          customSeasonings: _seas.where(_custom.contains).toList(),
        ),
      ),
    );
  }

  Widget _section(String title, List<Ingredient> items, List<bool> checked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(title,
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('항목 없음', style: TextStyle(color: Colors.black45)),
          ),
        ...List.generate(items.length, (i) {
          final it = items[i];
          final isCustom = _custom.contains(it);
          final lines = [
            if (it.amount.isNotEmpty) '필요량: ${it.amount}',
            if (it.buyUnit.isNotEmpty)
              '구매: ${it.buyUnit}${it.price > 0 ? ' (약 ${won(it.price)})' : ''}'
            else if (it.price > 0)
              '가격: 약 ${won(it.price)}',
          ];
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Row(
              children: [
                Flexible(child: Text(it.name)),
                if (isCustom)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: kSky,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('직접 추가',
                        style: TextStyle(fontSize: 11, color: Colors.blue)),
                  ),
              ],
            ),
            subtitle: lines.isEmpty ? null : Text(lines.join('\n')),
            secondary: isCustom
                ? IconButton(
              tooltip: '삭제',
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => _removeCustom(items, checked, i),
            )
                : null,
            value: checked[i],
            onChanged: (v) => setState(() => checked[i] = v ?? false),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.analysis;
    return Scaffold(
      appBar: AppBar(title: Text('③ ${a.menuName} 재료 체크')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: kSky,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '🛒 집에 없어서 사야 하는 재료만 체크해 주세요.\n'
                    '목록에 없는 재료는 맨 아래 [+ 재료 직접 추가]로 넣을 수 있어요.',
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                  onPressed: () => _setAll(true), child: const Text('전체 선택')),
              TextButton(
                  onPressed: () => _setAll(false),
                  child: const Text('전체 해제')),
            ],
          ),
          _section('🥩 주재료·부재료', _ings, _ingChecked),
          const Divider(),
          _section('🧂 조미료', _seas, _seaChecked),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _addCustomItem,
            icon: const Icon(Icons.add),
            label: const Text('재료 직접 추가'),
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12)),
          ),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _done,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('체크 완료 → 구매 목록 보기'),
          ),
        ),
      ),
    );
  }
}
