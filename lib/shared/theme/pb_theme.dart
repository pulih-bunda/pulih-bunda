import 'package:flutter/material.dart';

class PbColors {
  static const background = Color(0xFFFFF7F7);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF2B1F24);
  static const secondary = Color(0xFF6B5B61);
  static const rose = Color(0xFFBE4C74);
  static const roseTint = Color(0xFFFCE4EA);
  static const roseDeep = Color(0xFF9C2F57);
  static const border = Color(0xFFF0D6DC);
  static const blue = Color(0xFF3F6E96);
  static const blueTint = Color(0xFFDCEAF6);
  static const blueDeep = Color(0xFF2E5675);
}

class PbText {
  static const _serif = 'Newsreader';
  static const _sans = 'Figtree';

  static const title = TextStyle(
      fontFamily: _serif, fontSize: 36, height: 40 / 36, fontWeight: FontWeight.w500, color: PbColors.ink);
  static const heroTitle = TextStyle(
      fontFamily: _serif, fontSize: 32, height: 1.1, fontWeight: FontWeight.w500, color: Colors.white);
  static const h2 = TextStyle(
      fontFamily: _sans, fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700, color: PbColors.ink);
  static const value = TextStyle(
      fontFamily: _sans, fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w600, color: PbColors.ink);
  static const body = TextStyle(
      fontFamily: _sans, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400, color: PbColors.ink);
  static const bodySecondary = TextStyle(
      fontFamily: _sans, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400, color: PbColors.secondary);
  static const bodyBold = TextStyle(
      fontFamily: _sans, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w700, color: PbColors.ink);
  static const caption = TextStyle(
      fontFamily: _sans, fontSize: 12, height: 18 / 12, fontWeight: FontWeight.w400, color: PbColors.secondary);
  static const chip = TextStyle(fontFamily: _sans, fontSize: 12, fontWeight: FontWeight.w600);
  static const button = TextStyle(fontFamily: _sans, fontSize: 16, fontWeight: FontWeight.w700);
  static const disclaimer = TextStyle(
      fontFamily: _sans, fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w400, color: PbColors.secondary);
}

ThemeData buildPbTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: PbColors.rose,
    primary: PbColors.rose,
    surface: PbColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: PbColors.background,
    fontFamily: 'Figtree',
    splashFactory: InkRipple.splashFactory,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
