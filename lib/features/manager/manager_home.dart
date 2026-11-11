import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/bar_list.dart';
import '../../core/widgets/kpi_card.dart';
import '../../models/profile.dart';
import '../../providers/dashboard_providers.dart';
import '../leads/leads_page.dart';

class ManagerHome extends ConsumerWidget {
  const ManagerHome({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(managerDashboardProvider);

    Widget wrap(Widget Function(Map<String, dynamic>) b) => async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 56, color: AppColors.danger),
            const SizedBox(height: 12),
            const Text('Could not load the dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(e.toString(), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => ref.invalidate(managerDashboardProvider),
                child: const Text('Retry')),
          ]),
        ),
      ),
      data: b,
    );

    return AppShell(
      title: 'Manager Dashboard',
      profile: profile,
      onRefresh: () => ref.invalidate(managerDashboardProvider),
      items: const [
        NavItem('Overview', Icons.dashboard_outlined),
        NavItem('Team', Icons.groups_outlined),
        NavItem('Approvals', Icons.fact_check_outlined),
      ],
      pages: [
        wrap((d) => _Overview(d, profile)),
        wrap((d) => _Team(d)),
        wrap((d) => _Approvals(d)),
      ],
    );
  }
}

List<MapEntry<String, num>> _entries(dynamic m) =>
    asMap(m).entries.map((e) => MapEntry(e.key, toNum(e.value))).toList();

Widget _heading(BuildContext c, String t, [String? sub]) {
  final th = Theme.of(c);
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(t, style: th.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
    if (sub != null) Text(sub, style: TextStyle(color: th.hintColor)),
  ]);
}

class _Overview extends StatelessWidget {
  const _Overview(this.d, this.profile);
  final Map<String, dynamic> d;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final leads = asMap(d['leads']);
    final s = asMap(d['sales']);
    final svc = asMap(d['service']);
    final order = ['new', 'contacted', 'interested', 'meeting_scheduled',
      'meeting_completed', 'quotation_sent', 'negotiation', 'won', 'lost'];
    final st = asMap(d['leads_by_status']);
    final byStatus = [
      for (final k in order) if (st.containsKey(k)) MapEntry(k, toNum(st[k])),
    ];

    return ListView(padding: const EdgeInsets.all(20), children: [
      _heading(context, 'Welcome, ${profile.fullName}', 'Sales team overview'),
      const SectionTitle('Leads'),
      KpiGrid(children: [
        KpiCard(title: 'Open leads', value: fmtNum(leads['open']),
            icon: Icons.track_changes, color: AppColors.primary),
        KpiCard(title: 'Unassigned leads', value: fmtNum(leads['unassigned']),
            icon: Icons.person_off_outlined,
            color: toNum(leads['unassigned']) > 0 ? AppColors.orange : AppColors.success),
        KpiCard(title: 'New this month', value: fmtNum(leads['new_this_month']),
            icon: Icons.person_add_alt_1_outlined, color: AppColors.cyan),
        KpiCard(title: 'Hot leads', value: fmtNum(leads['hot_open']),
            icon: Icons.local_fire_department_outlined, color: AppColors.danger),
        KpiCard(title: 'Inactive 7+ days', value: fmtNum(leads['inactive_7_days']),
            icon: Icons.snooze,
            color: toNum(leads['inactive_7_days']) > 0 ? AppColors.orange : AppColors.success),
      ]),
      const SectionTitle('Sales this month'),
      KpiGrid(children: [
        KpiCard(title: 'Revenue received', value: fmtPkr(s['revenue_received_pkr']),
            icon: Icons.trending_up, color: AppColors.success),
        KpiCard(title: 'Deals won', value: fmtNum(s['deals_won_month']),
            subtitle: fmtPkr(s['deals_won_value_pkr']),
            icon: Icons.emoji_events_outlined, color: AppColors.gold),
        KpiCard(title: 'Deals lost', value: fmtNum(s['deals_lost_month']),
            icon: Icons.thumb_down_alt_outlined, color: AppColors.danger),
        KpiCard(title: 'Pipeline value', value: fmtPkr(s['pipeline_value_pkr']),
            icon: Icons.stacked_line_chart, color: AppColors.secondary),
      ]),
      const SectionTitle('Today'),
      KpiGrid(children: [
        KpiCard(title: 'Follow-ups today', value: fmtNum(s['followups_today']),
            icon: Icons.phone_callback_outlined, color: AppColors.primary),
        KpiCard(title: 'Overdue follow-ups', value: fmtNum(s['followups_overdue']),
            icon: Icons.alarm,
            color: toNum(s['followups_overdue']) > 0 ? AppColors.danger : AppColors.success),
        KpiCard(title: 'Meetings today', value: fmtNum(s['meetings_today']),
            icon: Icons.event_outlined, color: AppColors.cyan),
        KpiCard(title: 'Present today',
            value: '${fmtNum(s['present_today'])} / ${fmtNum(s['active_agents'])}',
            subtitle: 'On leave: ${fmtNum(s['on_leave_today'])}',
            icon: Icons.how_to_reg_outlined, color: AppColors.success),
      ]),
      const SectionTitle('Leads by status'),
      BarList(entries: byStatus, emptyText: 'No leads yet'),
      const SectionTitle('Service'),
      KpiGrid(children: [
        KpiCard(title: 'Delayed projects', value: fmtNum(svc['projects_delayed']),
            icon: Icons.schedule,
            color: toNum(svc['projects_delayed']) > 0 ? AppColors.danger : AppColors.success),
        KpiCard(title: 'Open complaints', value: fmtNum(svc['complaints_open']),
            subtitle: 'Critical: ${fmtNum(svc['complaints_critical'])}',
            icon: Icons.report_problem_outlined, color: AppColors.orange),
        KpiCard(title: 'Renewals due (30 days)', value: fmtNum(svc['renewals_due_30_days']),
            icon: Icons.autorenew, color: AppColors.secondary),
        KpiCard(title: 'Unread notifications', value: fmtNum(svc['unread_notifications']),
            icon: Icons.notifications_outlined, color: AppColors.primary),
      ]),
      const SizedBox(height: 24),
    ]);
  }
}

class _Team extends StatelessWidget {
  const _Team(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final rank = asList(d['ranking']);
    final dist = asList(d['lead_distribution']);
    final theme = Theme.of(context);

    return ListView(padding: const EdgeInsets.all(20), children: [
      _heading(context, 'Team', 'Agent ranking and lead distribution'),
      const SectionTitle('Agent ranking this month'),
      if (rank.isEmpty)
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No Sales Agents yet')))
      else
        Card(
          child: Column(children: [
            for (var i = 0; i < rank.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              Builder(builder: (_) {
                final r = asMap(rank[i]);
                final pct = r['target_pct'];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.gold,
                    child: Text(fmtNum(r['rank']),
                        style: const TextStyle(
                            color: AppColors.navy, fontWeight: FontWeight.w800)),
                  ),
                  title: Text(r['name']?.toString() ?? ''),
                  subtitle: Text('Deals won: ${fmtNum(r['deals_won'])}'),
                  trailing: Text(pct == null ? 'No target' : '${toNum(pct)}% of target',
                      style: TextStyle(color: theme.hintColor)),
                );
              }),
            ],
          ]),
        ),
      const SectionTitle('Open leads per Agent', note: 'Use this to spot who is overloaded'),
      BarList(
        color: AppColors.cyan,
        emptyText: 'No Sales Agents yet',
        entries: [
          for (final e in dist)
            MapEntry(asMap(e)['name']?.toString() ?? '', toNum(asMap(e)['open_leads'])),
        ],
      ),
      const SizedBox(height: 24),
    ]);
  }
}

class _Approvals extends StatelessWidget {
  const _Approvals(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _entries(d['approvals_waiting'])
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = items.fold<num>(0, (s, e) => s + e.value);

    return ListView(padding: const EdgeInsets.all(20), children: [
      _heading(
          context,
          'Waiting for you',
          total == 0
              ? 'Nothing is waiting right now.'
              : '${fmtNum(total)} item(s) need a decision.'),
      const SizedBox(height: 16),
      Card(
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              title: Text(humanize(items[i].key)),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: items[i].value > 0 ? AppColors.gold : theme.dividerColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(fmtNum(items[i].value),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: items[i].value > 0 ? AppColors.navy : theme.hintColor)),
              ),
            ),
          ],
        ]),
      ),
    ]);
  }
}