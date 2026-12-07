import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/analysis.dart';
import '../../utils/format.dart';
import 'recipe_page.dart';

// ============================================================
// 해먹기 2단계: 구매 목록 — 목적: "장보기"
// ============================================================

class ShoppingListPage extends StatelessWidget {
  final Analysis analysis;
  final List<Ingredient> ingredients;
  final List<Ingredient> seasonings;
  final List<Ingredient> customIngredients;
  final List<Ingredient> customSeasonings;

  const ShoppingListPage({
    super.key,
    required this.analysis,
    required this.ingredients,
    required this.seasonings,
    this.customIngredients = const [],
    this.customSeasonings = const [],
  });

  @override
  Widget build(BuildContext context) {
    final all = [...ingredients, ...seasonings];
    final total = all.fold<int>(0, (sum, it) => sum + it.price);

    Widget tile(Ingredient it) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.shopping_basket_outlined),
      title: Text(it.buyUnit.isNotEmpty ? it.buyUnit : it.name,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle:
      it.amount.isEmpty ? null : Text('이번 요리에 쓰는 양: ${it.amount}'),
      trailing: Text(it.price > 0 ? '약 ${won(it.price)}' : '',
          style: const TextStyle(fontWeight: FontWeight.bold)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('④ 장보기 목록')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (all.isEmpty)
            Card(
              color: kMint,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text('🎉 살 재료가 없어요! 집에 있는 재료로 바로 요리할 수 있어요.'),
              ),
            )
          else ...[
            Card(
              color: kMint,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('예상 장보기 비용'),
                    const SizedBox(height: 4),
                    Text(won(total),
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.teal)),
                    const SizedBox(height: 4),
                    Text('총 ${all.length}개 품목',
                        style: const TextStyle(color: Colors.black54)),
                  ],
                ),
              ),
            ),
            if (ingredients.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('🥩 주재료·부재료',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ...ingredients.map(tile),
            ],
            if (seasonings.isNotEmpty) ...[
              const Divider(),
              const Text('🧂 조미료',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ...seasonings.map(tile),
            ],
            const SizedBox(height: 8),
            const Text(
                '※ 마트에서 파는 묶음 단위(계란 10구, 대파 1단 등) 기준 가격이에요.\n'
                    '※ 가격은 AI가 추정한 대략적인 금액이에요.',
                style: TextStyle(fontSize: 12, color: Colors.black45)),
          ],
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => RecipePage(
                    analysis: analysis,
                    customIngredients: customIngredients,
                    customSeasonings: customSeasonings,
                  )),
            ),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: const Text('장보기 완료 → 레시피 보기'),
          ),
        ),
      ),
    );
  }
}
