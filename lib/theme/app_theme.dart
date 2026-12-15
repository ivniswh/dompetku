import 'package:flutter/material.dart';

class Palette {
  final bool isDark;
  final Color bg, surface, surfaceAlt, border, text, muted;
  final Color accent, emerald, gold, danger, shadow;

  const Palette({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.emerald,
    required this.gold,
    required this.danger,
    required this.shadow,
  });

  // Light: alabaster / putih gading
  static const light = Palette(
    isDark: false,
    bg: Color(0xFFF8F6F0),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F3EE),
    border: Color(0xFFE4E7E0),
    text: Color(0xFF12201A),
    muted: Color(0xFF6B7A72),
    accent: Color(0xFF0E7C5A),
    emerald: Color(0xFF0F7B5C),
    gold: Color(0xFFC9A227),
    danger: Color(0xFFD64545),
    shadow: Color(0x14000000),
  );

  // Dark: deep obsidian / navy
  static const dark = Palette(
    isDark: true,
    bg: Color(0xFF0A0F1C),
    surface: Color(0xFF131B2B),
    surfaceAlt: Color(0xFF1A2438),
    border: Color(0xFF26324A),
    text: Color(0xFFEAF1EE),
    muted: Color(0xFF93A3A0),
    accent: Color(0xFF3DDC97),
    emerald: Color(0xFF12805F),
    gold: Color(0xFFE8C766),
    danger: Color(0xFFFF6B6B),
    shadow: Color(0x66000000),
  );

  static Palette of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? dark : light;

  static const emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B6B4E), Color(0xFF13946D), Color(0xFF0A5A42)],
  );
}

class AppTheme {
  static ThemeData build(Palette p) {
    final base = p.isDark ? ThemeData.dark() : ThemeData.light();
    return ThemeData(
      useMaterial3: true,
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: p.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.emerald,
        brightness: p.isDark ? Brightness.dark : Brightness.light,
      ).copyWith(surface: p.surface, primary: p.emerald),
      textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
      dividerColor: p.border,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? p.surfaceAlt : const Color(0xFF12201A),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : p.muted),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? p.emerald : p.surfaceAlt),
      ),
    );
  }
}
