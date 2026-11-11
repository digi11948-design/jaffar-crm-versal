import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Light / dark mode. Starts light (like the HTML), is set from the value
/// saved in profiles.theme after login, and the toggle saves it back.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void setFromProfile(String? theme) {
    state = theme == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    try {
      final db = Supabase.instance.client;
      final uid = db.auth.currentUser?.id;
      if (uid != null) {
        await db
            .from('profiles')
            .update({'theme': next == ThemeMode.dark ? 'dark' : 'light'}).eq(
            'id', uid);
      }
    } catch (_) {
      // The screen already changed; saving is best effort.
    }
  }
}

final themeModeProvider =
NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);