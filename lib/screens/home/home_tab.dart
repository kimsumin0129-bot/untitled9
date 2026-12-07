import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../services/feedback_store.dart';
import '../../services/record_store.dart';
import '../../state/app_state.dart';
import '../../utils/format.dart';
import '../../widgets/common_widgets.dart';
import '../delivery/delivery_analysis_page.dart';

// ============================================================
// 탭 0. 홈 — 목적: "이번 달 요약 + 바로가기"
// ============================================================

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with DataReload<HomeTab> {
  int _monthDeliverySpent = 0;
  int _monthSaved = 0;
  int _cookCount = 0;
  int _deliveryCount = 0;
  int _pendingFeedback = 0;

  @override
  Future<void> reload() async {
    final records = await RecordStore.load();
    final feedbacks = await FeedbackStore.load();
    final now = DateTime.now();
    final prefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    int delivery = 0, saved = 0, cookCnt = 0, delCnt = 0;
    for (final r in records.where((r) => r.date.startsWith(prefix))) {
      if (r.type == 'delivery') {
        delivery += r.amount;
        delCnt++;
      }
      if (r.type == 'cook') {
        saved += r.saved;
        cookCnt++;
      }
    }
    final done = feedbacks.map((f) => f.recordId).toSet();
    final pending = records
        .where((r) =>
    r.type == 'delivery' &&
        !done.contains(r.id) &&
        daysSince(r.date) <= 30)
        .length;
    if (!mounted) return;
    setState(() {
      _monthDeliverySpent = delivery;
      _monthSaved = saved;
      _cookCount = cookCnt;
      _deliveryCount = delCnt;
      _pendingFeedback = pending;
    });
  }

  /// 이번 달 식사 중 해먹은 비율 (0~100)
  int get _cookRatio {
    final t = _cookCount + _deliveryCount;
    return t == 0 ? 0 : (_cookCount * 100 / t).round();
  }

  void _start() => appTab.value = 1;

  @override
  Widget build(BuildContext context) {
    final filled = (_cookRatio / 20).round(); // 막대 5칸 중 채울 칸 수
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            // 인사 + 알림 버튼
            Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: kButter,
                  child: Text('🍙', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 10),
                const Text('안녕하세요!',
                    style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 22),

            // 큰 제목
            const Text(
              '전지은님',
              style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -1,
                  color: kInk),
            ),
            const SizedBox(height: 20),

            // 이번 달 요약 상자 (해먹기 비율 + 배달 지출 합침)
            SoftBox(
              color: kMint,
              onTap: () => appTab.value = 3,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$_cookRatio%',
                            style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: kInk)),
                        const Text('이번 달 해먹기 비율',
                            style: TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (int i = 0; i < 5; i++)
                              Expanded(
                                child: Container(
                                  height: 10,
                                  margin: EdgeInsets.only(right: i < 4 ? 4 : 0),
                                  decoration: BoxDecoration(
                                    color: i < filled
                                        ? kMintDeep
                                        : Colors.white.withOpacity(0.7),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text('${won(_monthSaved)} 아낌',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 100,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    color: Colors.black12,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🛵', style: TextStyle(fontSize: 34)),
                        const SizedBox(height: 6),
                        const Text('이번 달 배달 지출',
                            style: TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        const SizedBox(height: 2),
                        Text(won(_monthDeliverySpent),
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                        Text('$_deliveryCount번 주문',
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black45)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 비교 시작하기 상자 (노랑)
            SoftBox(
              color: kButter,
              onTap: _start,
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('배달 vs 해먹기\nAI로 비교해 볼까요?',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                height: 1.25)),
                        SizedBox(height: 6),
                        Text('캡처만 올리면 비용·시간을 비교해 드려요',
                            style:
                            TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      CircleBtn(
                        icon: Icons.photo_camera_outlined,
                        outlined: true,
                        bg: Colors.transparent,
                        onTap: _start,
                      ),
                      const SizedBox(height: 8),
                      CircleBtn(
                        icon: Icons.arrow_forward_rounded,
                        bg: kInk,
                        fg: Colors.white,
                        onTap: _start,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // AI 추천 상자 (파랑)
            SoftBox(
              color: kSky,
              onTap: () => appTab.value = 2,
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('오늘 뭐 먹지?\nAI가 골라줄게요',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                height: 1.25)),
                        SizedBox(height: 6),
                        Text('자주 먹은 메뉴로 추천해 드려요',
                            style:
                            TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      CircleBtn(
                        icon: Icons.auto_awesome,
                        outlined: true,
                        bg: Colors.transparent,
                        onTap: () => appTab.value = 2,
                      ),
                      const SizedBox(height: 8),
                      CircleBtn(
                        icon: Icons.receipt_long_outlined,
                        outlined: true,
                        bg: Colors.transparent,
                        onTap: () => openDeliveryAnalysis(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (_pendingFeedback > 0) ...[
              const SizedBox(height: 12),
              SoftBox(
                color: kGray,
                onTap: () => openDeliveryAnalysis(context),
                child: Row(
                  children: [
                    const Text('✍️', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('한 줄 평을 기다리는 배달 $_pendingFeedback건',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
