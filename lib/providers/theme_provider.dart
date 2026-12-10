import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_theme.dart';

final themeModeProvider = StateProvider<ThemeModel>((ref) {
  return AppThemes.allThemes[0]; // Default: Midnight Pro
});