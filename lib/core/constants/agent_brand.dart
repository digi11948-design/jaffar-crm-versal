import 'package:flutter/material.dart';

/// Jaffar CRM brand colors: Olive and stone + Sidebar & Dashboard themes.
class AppColors {
  AppColors._();

  // Brand
  static const Color navy = Color(0xFF2F3A1F); // header / deep olive
  static const Color primary = Color(0xFF5F7A2E); // buttons, active tab
  static const Color secondary = Color(0xFF4D6425); // darker olive
  static const Color highlight = Color(0xFFA3B86C); // avatar, small accents
  static const Color money = Color(0xFFA16207); // pipeline value, targets

  // Status and semantic colors (pehle jaise, badle nahi)
  static const Color gold = Color(0xFFFFC107);
  static const Color orange = Color(0xFFF59E0B);
  static const Color success = Color(0xFF00C46A);
  static const Color cyan = Color(0xFF00B8D4);
  static const Color danger = Color(0xFFE53935);
  static const Color white = Color(0xFFFFFFFF);

  // Light mode surfaces (stone)
  static const Color lightBackground = Color(0xFFF6F5F1);
  static const Color lightText = Color(0xFF1C2112);
  static const Color lightMuted = Color(0xFF6B6F5E);
  static const Color lightBorder = Color(0xFFE0DED4);

  // Dark mode surfaces
  static const Color darkBackground = Color(0xFF14180C);
  static const Color darkSurface = Color(0xFF1F2616);
  static const Color darkText = Color(0xFFF1F3E8);
  static const Color darkMuted = Color(0xFFA3AA8F);
  static const Color darkBorder = Color(0xFF343D25);

  // ---- Sidebar and Dashboard Widgets (added for new pages) ----
  static const Color deep = Color(0xFF2F3A1F);        // sidebar start
  static const Color deep2 = Color(0xFF1F2616);       // sidebar end
  static const Color mint = Color(0xFFA3B86C);        // avatar gradient
  static const Color mintBright = Color(0xFFC4D68A);  // logo gradient
  static const Color forest = Color(0xFF5F7A2E);      // avatar gradient
  static const Color mintLight = Color(0xFFC4D68A);   // light mint for dark mode
  static const Color lightSurface2 = Color(0xFFEDEEE5); // soft light surface
  static const Color darkSurface2 = Color(0xFF2A3320);  // soft dark surface
}