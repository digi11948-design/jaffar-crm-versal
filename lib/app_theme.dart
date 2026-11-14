import 'package:flutter/material.dart';

// 1. Theme Model
class ThemeModel {
  final String name;
  final Color bgColor;
  final Color glassBg;
  final Color textMain;
  final Color textMuted;
  final Color borderColor;
  final Color tealHighlight;
  final Color goldLight;
  final bool isDark; // Zaroori hai icons aur shadows ke liye

  ThemeModel({
    required this.name,
    required this.bgColor,
    required this.glassBg,
    required this.textMain,
    required this.textMuted,
    required this.borderColor,
    required this.tealHighlight,
    required this.goldLight,
    required this.isDark,
  });
}

// 2. Saari Themes ki List
class AppThemes {
  static final List<ThemeModel> allThemes = [
    // Theme 1: Cyber Dark (Default)
    ThemeModel(
      name: 'Cyber Dark',
      bgColor: const Color(0xFF090D16),
      glassBg: const Color(0xCC0F172A),
      textMain: const Color(0xFFE2E8F0),
      textMuted: const Color(0xFF94A3B8),
      borderColor: const Color(0x3314B8A6),
      tealHighlight: const Color(0xFF14B8A6),
      goldLight: const Color(0xFFF2C14E),
      isDark: true,
    ),
    // Theme 2: Clean Light
    ThemeModel(
      name: 'Clean Light',
      bgColor: const Color(0xFFF1F5F9),
      glassBg: const Color(0xFFFFFFFF),
      textMain: const Color(0xFF1E293B),
      textMuted: const Color(0xFF64748B),
      borderColor: const Color(0x3348A3B8),
      tealHighlight: const Color(0xFF0D9488), // Darker teal for light mode
      goldLight: const Color(0xFFB7791F),
      isDark: false,
    ),
    // Theme 3: Ocean Blue
    ThemeModel(
      name: 'Ocean Blue',
      bgColor: const Color(0xFF0F172A),
      glassBg: const Color(0xCC1E293B),
      textMain: const Color(0xFFF8FAFC),
      textMuted: const Color(0xFF94A3B8),
      borderColor: const Color(0x333B82F6),
      tealHighlight: const Color(0xFF3B82F6),
      goldLight: const Color(0xFF60A5FA),
      isDark: true,
    ),
    // Theme 4: Matrix Green
    ThemeModel(
      name: 'Matrix Green',
      bgColor: const Color(0xFF050505),
      glassBg: const Color(0xCC0A1A0A),
      textMain: const Color(0xFF22C55E),
      textMuted: const Color(0xFF4ADE80),
      borderColor: const Color(0x3322C55E),
      tealHighlight: const Color(0xFF22C55E),
      goldLight: const Color(0xFF86EFAC),
      isDark: true,
    ),
  ];

  // Current Active Theme
  static ThemeModel current = allThemes[0];
}