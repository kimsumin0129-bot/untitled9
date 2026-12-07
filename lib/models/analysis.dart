import '../utils/format.dart';

/// 재료 / 조미료 한 개
class Ingredient {
  final String name;
  final String amount; // 레시피 사용량. 예: "2개", "1큰술"
  final int price; // 마트 묶음 단위 가격
  final String buyUnit; // 마트 구매 단위. 예: "계란 10구", "대파 1단"

  Ingredient(this.name, this.amount, this.price, [this.buyUnit = '']);
}

List<Ingredient> parseItems(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .map<Ingredient>((e) {
    if (e is Map) {
      return Ingredient(
        e['name']?.toString() ?? '',
        e['amount']?.toString() ?? '',
        toInt(e['price']),
        e['buyUnit']?.toString() ?? '',
      );
    }
    return Ingredient(e.toString(), '', 0);
  })
      .where((i) => i.name.trim().isNotEmpty)
      .toList();
}

/// 조리 단계 하나 (큰 제목 + 세부 내용)
class RecipeStep {
  final String title;
  final List<String> details;
  final String tip;

  RecipeStep(this.title, this.details, this.tip);
}

List<RecipeStep> parseRecipe(dynamic raw) {
  if (raw is! List) return [];
  return raw.map<RecipeStep>((e) {
    if (e is Map) {
      final d = e['details'];
      return RecipeStep(
        (e['title'] ?? '').toString(),
        d is List ? d.map((x) => x.toString()).toList() : <String>[],
        (e['tip'] ?? '').toString(),
      );
    }
    final s = e.toString().replaceFirst(RegExp(r'^\s*\d+[\.\)]\s*'), '');
    return RecipeStep(s, <String>[], '');
  }).toList();
}

/// AI 분석 결과
class Analysis {
  final String menuName;
  final String storeName; // 배달 가게 이름
  final int menuPrice;
  final int deliveryFee;
  final int deliveryWaitMin;
  final int cookUnitPrice;
  final int initialGroceryCost;
  final int cookTimeMin;
  final int breakEvenMeals;
  final String verdict;
  final List<Ingredient> ingredients;
  final List<Ingredient> seasonings;
  final List<RecipeStep> recipe;

  Analysis({
    required this.menuName,
    required this.storeName,
    required this.menuPrice,
    required this.deliveryFee,
    required this.deliveryWaitMin,
    required this.cookUnitPrice,
    required this.initialGroceryCost,
    required this.cookTimeMin,
    required this.breakEvenMeals,
    required this.verdict,
    required this.ingredients,
    required this.seasonings,
    required this.recipe,
  });

  /// 배달 총액 = 음식값 + 배달비
  int get deliveryTotal => menuPrice + deliveryFee;

  /// 한 끼 해먹으면 아끼는 금액
  int get savedPerMeal {
    final diff = deliveryTotal - cookUnitPrice;
    return diff > 0 ? diff : 0;
  }

  factory Analysis.fromJson(Map<String, dynamic> j,
      {int? feeOverride, String? storeOverride}) {
    final ings = parseItems(j['ingredients'] ?? j['groceryChecklist']);
    final seas = parseItems(j['seasonings']);
    final bundleSum =
    [...ings, ...seas].fold<int>(0, (s, it) => s + it.price);
    return Analysis(
      menuName: j['menuName']?.toString() ?? '메뉴',
      storeName: (storeOverride != null && storeOverride.isNotEmpty)
          ? storeOverride
          : (j['storeName']?.toString() ?? ''),
      menuPrice: toInt(j['menuPrice'] ?? j['deliveryPrice']),
      deliveryFee: feeOverride ?? toInt(j['deliveryFee']),
      deliveryWaitMin: toInt(j['deliveryWaitMin']),
      cookUnitPrice: toInt(j['cookUnitPrice']),
      initialGroceryCost:
      bundleSum > 0 ? bundleSum : toInt(j['initialGroceryCost']),
      cookTimeMin: toInt(j['cookTimeMin']),
      breakEvenMeals: toInt(j['breakEvenMeals']),
      verdict: j['aiVerdict']?.toString() ?? '',
      ingredients: ings,
      seasonings: seas,
      recipe: parseRecipe(j['quickRecipe']),
    );
  }
}
