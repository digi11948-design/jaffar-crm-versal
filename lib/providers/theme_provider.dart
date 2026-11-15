import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_theme.dart'; // Path apne project ke mutabiq check kar lein

/// Theme Manager jo AppThemes ki list handle karta hai.
class ThemeModeNotifier extends Notifier<ThemeModel> {
  @override
  ThemeModel build() {
    // Shuru mein Default Theme (Cyber Dark) return karein
    return AppThemes.allThemes[0];
  }

  /// Profile se theme set karein (jab user login kare)
  void setFromProfile(String? themeName) {
    if (themeName == null) return;

    // Agar DB mein theme ka naam 'dark' ya 'light' hai, toh usko AppThemes se match karein
    if (themeName == 'dark') {
      setTheme('Cyber Dark');
    } else if (themeName == 'light') {
      setTheme('Clean Light');
    } else {
      // Agar direct theme ka naam (jaise 'Cyber Dark') save hai
      setTheme(themeName);
    }
  }

  /// Dropdown se nayi theme set karein
  void setTheme(String themeName) {
    final selectedTheme = AppThemes.allThemes.firstWhere(
          (t) => t.name == themeName,
      orElse: () => AppThemes.allThemes[0], // Agar naam na mile toh default
    );

    AppThemes.current = selectedTheme;
    state = selectedTheme; // UI ko update karne ke liye

    // Database mein save karein
    _saveThemeToDatabase(themeName);
  }

  /// Light / Dark toggle karne ke liye (agar purana button use ho raha ho)
  void toggle() {
    final nextThemeName = AppThemes.current.isDark ? 'Clean Light' : 'Cyber Dark';
    setTheme(nextThemeName);
  }

  /// Supabase mein theme ka naam save karein
  Future<void> _saveThemeToDatabase(String themeName) async {
    try {
      final db = Supabase.instance.client;
      final uid = db.auth.currentUser?.id;
      if (uid != null) {
        await db.from('profiles').update({'theme': themeName}).eq('id', uid);
      }
    } catch (_) {
      // Agar DB update fail ho jaye toh app crash na ho
    }
  }
}

final themeModeProvider =
NotifierProvider<ThemeModeNotifier, ThemeModel>(ThemeModeNotifier.new);