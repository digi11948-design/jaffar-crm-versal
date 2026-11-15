import 'package:flutter/material.dart';

class ThemeModel {
  final String name;
  final bool isDark;
  final Color bgColor;
  final Color glassBg;
  final Color tealHighlight; // Primary/Brand
  final Color goldLight;     // Accent/Warning
  final Color textMain;
  final Color textMuted;
  final Color borderColor;
  final Color dangerColor;   // Red
  final Color successColor;  // Green

  const ThemeModel({
    required this.name,
    required this.isDark,
    required this.bgColor,
    required this.glassBg,
    required this.tealHighlight,
    required this.goldLight,
    required this.textMain,
    required this.textMuted,
    required this.borderColor,
    required this.dangerColor,
    required this.successColor,
  });

  // --- NAYE GETTERS (Taake purane code mein errors khatam ho jayein) ---
  Color get dangerColorAccent => dangerColor;
  Color get successColorAccent => successColor;
  Color get textMain24 => textMain.withValues(alpha: 0.24);
  Color get textMain70 => textMain.withValues(alpha: 0.70);
}

class AppThemes {
  AppThemes._();

  static final List<ThemeModel> allThemes = [
    // 1. MIDNIGHT PRO (Dark Mode)
    const ThemeModel(
      name: 'Midnight Pro',
      isDark: true,
      bgColor: Color(0xFF0F172A),
      glassBg: Color(0xFF1E293B),
      tealHighlight: Color(0xFF3B82F6),
      goldLight: Color(0xFFF59E0B),
      textMain: Color(0xFFF8FAFC),
      textMuted: Color(0xFF94A3B8),
      borderColor: Color(0xFF334155),
      dangerColor: Color(0xFFEF4444), // Red 500
      successColor: Color(0xFF22C55E), // Green 500
    ),

    // 2. CORPORATE LIGHT (Light Mode)
    const ThemeModel(
      name: 'Corporate Light',
      isDark: false,
      bgColor: Color(0xFFF8FAFC),
      glassBg: Color(0xFFFFFFFF),
      tealHighlight: Color(0xFF2563EB),
      goldLight: Color(0xFF10B981),
      textMain: Color(0xFF0F172A),
      textMuted: Color(0xFF64748B),
      borderColor: Color(0xFFE2E8F0),
      dangerColor: Color(0xFFDC2626), // Red 600
      successColor: Color(0xFF16A34A), // Green 600
    ),
  ];

  // Default Theme (Midnight Pro)
  static ThemeModel current = allThemes[0];
}

// Standard AppTheme Fallback
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final theme = isDark ? AppThemes.allThemes[0] : AppThemes.allThemes[1];

    final bg = theme.bgColor;
    final surface = theme.glassBg;
    final text = theme.textMain;
    final muted = theme.textMuted;
    final border = theme.borderColor;
    final primary = theme.tealHighlight;

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: b,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      surface: surface,
      onSurface: text,
      outline: border,
    );

    final base = ThemeData(brightness: b, useMaterial3: true);
    final textTheme = base.textTheme.apply(
      bodyColor: text,
      displayColor: text,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      dividerColor: border,
      hintColor: muted,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bg,
        labelStyle: TextStyle(color: muted),
        hintStyle: TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
      ),
    );
  }
}