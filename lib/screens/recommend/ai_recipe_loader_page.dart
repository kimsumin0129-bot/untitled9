import 'package:flutter/material.dart';
import '../../config/ai_config.dart';
import '../../models/ai_rec.dart';
import '../../models/analysis.dart';
import '../../services/openai_service.dart';
import '../../services/taste_store.dart';
import '../cook/recipe_page.dart';

// ============================================================
// AI 추천 메뉴 → 레시피 바로 보기 (레시피를 받아오는 동안 보여주는 화면)
// ============================================================

class AiRecipeLoaderPage extends StatefulWidget {
  final AiRec rec;
  const AiRecipeLoaderPage({super.key, required this.rec});

  @override
  State<AiRecipeLoaderPage> createState() => _AiRecipeLoaderPageState();
}

class _AiRecipeLoaderPageState extends State<AiRecipeLoaderPage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (openAiKey.isEmpty) {
      setState(() => _error = kMissingKeyMessage);
      return;
    }
    setState(() => _error = null);

    final r = widget.rec;
    final prompt = '''
당신은 요리 초보 대학생에게 레시피를 알려주는 요리 선생님입니다.
메뉴 "${r.menuName}" 1인분을 집에서 직접 만드는 레시피를 작성하세요.
(참고: 예상 재료 원가 약 ${r.estCookPrice}원, 조리 시간 약 ${r.cookTimeMin}분)

규칙:
1. ingredients에는 주재료·부재료만, seasonings에는 조미료를 "양념"으로 묶지 말고 하나하나 분리해서 넣으세요.
2. amount는 1인분에 쓰는 양, buyUnit은 한국 마트에서 파는 최소 묶음 단위, price는 그 묶음 전체 가격.
3. cookUnitPrice는 이번 1인분에 실제로 쓰는 양만큼만 계산한 원가입니다.
4. menuPrice와 deliveryFee는 이 메뉴를 한국 배달앱에서 시켰을 때의 평균 음식값과 배달비로 추정하세요. (아낀 금액 계산용)
5. quickRecipe는 4~6단계. 각 단계는 title(큰 제목), details(세부 절차 문장 배열), tip(팁, 없으면 빈 문자열).
   details에는 불 세기, 시간(분), 크기(cm), 재료·조미료 이름과 양을 구체적으로.

반드시 아래 JSON 형식으로만 응답하세요:
{
  "menuName": "${r.menuName}",
  "menuPrice": 9000,
  "deliveryFee": 3000,
  "deliveryWaitMin": 40,
  "cookUnitPrice": 2500,
  "initialGroceryCost": 12000,
  "cookTimeMin": 15,
  "breakEvenMeals": 2,
  "aiVerdict": "",
  "ingredients": [{"name": "계란", "amount": "2개", "buyUnit": "계란 10구", "price": 3500}],
  "seasonings": [{"name": "간장", "amount": "1큰술", "buyUnit": "진간장 500ml", "price": 3500}],
  "quickRecipe": [{"title": "재료 손질", "details": ["...", "..."], "tip": ""}]
}
''';

    try {
      final decoded = await callOpenAiJson([
        {'type': 'text', 'text': prompt + (await TasteStore.load()).toPrompt()},
      ]);
      final analysis = Analysis.fromJson(decoded);
      if (analysis.recipe.isEmpty) throw Exception('레시피가 비어 있어요.');
      if (!mounted) return;
      // 로딩 화면을 레시피 화면으로 바꿔치기 (뒤로가기 하면 추천 목록으로)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => RecipePage(analysis: analysis)),
      );
    } catch (e) {
      debugPrint('AI recipe error: $e');
      if (!mounted) return;
      setState(() => _error = '레시피를 받아오지 못했어요.\n($e)');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('🍳 ${widget.rec.menuName}')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _error == null
              ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text('${widget.rec.menuName} 레시피를 만드는 중이에요...',
                  textAlign: TextAlign.center),
            ],
          )
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
