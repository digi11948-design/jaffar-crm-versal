import 'package:flutter/material.dart';

/// Jaffar Sales CRM palette (taken from Jaffar_Sales_CRM.html).
/// The old names (navy, primary, secondary, cyan, ...) are kept and now point
/// to the new green palette, so every existing screen changes colour at once.
class AppColors {
  AppColors._();

  // ---- Brand greens
  static const Color deep = Color(0xFF092D2A);
  static const Color deep2 = Color(0xFF10483E);
  static const Color forest = Color(0xFF126B5B);
  static const Color mint = Color(0xFF20BFA9);
  static const Color mintLight = Color(0xFFA6EFDC);
  static const Color mintBright = Color(0xFF48E0C0);
  static const Color forestDark = Color(0xFF167765); // buttons in dark mode

  // ---- Names the rest of the app already uses
  static const Color navy = deep;
  static const Color primary = forest;
  static const Color secondary = mint;
  static const Color gold = Color(0xFFE4B95F);
  static const Color orange = Color(0xFFD9962B);
  static const Color success = Color(0xFF1B9E77);
  static const Color cyan = mint;
  static const Color danger = Color(0xFFDF6670);
  static const Color white = Color(0xFFFFFFFF);

  // ---- Status pills (same as the HTML)
  static const Color pillGreenBg = Color(0xFFDFF8ED);
  static const Color pillGreenFg = Color(0xFF117553);
  static const Color pillRedBg = Color(0xFFFFE5E7);
  static const Color pillRedFg = Color(0xFFAD3D4A);
  static const Color pillWarnBg = Color(0xFFFFF2D6);
  static const Color pillWarnFg = Color(0xFF94620B);

  // ---- Light mode surfaces
  static const Color lightBackground = Color(0xFFF3F8F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurface2 = Color(0xFFE8F4EF);
  static const Color lightText = Color(0xFF17332D);
  static const Color lightMuted = Color(0xFF71857E);
  static const Color lightBorder = Color(0xFFDCE9E3);

  // ---- Dark mode surfaces
  static const Color darkBackground = Color(0xFF071B19);
  static const Color darkSurface = Color(0xFF0D2925);
  static const Color darkSurface2 = Color(0xFF143A33);
  static const Color darkText = Color(0xFFE8F7F1);
  static const Color darkMuted = Color(0xFFA0B8AF);
  static const Color darkBorder = Color(0xFF24483F);
}