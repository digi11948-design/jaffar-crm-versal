import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'config/app_theme.dart';
import 'features/authentication/auth_gate.dart';
import 'providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.publishableKey,
    );
  }

  runApp(const ProviderScope(child: JaffarCrmApp()));
}

class JaffarCrmApp extends ConsumerWidget {
  const JaffarCrmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Theme Provider watch karein taake theme change par app rebuild ho
    ref.watch(themeModeProvider);

    // Current Theme fetch karein
    final theme = AppThemes.current;

    return MaterialApp(
      title: 'Jaffar Sales CRM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: theme.isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: theme.bgColor,
        primaryColor: theme.tealHighlight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: theme.tealHighlight,
          brightness: theme.isDark ? Brightness.dark : Brightness.light,
          surface: theme.glassBg, // background ki jagah surface (Flutter update ke mutabiq)
        ),
        cardColor: theme.glassBg,
        dividerColor: theme.borderColor,
        hintColor: theme.textMuted,
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: theme.textMain),
          bodyMedium: TextStyle(color: theme.textMain),
          titleLarge: TextStyle(color: theme.textMain),
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}