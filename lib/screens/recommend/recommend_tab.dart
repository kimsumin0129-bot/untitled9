import 'package:flutter/material.dart';
import '../../config/ai_config.dart';
import '../../config/theme.dart';
import '../../models/ai_rec.dart';
import '../../models/meal_record.dart';
import '../../models/menu_stat.dart';
import '../../services/openai_service.dart';
import '../../services/record_store.dart';
import '../../services/taste_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import 'ai_recipe_loader_page.dart';

// ============================================================
// 탭 1. AI 메뉴 추천 — 목적: "오늘 뭐 해먹을지 정하기"
// ============================================================

class RecommendTab extends StatefulWidget {
  const RecommendTab({super.key});

  @override
  State<RecommendTab> createState() => _RecommendTabState();
}

class _RecommendTabState extends State<RecommendTab>
    with DataReload<RecommendTab> {
  final TextEditingController _conditionCtrl = TextEditingController();
  List<MealRecord> _records = [];
  List<AiRec> _aiRecs = [];
  bool _loading = false;
  String? _error;

  /// 이 일수 이상 안 해먹었으면 "오랜만에" 목록에 넣음
  static const int kForgottenDays = 14;

  @override
  Future<void> reload() async {
    final r = await RecordStore.load();
    if (!mounted) return;
    setState(() => _records = r);
  }

  @override
  void dispose() {
    _conditionCtrl.dispose();
    super.dispose();
  }

  String _statLines(List<MenuStat> l) => l.isEmpty
      ? '(없음)'
      : l
      .map((s) =>
  '- ${s.menu}: ${s.count}회, 마지막 ${s.lastDate} (${daysSince(s.lastDate)}일 전)')
      .join('\n');

  Future<void> _askAi() async {
    if (openAiKey.isEmpty) {
      showSnack(kMissingKeyMessage);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    final cooks = menuStats(_records, 'cook')
      ..sort((a, b) => b.count.compareTo(a.count));
    final deliveries = menuStats(_records, 'delivery')
      ..sort((a, b) => b.count.compareTo(a.count));
    final condition = _conditionCtrl.text.trim();

    final prompt = '''
당신은 자취하는 대학생의 식단 코치입니다. 아래 식사 기록을 보고 오늘 "직접 해 먹을" 메뉴 4개를 추천하세요.
오늘 날짜: ${dateKey(DateTime.now())}

[직접 해 먹은 기록]
${_statLines(cooks.take(15).toList())}

[배달 시킨 기록]
${_statLines(deliveries.take(15).toList())}

[오늘 조건]
${condition.isEmpty ? '(없음)' : condition}

규칙:
1. 가능하면 아래 4가지 유형을 하나씩 섞으세요.
   - "frequent": 자주 해 먹어서 실패 없는 메뉴
   - "forgotten": 예전엔 해 먹었는데 최근 $kForgottenDays일 이상 안 먹은 메뉴
   - "swap": 자주 배달시키는 메뉴를 집에서 해 먹는 버전
   - "new": 기록과 비슷한 취향이지만 아직 안 해본 새 메뉴
   기록이 없어서 만들 수 없는 유형은 "new"로 채우세요.
2. 1인분 재료비가 저렴하고 30분 안에 만들 수 있는 메뉴 위주로 고르세요.
3. 오늘 조건이 있으면 반드시 반영하세요.
4. reason은 기록을 근거로 왜 추천하는지 한두 문장으로 (예: "3주 전에 마지막으로 해 먹었어요").
5. estCookPrice는 1인분 재료 원가(원), cookTimeMin은 조리 시간(분).

반드시 아래 JSON 형식으로만 응답하세요:
{
  "recommendations": [
    {"menuName": "김치볶음밥", "type": "forgotten", "reason": "...", "estCookPrice": 2500, "cookTimeMin": 15}
  ]
}
''';

    try {
      final res = await callOpenAiJson([
        {'type': 'text', 'text': prompt + (await TasteStore.load()).toPrompt()},
      ]);
      final raw = res['recommendations'];
      final list = raw is List
          ? raw
          .whereType<Map>()
          .map((m) => AiRec.fromJson(m))
          .where((r) => r.menuName.trim().isNotEmpty)
          .toList()
          : <AiRec>[];
      if (list.isEmpty) throw Exception('추천 결과가 비어 있어요.');
      if (!mounted) return;
      setState(() => _aiRecs = list);
    } catch (e) {
      debugPrint('Recommend error: $e');
      if (!mounted) return;
      setState(() => _error = '추천을 받지 못했어요. 다시 시도해 주세요.\n($e)');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _sectionTitle(String t, [String? sub]) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t,
            style:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        if (sub != null)
          Text(sub,
              style: const TextStyle(fontSize: 12, color: Colors.black45)),
      ],
    ),
  );

  Widget _aiCard(AiRec r) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AiRecipeLoaderPage(rec: r)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(kRecTypeLabel[r.type] ?? '✨ 추천',
                        style: TextStyle(fontSize: 12, color: primary)),
                  ),
                  const Spacer(),
                  if (r.estCookPrice > 0)
                    Text('약 ${won(r.estCookPrice)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.teal)),
                  if (r.cookTimeMin > 0)
                    Text(' · ${r.cookTimeMin}분',
                        style: const TextStyle(color: Colors.black54)),
                ],
              ),
              const SizedBox(height: 8),
              Text(r.menuName,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(r.reason, style: const TextStyle(height: 1.4)),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text('눌러서 레시피 보기 >',
                    style: TextStyle(fontSize: 12, color: primary)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final noHistory = menuStats(_records, 'cook').isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('💡 오늘 뭐 해먹지?')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // AI 추천
          Card(
            color: kSky,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('🤖 내 기록 기반 AI 추천',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    noHistory
                        ? '아직 기록이 없어서 자취생 인기 메뉴로 추천해 드려요.'
                        : '자주 해먹은 메뉴, 오랜만인 메뉴, 배달 대신 해먹을 메뉴를 골라 드려요.',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _conditionCtrl,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      labelText: '오늘 조건 (선택)',
                      hintText: '예: 냉장고에 계란·김치 있음 / 10분 안에',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _loading ? null : _askAi,
                    icon: _loading
                        ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.auto_awesome),
                    label: Text(_loading ? '추천 고르는 중...' : 'AI 추천 받기'),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (_aiRecs.isNotEmpty) ...[
            _sectionTitle('✨ AI가 고른 오늘의 메뉴', '누르면 바로 레시피를 볼 수 있어요'),
            ..._aiRecs.map(_aiCard),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
