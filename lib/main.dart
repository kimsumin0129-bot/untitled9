import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'screens/app_shell.dart';
import 'state/app_state.dart';

void main() {
  runApp(const DeliveryVsCookApp());
}

class DeliveryVsCookApp extends StatelessWidget {
  const DeliveryVsCookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '배달 vs 해먹기 손익 계산기',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
