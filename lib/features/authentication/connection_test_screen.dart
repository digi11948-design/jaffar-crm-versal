import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/app_theme.dart';
import '../../config/supabase_config.dart';

/// TEMPORARY screen. It only proves that the app can reach Supabase.
class ConnectionTestScreen extends StatefulWidget {
  const ConnectionTestScreen({super.key});

  @override
  State<ConnectionTestScreen> createState() => _ConnectionTestScreenState();
}

class _ConnectionTestScreenState extends State<ConnectionTestScreen> {
  String _message = 'Checking connection...';
  bool? _ok;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (!SupabaseConfig.isConfigured) {
      setState(() {
        _ok = false;
        _message =
        'Supabase URL / key not pasted yet.\nOpen lib/config/supabase_config.dart';
      });
      return;
    }
    try {
      await Supabase.instance.client
          .from('company_settings')
          .select('company_name')
          .limit(1);
      setState(() {
        _ok = true;
        _message = 'Connected to Supabase';
      });
    } on PostgrestException catch (e) {
      setState(() {
        _ok = true;
        _message = 'Connected to Supabase (server replied: ${e.code ?? 'ok'})';
      });
    } catch (e) {
      setState(() {
        _ok = false;
        _message = 'Could not reach Supabase.\n$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeModel = AppThemes.current;
    final color = _ok == null
        ? themeModel.textMuted
        : (_ok! ? themeModel.successColor : themeModel.dangerColorAccent);

    return Scaffold(
      backgroundColor: themeModel.bgColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _ok == null
                    ? Icons.sync
                    : (_ok! ? Icons.check_circle : Icons.error),
                size: 72,
                color: color,
              ),
              const SizedBox(height: 16),
              Text('Jaffar CRM', style: themeModel.textTheme.headlineMedium?.copyWith(color: themeModel.textMain)),
              const SizedBox(height: 12),
              Text(
                _message,
                textAlign: TextAlign.center,
                style: themeModel.textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
