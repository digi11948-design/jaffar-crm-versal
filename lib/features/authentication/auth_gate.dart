import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../models/profile.dart';
import '../../providers/auth_providers.dart';
import '../../providers/theme_provider.dart';
import 'login_screen.dart';
import '../../models/user_role.dart';
import '../admin/admin_home.dart';
import '../sales_agent/agent_home.dart';
import '../manager/manager_home.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) return const LoginScreen();

    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const _Loading(),
      error: (e, _) => _Problem(
        title: 'Could not load your profile',
        message: _clean(e),
        onRetry: () => ref.invalidate(profileProvider),
        onSignOut: () => ref.read(authRepositoryProvider).signOut(),
      ),
      data: (p) {
        if (p == null) return const LoginScreen();
        if (!p.isActive) {
          return _Problem(
            title: 'Account ${p.status}',
            message: 'Your account is ${p.status}. Please contact Admin.',
            onSignOut: () => ref.read(authRepositoryProvider).signOut(),
          );
        }

        if (p.role == UserRole.admin) return AdminHome(profile: p);
        if (p.role == UserRole.manager) return ManagerHome(profile: p);
        if (p.role == UserRole.salesAgent) return AgentHome(profile: p);
        return HomePlaceholder(profile: p);
      },
    );
  }

  String _clean(Object e) =>
      e.toString().replaceFirst('Bad state: ', '').replaceFirst('Exception: ', '');
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.title,
    required this.message,
    this.onRetry,
    required this.onSignOut,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 64, color: theme.dangerColorAccent),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(color: theme.textMain)),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: theme.textMuted)),
                const SizedBox(height: 24),
                if (onRetry != null) ...[
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: theme.tealHighlight, foregroundColor: theme.bgColor),
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
                  const SizedBox(height: 12),
                ],
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: theme.textMain),
                  onPressed: onSignOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePlaceholder extends ConsumerWidget {
  const HomePlaceholder({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = AppThemes.current;
    return Scaffold(
      backgroundColor: theme.bgColor,
      appBar: AppBar(
        backgroundColor: theme.glassBg,
        title: Text('Jaffar CRM', style: TextStyle(color: theme.textMain)),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: Icon(Icons.logout, color: theme.dangerColorAccent),
            label: Text('Sign out', style: TextStyle(color: theme.dangerColorAccent)),
          ),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: theme.glassBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user,
                  size: 64, color: theme.successColor),
              const SizedBox(height: 16),
              Text('Welcome, ${profile.fullName}',
                  style: theme.textTheme.headlineSmall?.copyWith(color: theme.textMain)),
              const SizedBox(height: 8),
              Chip(
                label: Text(profile.role.label, style: TextStyle(color: theme.goldLight, fontWeight: FontWeight.bold)),
                backgroundColor: theme.goldLight.withValues(alpha: 0.15),
              ),
              const SizedBox(height: 8),
              Text(profile.email, style: TextStyle(color: theme.textMuted)),
              const SizedBox(height: 16),
              Text('Dashboards come in the next step.', style: TextStyle(color: theme.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
