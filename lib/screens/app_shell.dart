import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../state/app_state.dart';
import '../widgets/common_widgets.dart';
import 'compare/analyze_input_page.dart';
import 'home/home_tab.dart';
import 'recommend/recommend_tab.dart';
import 'records/stats_tab.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const _icons = [
    Icons.home_rounded,
    Icons.compare_arrows_rounded,
    Icons.auto_awesome_outlined,
    Icons.calendar_month_outlined,
  ];
  static const _labels = ['홈', '비교 분석하기', 'AI 추천', '기록'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: appTab,
      builder: (context, tab, _) => Scaffold(
        body: IndexedStack(
          index: tab,
          children: const [
            HomeTab(),
            AnalyzeInputPage(asTab: true),
            RecommendTab(),
            StatsTab(),
          ],
        ),
        // 사진처럼 떠 있는 흰색 알약 모양 하단 바
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 4, 32, 12),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 24,
                      offset: Offset(0, 8)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (int i = 0; i < _icons.length; i++)
                    Tooltip(
                      message: _labels[i],
                      child: CircleBtn(
                        icon: _icons[i],
                        size: 48,
                        bg: i == tab ? kInk : Colors.transparent,
                        fg: i == tab ? Colors.white : Colors.black54,
                        onTap: () => appTab.value = i,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
