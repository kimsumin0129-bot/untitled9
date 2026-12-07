import 'package:flutter/material.dart';
import '../../config/ai_config.dart';
import '../../config/theme.dart';
import '../../models/analysis.dart';
import '../../models/meal_record.dart';
import '../../services/openai_service.dart';
import '../../services/record_store.dart';
import '../../services/taste_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';

// ============================================================
// 해먹기 3단계: 레시피 — 목적: "요리하고 완료 기록"
// ============================================================

class RecipePage extends StatefulWidget {
  final Analysis analysis;
  final List<Ingredient> customIngredients;
  final List<Ingredient> customSeasonings;

  const RecipePage({
    super.key,
    required this.analysis,
    this.customIngredients = const [],
    this.customSeasonings = const [],
  });

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  late List<RecipeStep> _recipe;
  late List<Ingredient> _ingredients;
  late List<Ingredient> _seasonings;
  late int _cookTimeMin;
  bool _loading = false;
  String? _error;

  bool get _hasCustom =>
      widget.customIngredients.isNotEmpty || widget.customSeasonings.isNotEmpty;

  List<String> get _customNames => [
    ...widget.customIngredients.map((e) => e.name),
    ...widget.customSeasonings.map((e) => e.name),
  ];

  Set<String> get _customNameSet => _customNames.toSet();

  @override
  void initState() {
    super.initState();
    final a = widget.analysis;
    _recipe = a.recipe;
    _ingredients = [...a.ingredients, ...widget.customIngredients];
    _seasonings = [...a.seasonings, ...widget.customSeasonings];
    _cookTimeMin = a.cookTimeMin;
    if (_hasCustom) _regenerateRecipe();
  }

  String _itemLine(Ingredient it, bool custom) =>
      '- ${it.name}${it.amount.isNotEmpty ? ' (${it.amount})' : ' (양 미정)'}'
          '${custom ? ' ← 사용자가 직접 추가' : ''}';

  Future<void> _regenerateRecipe() async {
    if (openAiKey.isEmpty) {
      setState(() => _error = 'API 키가 없어서 기존 레시피를 보여드려요.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final a = widget.analysis;
    final customSet = _customNameSet;
    final ingText = _ingredients
        .map((e) => _itemLine(e, customSet.contains(e.name)))
        .join('\n');
    final seaText = _seasonings
        .map((e) => _itemLine(e, customSet.contains(e.name)))
        .join('\n');

    final prompt = '''
당신은 요리 초보 대학생에게 레시피를 알려주는 요리 선생님입니다.
메뉴 "${a.menuName}" 1인분 레시피를 아래 재료·조미료를 "모두" 사용해서 다시 작성하세요.
특히 "사용자가 직접 추가"한 재료는 반드시 레시피 단계 안에 자연스럽게 넣어야 합니다
(언제, 어떻게, 얼마나 넣는지 구체적으로).

[주재료·부재료]
$ingText

[조미료]
$seaText

규칙:
- quickRecipe는 4~6단계. 각 단계는 title(큰 제목), details(세부 절차 문장 배열), tip(팁, 없으면 빈 문자열).
- details에는 불 세기, 시간(분), 크기(cm), 재료·조미료 이름과 양을 구체적으로.
- "양 미정"인 재료는 1인분에 알맞은 양을 정해서 amounts에 적으세요.
- 기존 원래 레시피 맛은 유지하되, 추가 재료가 어울리게 조리 순서를 조정하세요.

반드시 아래 JSON 형식으로만 응답하세요:
{
  "cookTimeMin": 15,
  "amounts": [{"name": "치즈", "amount": "1장"}],
  "quickRecipe": [
    {"title": "재료 손질", "details": ["...", "..."], "tip": ""}
  ]
}
''';

    try {
      final res = await callOpenAiJson([
        {'type': 'text', 'text': prompt + (await TasteStore.load()).toPrompt()},
      ]);
      final newRecipe = parseRecipe(res['quickRecipe']);
      if (newRecipe.isEmpty) throw Exception('레시피가 비어 있어요.');

      final Map<String, String> amounts = {};
      final rawAmounts = res['amounts'];
      if (rawAmounts is List) {
        for (final m in rawAmounts) {
          if (m is Map && m['name'] != null) {
            amounts[m['name'].toString()] = (m['amount'] ?? '').toString();
          }
        }
      }
      Ingredient fill(Ingredient it) =>
          it.amount.isEmpty && (amounts[it.name] ?? '').isNotEmpty
              ? Ingredient(it.name, amounts[it.name]!, it.price, it.buyUnit)
              : it;

      if (!mounted) return;
      setState(() {
        _recipe = newRecipe;
        _ingredients = _ingredients.map(fill).toList();
        _seasonings = _seasonings.map(fill).toList();
        final t = toInt(res['cookTimeMin']);
        if (t > 0) _cookTimeMin = t;
      });
    } catch (e) {
      debugPrint('Recipe regenerate error: $e');
      if (!mounted) return;
      setState(() => _error = '레시피 다시 만들기에 실패해서 기존 레시피를 보여드려요.\n($e)');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _complete() async {
    final a = widget.analysis;
    await RecordStore.add(MealRecord(
      date: dateKey(DateTime.now()),
      type: 'cook',
      menu: a.menuName,
      amount: a.cookUnitPrice,
      saved: a.savedPerMeal,
    ));
    if (!mounted) return;
    goToTab(context, 3,
        message: '🍳 ${a.menuName} 해 먹기 성공! ${won(a.savedPerMeal)} 아꼈어요.');
  }

  Widget _amountRow(Ingredient it, bool custom) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(custom ? '${it.name} ✨' : it.name,
                style: TextStyle(
                    color: custom ? Colors.blue.shade700 : null,
                    fontWeight: custom ? FontWeight.w600 : null)),
          ),
          Text(it.amount.isEmpty ? '-' : it.amount,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _stepCard(int no, RecipeStep step) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: primary,
                  child: Text('$no',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(step.title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            if (step.details.isNotEmpty) const SizedBox(height: 10),
            for (int j = 0; j < step.details.length; j++)
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text('$no-${j + 1}',
                          style: TextStyle(
                              color: primary, fontWeight: FontWeight.w600)),
                    ),
                    Expanded(
                      child: Text(step.details[j],
                          style: const TextStyle(height: 1.4)),
                    ),
                  ],
                ),
              ),
            if (step.tip.trim().isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kButter,
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                Text('💡 ${step.tip}', style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.analysis;
    final customSet = _customNameSet;

    return Scaffold(
      appBar: AppBar(title: Text('⑤ ${a.menuName} 레시피')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_hasCustom && !_loading && _error == null)
            Card(
              color: kSky,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    '✨ 직접 추가한 재료(${_customNames.join(', ')})를 넣어서 레시피를 다시 만들었어요.'),
              ),
            ),
          if (_error != null)
            Card(
              color: kButter,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_error!),
                    if (openAiKey.isNotEmpty)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _regenerateRecipe,
                          icon: const Icon(Icons.refresh),
                          label: const Text('다시 시도'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const Text('📋 재료·조미료 계량표 (1인분)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🥩 재료',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black54)),
                  if (_ingredients.isEmpty) const Text('정보 없음'),
                  ..._ingredients
                      .map((it) => _amountRow(it, customSet.contains(it.name))),
                  const Divider(),
                  const Text('🧂 조미료',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.black54)),
                  if (_seasonings.isEmpty) const Text('정보 없음'),
                  ..._seasonings
                      .map((it) => _amountRow(it, customSet.contains(it.name))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('👩‍🍳 조리 순서 (약 $_cookTimeMin분)',
              style:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (_loading)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                      '추가한 재료(${_customNames.join(', ')})를 반영해서\n레시피를 다시 만드는 중이에요...',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else ...[
            if (_recipe.isNotEmpty)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (int i = 0; i < _recipe.length; i++) ...[
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('${i + 1}. ${_recipe[i].title}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                    if (i < _recipe.length - 1)
                      const Icon(Icons.arrow_forward,
                          size: 14, color: Colors.black38),
                  ],
                ],
              ),
            const SizedBox(height: 10),
            for (int i = 0; i < _recipe.length; i++)
              _stepCard(i + 1, _recipe[i]),
          ],
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _loading ? null : _complete,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: Text('조리 완료! (${won(a.savedPerMeal)} 아끼기 기록)'),
          ),
        ),
      ),
    );
  }
}
