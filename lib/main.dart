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
    final themeModel = ref.watch(themeModeProvider);
    AppThemes.current = themeModel;

    return MaterialApp(
      key: ValueKey(themeModel.name),
      title: 'Jaffar Sales CRM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}
