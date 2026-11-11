import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/kpi_card.dart';
import '../../models/profile.dart';
import '../../providers/dashboard_providers.dart';
import '../leads/leads_page.dart';

class AdminHome extends ConsumerWidget {
  const AdminHome({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminDashboardProvider);

    Widget wrap(Widget Function(Map<String, dynamic>) builder) {
      return async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorBox(
          message: e.toString(),
          onRetry: () => ref.invalidate(adminDashboardProvider),
        ),
        data: builder,
      );
    }

    return AppShell(
      title: 'Admin Dashboard',
      profile: profile,
      onRefresh: () => ref.invalidate(adminDashboardProvider),
      items: const [
        NavItem('Overview', Icons.dashboard_outlined),
        NavItem('Approvals', Icons.fact_check_outlined),
        NavItem('System', Icons.health_and_safety_outlined),
      ],
      pages: [
        wrap((d) => _Overview(d, profile)),
        wrap((d) => _Approvals(d)),
        wrap((d) => _System(d)),
      ],
    );
  }
}

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<dynamic> _list(dynamic v) => v is List ? v : <dynamic>[];

// ---------------------------------------------------------------- Overview
class _Overview extends StatelessWidget {
  const _Overview(this.d, this.profile);
  final Map<String, dynamic> d;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final company = _map(d['company']);
    final fin = _map(d['finance']);
    final roles = _map(company['employees_by_role']);
    final depts = _list(d['departments']);
    final theme = Theme.of(context);
    final profit = toNum(fin['estimated_profit_pkr']);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Welcome, ${profile.fullName}',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Company overview', style: TextStyle(color: theme.hintColor)),

        const SectionTitle('Company'),
        KpiGrid(children: [
          KpiCard(
              title: 'Active clients',
              value: fmtNum(company['clients_active']),
              icon: Icons.business_center_outlined,
              color: AppColors.primary),
          KpiCard(
              title: 'Open leads',
              value: fmtNum(company['leads_open']),
              icon: Icons.track_changes,
              color: AppColors.cyan),
          KpiCard(
              title: 'New leads this month',
              value: fmtNum(company['new_leads_month']),
              icon: Icons.person_add_alt_1_outlined,
              color: AppColors.secondary),
          KpiCard(
              title: 'Deals won this month',
              value: fmtNum(company['deals_won_month']),
              icon: Icons.emoji_events_outlined,
              color: AppColors.success),
          KpiCard(
              title: 'Delayed projects',
              value: fmtNum(company['projects_delayed']),
              icon: Icons.schedule,
              color: toNum(company['projects_delayed']) > 0
                  ? AppColors.danger
                  : AppColors.success),
          KpiCard(
              title: 'Departments',
              value: fmtNum(company['departments_active']),
              icon: Icons.account_tree_outlined,
              color: AppColors.orange),
          KpiCard(
              title: 'Branches',
              value: fmtNum(company['branches_active']),
              icon: Icons.location_city_outlined,
              color: AppColors.navy),
          KpiCard(
              title: 'Suspended users',
              value: fmtNum(company['suspended_users']),
              icon: Icons.block,
              color: AppColors.danger),
        ]),

        const SectionTitle('Employees by role'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (roles.isEmpty) const Text('No active users'),
            for (final e in roles.entries)
              Chip(
                avatar: CircleAvatar(
                  backgroundColor: AppColors.gold,
                  child: Text(fmtNum(e.value),
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800)),
                ),
                label: Text(humanize(e.key)),
              ),
          ],
        ),

        SectionTitle('Finance this month',
            note: fin['note']?.toString()),
        KpiGrid(children: [
          KpiCard(
              title: 'Revenue received',
              value: fmtPkr(fin['revenue_received_pkr']),
              icon: Icons.trending_up,
              color: AppColors.success),
          KpiCard(
              title: 'Expenses',
              value: fmtPkr(fin['expenses_pkr']),
              icon: Icons.receipt_long_outlined,
              color: AppColors.orange),
          KpiCard(
              title: 'Salary paid',
              value: fmtPkr(fin['salary_paid_pkr']),
              icon: Icons.payments_outlined,
              color: AppColors.secondary),
          KpiCard(
              title: 'Vendor payments',
              value: fmtPkr(fin['vendor_paid_pkr']),
              icon: Icons.local_shipping_outlined,
              color: AppColors.cyan),
          KpiCard(
              title: 'Refunds',
              value: fmtPkr(fin['refunds_pkr']),
              icon: Icons.undo,
              color: AppColors.danger),
          KpiCard(
              title: 'Estimated profit',
              value: fmtPkr(profit),
              icon: Icons.account_balance_wallet_outlined,
              color: profit >= 0 ? AppColors.success : AppColors.danger),
          KpiCard(
              title: 'Outstanding receivable',
              value: fmtPkr(fin['outstanding_receivable_pkr']),
              icon: Icons.hourglass_bottom,
              color: AppColors.gold),
        ]),

        const SectionTitle('Department comparison'),
        if (depts.isEmpty)
          const Text('No departments yet')
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < depts.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _DeptRow(_map(depts[i])),
                ],
              ],
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _DeptRow extends StatelessWidget {
  const _DeptRow(this.m);
  final Map<String, dynamic> m;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget stat(String label, dynamic v, {bool bad = false}) => Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(fmtNum(v),
              style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: bad && toNum(v) > 0 ? AppColors.danger : null)),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.hintColor)),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m['department']?.toString() ?? '',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            runSpacing: 8,
            children: [
              stat('Active projects', m['active_projects']),
              stat('Delayed', m['delayed_projects'], bad: true),
              stat('Tasks done (month)', m['tasks_completed_month']),
              stat('Tasks overdue', m['tasks_overdue'], bad: true),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Approvals
class _Approvals extends StatelessWidget {
  const _Approvals(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final a = _map(d['approvals_waiting']);
    final entries = a.entries.toList()
      ..sort((x, y) => toNum(y.value).compareTo(toNum(x.value)));
    final total = entries.fold<num>(0, (s, e) => s + toNum(e.value));
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Waiting for Admin',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
            total == 0
                ? 'Nothing is waiting for you right now.'
                : '${fmtNum(total)} item(s) need a decision.',
            style: TextStyle(color: theme.hintColor)),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  title: Text(humanize(entries[i].key)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: toNum(entries[i].value) > 0
                          ? AppColors.gold
                          : theme.dividerColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(fmtNum(entries[i].value),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: toNum(entries[i].value) > 0
                                ? AppColors.navy
                                : theme.hintColor)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ System
class _System extends StatelessWidget {
  const _System(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final h = _map(d['system_health']);
    final controls = _list(h['active_emergency_controls']);
    final theme = Theme.of(context);

    Color warn(String key) =>
        toNum(h[key]) > 0 ? AppColors.danger : AppColors.success;

    final lastBackup = h['last_successful_backup'];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('System health',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        if (controls.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.danger),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber, color: AppColors.danger),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'Emergency controls ON: ${controls.map((e) => humanize(e.toString())).join(', ')}',
                      style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          )
        else
          Row(
            children: const [
              Icon(Icons.check_circle, color: AppColors.success),
              SizedBox(width: 8),
              Text('No emergency control is active'),
            ],
          ),
        const SectionTitle('Risk and security'),
        KpiGrid(children: [
          KpiCard(
              title: 'Critical risks open',
              value: fmtNum(h['critical_risks_open']),
              icon: Icons.report_gmailerrorred,
              color: warn('critical_risks_open')),
          KpiCard(
              title: 'Escalated risks',
              value: fmtNum(h['risks_escalated']),
              icon: Icons.trending_up,
              color: warn('risks_escalated')),
          KpiCard(
              title: 'Open security alerts',
              value: fmtNum(h['security_alerts_open']),
              icon: Icons.shield_outlined,
              color: warn('security_alerts_open')),
          KpiCard(
              title: 'Failed logins (24h)',
              value: fmtNum(h['failed_logins_24h']),
              icon: Icons.lock_person_outlined,
              color: warn('failed_logins_24h')),
        ]),
        const SectionTitle('Backups and integrations'),
        KpiGrid(children: [
          KpiCard(
              title: 'Failed backups (7 days)',
              value: fmtNum(h['failed_backups_7d']),
              icon: Icons.backup_outlined,
              color: warn('failed_backups_7d')),
          KpiCard(
              title: 'Last successful backup',
              value: lastBackup == null
                  ? 'None yet'
                  : lastBackup.toString().split('T').first,
              icon: Icons.cloud_done_outlined,
              color: lastBackup == null ? AppColors.orange : AppColors.success),
          KpiCard(
              title: 'Integrations connected',
              value: fmtNum(h['integrations_connected']),
              icon: Icons.hub_outlined,
              color: AppColors.primary),
          KpiCard(
              title: 'Integrations in error',
              value: fmtNum(h['integrations_in_error']),
              icon: Icons.power_off_outlined,
              color: warn('integrations_in_error')),
        ]),
        const SectionTitle('Support and legal'),
        KpiGrid(children: [
          KpiCard(
              title: 'Open tickets',
              value: fmtNum(h['tickets_open']),
              icon: Icons.support_agent,
              color: AppColors.cyan),
          KpiCard(
              title: 'Urgent tickets',
              value: fmtNum(h['tickets_urgent']),
              icon: Icons.priority_high,
              color: warn('tickets_urgent')),
          KpiCard(
              title: 'Legal records expiring (30 days)',
              value: fmtNum(h['legal_expiring_30_days']),
              icon: Icons.gavel,
              color: toNum(h['legal_expiring_30_days']) > 0
                  ? AppColors.orange
                  : AppColors.success),
          KpiCard(
              title: 'Unread notifications',
              value: fmtNum(h['unread_notifications']),
              icon: Icons.notifications_outlined,
              color: AppColors.primary),
        ]),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 56, color: AppColors.danger),
              const SizedBox(height: 12),
              const Text('Could not load the dashboard',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}