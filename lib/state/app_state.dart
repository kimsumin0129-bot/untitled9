import 'package:flutter/material.dart';

// 앱 전역 상태 (탭 이동, 데이터 변경 알림, 스낵바)

/// 현재 선택된 하단 탭 번호 (0:홈, 1:비교 분석하기, 2:AI 추천, 3:기록)
final ValueNotifier<int> appTab = ValueNotifier<int>(0);

/// 기록/피드백이 바뀔 때마다 +1 → 각 탭이 자동 새로고침
final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

final GlobalKey<ScaffoldMessengerState> messengerKey =
GlobalKey<ScaffoldMessengerState>();

void showSnack(String msg, {int seconds = 3}) {
  final m = messengerKey.currentState;
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(
      SnackBar(content: Text(msg), duration: Duration(seconds: seconds)));
}

/// 쌓여있는 화면을 모두 닫고 원하는 탭으로 이동
void goToTab(BuildContext context, int tab, {String? message}) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  appTab.value = tab;
  if (message != null) showSnack(message, seconds: 5);
}

/// 데이터가 바뀌면 reload()를 자동으로 다시 불러주는 믹스인
mixin DataReload<T extends StatefulWidget> on State<T> {
  Future<void> reload();

  @override
  void initState() {
    super.initState();
    dataVersion.addListener(_onDataChanged);
    reload();
  }

  void _onDataChanged() {
    if (mounted) reload();
  }

  @override
  void dispose() {
    dataVersion.removeListener(_onDataChanged);
    super.dispose();
  }
}
