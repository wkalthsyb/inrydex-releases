import 'package:flutter/material.dart';

const kGold = Color(0xFFFFB627);
const kBg = Color(0xFF0B0F18);
const kCard = Color(0xFF141A26);
const kLine = Color(0xFF232B3A);
const kTxt = Color(0xFFF7F3EC);
const kDim = Color(0xFFA9A3B6);
const kOk = Color(0xFF2ECC71);
const kBad = Color(0xFFE8453B);
const kWarn = Color(0xFFF5A524);

ThemeData scannerTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: kBg,
    colorScheme: base.colorScheme.copyWith(primary: kGold, surface: kCard),
    textTheme: base.textTheme.apply(fontFamily: 'Cairo', bodyColor: kTxt, displayColor: kTxt),
    appBarTheme: const AppBarTheme(backgroundColor: kBg, foregroundColor: kTxt, elevation: 0, centerTitle: true),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCard,
      labelStyle: const TextStyle(fontFamily: 'Cairo', color: kDim),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kGold)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kGold,
        foregroundColor: const Color(0xFF151009),
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}

TextStyle aStyle(double size, {FontWeight w = FontWeight.w600, Color c = kTxt}) => TextStyle(
      fontFamily: 'Cairo',
      fontSize: size,
      fontWeight: w,
      color: c,
      decoration: TextDecoration.none,
      decorationColor: Colors.transparent,
      decorationStyle: TextDecorationStyle.solid,
      decorationThickness: 0,
    );
