import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/ai_config.dart';
import '../../models/analysis.dart';
import '../../services/openai_service.dart';
import '../../services/taste_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import 'compare_page.dart';

// ============================================================
// 탭 1. 비교 분석하기 (비교 1단계: 입력) — 목적: "주문 정보 넣기"
// ============================================================

class AnalyzeInputPage extends StatefulWidget {
  final String? initialMenu; // AI 추천에서 넘어올 때 메뉴명 미리 채움
  final bool asTab; // 하단 탭(비교 분석하기)으로 쓰일 때 true
  const AnalyzeInputPage({super.key, this.initialMenu, this.asTab = false});

  @override
  State<AnalyzeInputPage> createState() => _AnalyzeInputPageState();
}

class _AnalyzeInputPageState extends State<AnalyzeInputPage> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _menuController;
  final TextEditingController _storeController = TextEditingController();
  final TextEditingController _feeController = TextEditingController();

  File? _selectedImage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _menuController = TextEditingController(text: widget.initialMenu ?? '');
  }

  @override
  void dispose() {
    _menuController.dispose();
    _storeController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _selectedImage = File(image.path));
    }
  }

  Future<void> _analyzeCost() async {
    if (openAiKey.isEmpty) {
      showSnack(kMissingKeyMessage);
      return;
    }
    if (_selectedImage == null && _menuController.text.trim().isEmpty) {
      showSnack('배달 캡처 이미지를 선택하거나 메뉴명을 입력해 주세요.');
      return;
    }

    final feeText = _feeController.text.trim();
    final int? feeOverride = feeText.isEmpty ? null : toInt(feeText);
    final storeText = _storeController.text.trim();

    setState(() => _isLoading = true);

    try {
      final prompt = '''
당신은 1인 가구 대학생의 합리적 식비 선택을 돕는 AI 재무·요리 분석가입니다.
입력된 배달 주문 캡처 이미지 또는 텍스트 메뉴를 분석하여 [배달 선택 시]와 [직접 조리 선택 시]의 기회비용을 비교하세요.

규칙:
1. menuPrice는 음식값만, deliveryFee는 배달비(배달팁)만 따로 적으세요.
   캡처에 배달팁이 보이면 그 금액을, 없으면 한국 배달앱 평균 수준(약 3000원)으로 추정하세요.
2. storeName은 캡처에 보이는 가게 이름을 적으세요. 보이지 않으면 빈 문자열("")로 두세요.
3. 배달 총액(음식값+배달비)과 해먹기 비용을 비교해서 aiVerdict를 작성하세요.
4. ingredients에는 주재료·부재료(고기, 채소, 떡, 면 등)만 넣으세요.
5. seasonings에는 조미료를 절대 "양념"으로 묶지 말고 하나하나 분리해서 넣으세요.
   예: 간장, 소금, 설탕, 고추장, 고춧가루, 다진 마늘, 참기름, 후추, 다시다, 굴소스 등.
6. 가격은 반드시 "한국 마트에서 실제로 살 수 있는 최소 묶음 단위" 기준으로 적으세요.
   - amount: 이 요리 1인분에 실제로 쓰는 양 (예: "2개", "1/2대", "1큰술")
   - buyUnit: 마트에서 파는 묶음 단위 (예: 계란 → "계란 10구", 대파 → "대파 1단",
     양파 → "양파 1.5kg 망", 돼지고기 → "앞다리살 500g 팩", 간장 → "진간장 500ml",
     다시다 → "다시다 100g", 소금 → "꽃소금 500g")
   - price: buyUnit 묶음 전체의 가격. 계란 1알처럼 낱개로 살 수 없는 단위로 계산하지 마세요.
7. initialGroceryCost는 모든 재료·조미료 price(묶음 가격)의 합입니다.
   cookUnitPrice는 묶음 중 이번 1인분에 실제로 쓰는 양만큼만 나눠 계산한 1인분 원가입니다.
   (예: 계란 10구 3500원 중 2개 사용 → 700원)
   breakEvenMeals는 묶음으로 산 재료를 다 쓰려면 몇 끼를 해 먹어야 하는지, 그리고 그때 배달 대비 얼마나 이득인지 기준으로 판단하세요.
8. quickRecipe는 요리 초보도 따라 할 수 있게 자세히 쓰되, 단계별로 나누세요.
   - title: 단계의 큰 제목 (예: "재료 손질", "양념장 만들기", "볶기", "마무리")
   - details: 그 단계의 세부 절차를 한 문장씩 배열로. 불 세기(약불/중불/강불), 시간(분), 크기(cm), 조미료 이름과 양을 구체적으로.
   - tip: 실패하지 않는 팁이나 주의사항 한 문장 (없으면 빈 문자열)
   - 보통 4~6단계로 구성하세요.

반드시 아래 JSON 형식으로만 응답하세요:
{
  "menuName": "추출된 대표 메뉴명",
  "storeName": "엽기떡볶이 OO점",
  "menuPrice": 18000,
  "deliveryFee": 3000,
  "deliveryWaitMin": 40,
  "cookUnitPrice": 3200,
  "initialGroceryCost": 12000,
  "cookTimeMin": 15,
  "breakEvenMeals": 2,
  "aiVerdict": "2끼 이상 해 먹으면 초기 장보기 비용이 상쇄되며, 남은 재료로 볶음밥 활용이 가능합니다.",
  "ingredients": [
    {"name": "떡볶이 떡", "amount": "200g", "buyUnit": "떡볶이 떡 500g", "price": 2500},
    {"name": "어묵", "amount": "2장", "buyUnit": "사각어묵 6장 팩", "price": 2000},
    {"name": "계란", "amount": "2개", "buyUnit": "계란 10구", "price": 3500},
    {"name": "대파", "amount": "1/2대", "buyUnit": "대파 1단", "price": 2500}
  ],
  "seasonings": [
    {"name": "고추장", "amount": "2큰술", "buyUnit": "고추장 500g", "price": 5000},
    {"name": "고춧가루", "amount": "1큰술", "buyUnit": "고춧가루 200g", "price": 6000},
    {"name": "설탕", "amount": "1큰술", "buyUnit": "백설탕 1kg", "price": 2500},
    {"name": "간장", "amount": "1큰술", "buyUnit": "진간장 500ml", "price": 3500},
    {"name": "다시다", "amount": "1작은술", "buyUnit": "다시다 100g", "price": 3000}
  ],
  "quickRecipe": [
    {
      "title": "재료 손질",
      "details": [
        "떡볶이 떡 200g을 찬물에 5분간 담가 불린다.",
        "어묵 2장을 한 입 크기(약 3cm)로 썬다.",
        "대파 1/2대를 어슷하게 썬다."
      ],
      "tip": "굳은 떡은 끓는 물에 30초 데치면 부드러워져요."
    },
    {
      "title": "양념장 만들기",
      "details": [
        "그릇에 고추장 2큰술, 고춧가루 1큰술, 설탕 1큰술, 간장 1큰술, 다시다 1작은술을 넣는다.",
        "숟가락으로 덩어리 없이 잘 섞는다."
      ],
      "tip": ""
    },
    {
      "title": "끓이기",
      "details": [
        "냄비에 물 300ml를 붓고 강불로 끓인다.",
        "물이 끓으면 양념장을 넣고 풀어준다.",
        "떡과 어묵을 넣고 중불에서 7분간 저어가며 졸인다."
      ],
      "tip": "바닥에 눌어붙지 않게 자주 저어주세요."
    },
    {
      "title": "마무리",
      "details": [
        "대파를 넣고 1분 더 끓인다.",
        "국물이 걸쭉해지면 불을 끄고 그릇에 담는다."
      ],
      "tip": ""
    }
  ]
}

사용자 추가 입력 텍스트: "${_menuController.text}"
사용자가 입력한 가게 이름: "${storeText.isEmpty ? '없음' : storeText}"
사용자가 입력한 배달비: "${feeText.isEmpty ? '없음' : feeText}"
''';

      final List<Map<String, dynamic>> content = [
        {'type': 'text', 'text': prompt + (await TasteStore.load()).toPrompt()},
      ];
      if (_selectedImage != null) {
        final b64 = base64Encode(await _selectedImage!.readAsBytes());
        content.add({
          'type': 'image_url',
          'image_url': {'url': 'data:image/jpeg;base64,$b64'},
        });
      }

      final decoded = await callOpenAiJson(content);
      final analysis = Analysis.fromJson(decoded,
          feeOverride: feeOverride, storeOverride: storeText);
      if (!mounted) return;
      // 결과는 별도 화면에서 보여줌
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ComparePage(analysis: analysis)),
      );
    } catch (e) {
      debugPrint('OpenAI API Error: $e');
      showSnack('API 오류: $e', seconds: 6);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.asTab,
        title: Text(widget.asTab ? '🔍 비교 분석하기' : '① 주문 정보 입력'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('배달앱 캡처를 올리거나, 메뉴 이름만 적어도 돼요.',
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isLoading ? null : _pickImage,
            icon: const Icon(Icons.photo_library),
            label: Text(_selectedImage == null
                ? '장바구니/주문 내역 캡처 업로드'
                : '캡처 선택 완료 (변경하려면 클릭)'),
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          if (_selectedImage != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child:
              Image.file(_selectedImage!, height: 180, fit: BoxFit.cover),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _menuController,
            decoration: const InputDecoration(
              labelText: '메뉴명 (예: 엽기떡볶이 18000원)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _storeController,
            decoration: const InputDecoration(
              labelText: '가게 이름 (선택)',
              helperText: '적어두면 내가 남긴 한 줄 평을 함께 보여드려요',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _feeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '배달비 (선택, 예: 3500)',
              helperText: '비워두면 캡처에서 읽거나 AI가 평균 배달비로 추정해요',
              suffixText: '원',
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _isLoading ? null : _analyzeCost,
            icon: _isLoading
                ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.analytics),
            label: Text(_isLoading ? 'AI가 비교하는 중...' : 'AI로 비교하기'),
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
        ),
      ),
    );
  }
}
