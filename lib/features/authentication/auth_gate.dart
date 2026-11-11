import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../models/profile.dart';
import '../../providers/auth_providers.dart';
import 'login_screen.dart';
import '../../models/user_role.dart';
import '../admin/admin_home.dart';
import '../manager/manager_home.dart';
import '../sales_agent/agent_home.dart';

/// Decides what to show: Login, a loading spinner, an error, or the app.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator()),
  );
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
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    size: 64, color: AppColors.danger),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                if (onRetry != null) ...[
                  FilledButton(onPressed: onRetry, child: const Text('Retry')),
                  const SizedBox(height: 12),
                ],
                OutlinedButton(
                    onPressed: onSignOut, child: const Text('Sign out')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// TEMPORARY. Step 3 replaces this with the real Admin / Manager / Agent dashboards.
class HomePlaceholder extends ConsumerWidget {
  const HomePlaceholder({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jaffar CRM'),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_user,
                    size: 64, color: AppColors.success),
                const SizedBox(height: 16),
                Text('Welcome, ${profile.fullName}',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Chip(
                  label: Text(profile.role.label),
                  backgroundColor: AppColors.gold.withValues(alpha: 0.25),
                ),
                const SizedBox(height: 8),
                Text(profile.email),
                const SizedBox(height: 16),
                const Text('Dashboards come in the next step.'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}