import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color bg2;
  final Color card;
  final Color card2;
  final Color line;
  final Color txt;
  final Color dim;
  final Color dim2;
  final Color acc;
  final Color accTxt;
  final Color acc2;
  final Color ok;
  final Color warn;
  final Color bad;

  const AppColors({
    required this.bg,
    required this.bg2,
    required this.card,
    required this.card2,
    required this.line,
    required this.txt,
    required this.dim,
    required this.dim2,
    required this.acc,
    required this.accTxt,
    required this.acc2,
    required this.ok,
    required this.warn,
    required this.bad,
  });

  static const dark = AppColors(
    bg: Color(0xFF08080C),
    bg2: Color(0xFF0D0C12),
    card: Color(0xFF14141B),
    card2: Color(0xFF101017),
    line: Color(0xFF262432),
    txt: Color(0xFFF7F3EC),
    dim: Color(0xFFA9A3B6),
    dim2: Color(0xFF7F7A91),
    acc: Color(0xFFFFB627),
    accTxt: Color(0xFF151009),
    acc2: Color(0xFFFF3D6E),
    ok: Color(0xFF3ED598),
    warn: Color(0xFFFFB627),
    bad: Color(0xFFFF6B8A),
  );

  static const light = AppColors(
    bg: Color(0xFFF4F5FB),
    bg2: Color(0xFFEDEFF8),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF8F9FE),
    line: Color(0xFFE2E4F0),
    txt: Color(0xFF16172B),
    dim: Color(0xFF5A5F7A),
    dim2: Color(0xFF8B90A8),
    acc: Color(0xFF3B34E8),
    accTxt: Color(0xFFFFFFFF),
    acc2: Color(0xFF0FB98C),
    ok: Color(0xFF0E9F6E),
    warn: Color(0xFFB26B00),
    bad: Color(0xFFD14363),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? bg2,
    Color? card,
    Color? card2,
    Color? line,
    Color? txt,
    Color? dim,
    Color? dim2,
    Color? acc,
    Color? accTxt,
    Color? acc2,
    Color? ok,
    Color? warn,
    Color? bad,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      bg2: bg2 ?? this.bg2,
      card: card ?? this.card,
      card2: card2 ?? this.card2,
      line: line ?? this.line,
      txt: txt ?? this.txt,
      dim: dim ?? this.dim,
      dim2: dim2 ?? this.dim2,
      acc: acc ?? this.acc,
      accTxt: accTxt ?? this.accTxt,
      acc2: acc2 ?? this.acc2,
      ok: ok ?? this.ok,
      warn: warn ?? this.warn,
      bad: bad ?? this.bad,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      bg2: Color.lerp(bg2, other.bg2, t)!,
      card: Color.lerp(card, other.card, t)!,
      card2: Color.lerp(card2, other.card2, t)!,
      line: Color.lerp(line, other.line, t)!,
      txt: Color.lerp(txt, other.txt, t)!,
      dim: Color.lerp(dim, other.dim, t)!,
      dim2: Color.lerp(dim2, other.dim2, t)!,
      acc: Color.lerp(acc, other.acc, t)!,
      accTxt: Color.lerp(accTxt, other.accTxt, t)!,
      acc2: Color.lerp(acc2, other.acc2, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
    );
  }
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>() ?? AppColors.dark;
}

ThemeData buildTheme(AppColors p, Brightness b) {
  final base = ThemeData(brightness: b, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    fontFamily: 'Cairo',
    colorScheme: base.colorScheme.copyWith(
      primary: p.acc,
      onPrimary: p.accTxt,
      surface: p.card,
      onSurface: p.txt,
      secondary: p.acc2,
      error: p.bad,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.txt,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: p.txt,
      ),
    ),
    textTheme: base.textTheme.apply(bodyColor: p.txt, displayColor: p.txt).copyWith(
          bodyMedium: TextStyle(fontFamily: 'Cairo', color: p.txt, fontSize: 14, height: 1.55),
          bodySmall: TextStyle(fontFamily: 'Cairo', color: p.dim, fontSize: 12.5, height: 1.5),
          titleMedium: TextStyle(fontFamily: 'Cairo', color: p.txt, fontSize: 16, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(fontFamily: 'Cairo', color: p.txt, fontSize: 20, fontWeight: FontWeight.w800),
        ),
    cardTheme: CardTheme(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.line),
      ),
    ),
    dividerColor: p.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: p.dim2, fontFamily: 'Cairo', fontSize: 13.5),
      labelStyle: TextStyle(color: p.dim, fontFamily: 'Cairo', fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.acc, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.acc,
        foregroundColor: p.accTxt,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.txt,
        side: BorderSide(color: p.line),
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: p.card2,
      side: BorderSide(color: p.line),
      labelStyle: TextStyle(fontFamily: 'Cairo', color: p.dim, fontSize: 12),
    ),
    extensions: [p],
  );
}
