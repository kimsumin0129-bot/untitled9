import 'package:flutter/material.dart';

// 색상 + 앱 전체 테마

const Color kInk = Color(0xFF1C1C1E); // 거의 검정 (글씨, 메인 버튼)
const Color kMint = Color(0xFFD6EDC4); // 연두 박스 (해먹기)
const Color kSky = Color(0xFFC3E6F2); // 하늘 박스 (AI·정보)
const Color kButter = Color(0xFFF8E79A); // 노랑 박스 (배달)
const Color kGray = Color(0xFFF3F3F1); // 회색 박스 (기본)
const Color kPeach = Color(0xFFF9D5CF); // 경고 박스
const Color kMintDeep = Color(0xFF8CCB6E);
const Color kSkyDeep = Color(0xFF6CC3E0);
const Color kButterDeep = Color(0xFFF2C94C);

ThemeData buildAppTheme() {
  const radius18 = BorderRadius.all(Radius.circular(18));
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kInk,
      primary: kInk,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      foregroundColor: kInk,
      titleTextStyle: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w800, color: kInk),
    ),
    cardTheme: const CardThemeData(
      color: kGray,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kInk,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kInk,
        shape: const StadiumBorder(),
        side: const BorderSide(color: Colors.black12),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: kInk),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: kGray,
      border: OutlineInputBorder(borderRadius: radius18, borderSide: BorderSide.none),
      enabledBorder:
      OutlineInputBorder(borderRadius: radius18, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: radius18,
          borderSide: BorderSide(color: kInk, width: 1.5)),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: kGray,
      side: BorderSide.none,
      shape: StadiumBorder(),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: kInk,
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kInk,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
  );
}
