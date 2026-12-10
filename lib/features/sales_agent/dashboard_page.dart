import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../models/profile.dart';
import '../../providers/agent_dashboard_v2_provider.dart';
import '../../providers/theme_provider.dart';
import '../leads/add_lead_screen.dart';

/// 1500000 -> "Rs. 1.50M", 12300 -> "Rs. 12.3K", 800 -> "Rs. 800"
String _short(num n) {
  if (n >= 1000000) return 'Rs. ${(n / 1000000).toStringAsFixed(2)}M';
  if (n >= 1000) return 'Rs. ${(n / 1000).toStringAsFixed(1)}K';
  return 'Rs. ${n.toStringAsFixed(0)}';
}

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final async = ref.watch(agentDashboardV2Provider);

    return ColoredBox(
      color: theme.bgColor,
      child: async.when(
        loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
        error: (e, _) {
          final missing = e.toString().contains('agent_dashboard_v2');
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.error_outline, size: 52, color: theme.dangerColor),
                const SizedBox(height: 12),
                Text('Could not load the dashboard', style: tt.titleLarge),
                const SizedBox(height: 8),
                Text(
                  missing ? 'Script 015 has not been run in Supabase yet.' : e.toString(),
                  textAlign: TextAlign.center,
                  style: tt.bodyMedium?.copyWith(color: theme.textMuted),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(agentDashboardV2Provider),
                  child: const Text('Retry'),
                ),
              ]),
            ),
          );
        },
        data: (d) => _Body(d: d, profile: profile),
      ),
    );
  }
}

// ------------------------------------------------------------------- body

class _Body extends ConsumerWidget {
  const _Body({required this.d, required this.profile});
  final Map<String, dynamic> d;
  final Profile profile;

  Future<void> _addLead(BuildContext context, WidgetRef ref) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddLeadScreen(canAssign: false)),
    );
    if (ok == true) ref.invalidate(agentDashboardV2Provider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final p = asMap(d['profile']);
    final s = asMap(d['stats']);
    final name = (p['full_name']?.toString().trim().isNotEmpty ?? false) ? p['full_name'].toString() : profile.fullName;
    final first = name.trim().split(RegExp(r'\s+')).first;
    final wide = MediaQuery.of(context).size.width >= 900;

    final stats = <_StatDef>[
      _StatDef('Total Leads', toNum(s['total_leads']), 'Assigned + self-added', Icons.people_alt_outlined, 'My Leads'),
      _StatDef('Meetings Today', toNum(s['meetings_today']), 'Scheduled for today', Icons.event_outlined, 'Meetings', filter: 'today'),
      _StatDef('Open Follow-ups', toNum(s['open_followups']), 'Pending / upcoming', Icons.phone_callback_outlined, 'Follow-ups'),
      _StatDef('Quotations', toNum(s['quotations']), 'Created quotations', Icons.description_outlined, 'Quotations'),
      _StatDef('Won Deals', toNum(s['won_deals']), 'Successfully closed', Icons.emoji_events_outlined, 'Deals'),
      _StatDef('Sales Achieved', toNum(s['sales_achieved']), 'Won deal value', Icons.trending_up, 'Deals', money: true),
      _StatDef('Pending Deals', toNum(s['pending_deals']), 'In progress', Icons.star_border, 'My Leads'),
      _StatDef('Overdue Follow-ups', toNum(s['overdue_followups']), 'Needs attention', Icons.warning_amber_outlined, 'Follow-ups', filter: 'overdue'),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 110),
          children: [
            _Header(first: first, onAdd: () => _addLead(context, ref)),
            const SizedBox(height: 14),
            _Hero(name: name, p: p, target: toNum(s['target_revenue']), period: d['period']?.toString() ?? ''),
            const SizedBox(height: 14),
            _StatGrid(stats: stats),
            const SizedBox(height: 14),
            _twoCols(wide, _growthPanel(theme), _targetPanel(theme, s)),
            const SizedBox(height: 14),
            _twoCols(wide, _funnelPanel(theme), _meetingsPanel(theme)),
            const SizedBox(height: 14),
            _twoCols(wide, _activityPanel(theme), _recentPanel(theme)),
            if (d['generated_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Center(
                  child: Text('Updated ${fmtDateTime(d['generated_at'])}', style: tt.labelSmall),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // NOTE: IntrinsicHeight yahan nahi lag sakta, kyunke AppPanel andar LayoutBuilder
  // use karta hai (LayoutBuilder intrinsic height support nahi karta).
  Widget _twoCols(bool wide, Widget a, Widget b) {
    if (!wide) return Column(children: [a, const SizedBox(height: 14), b]);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(flex: 165, child: a),
      const SizedBox(width: 14),
      Expanded(flex: 100, child: b),
    ]);
  }

  // Panel header ke andar chhota text (gradient par white)
  Widget _subLabel(String text, ThemeModel theme) =>
      Text(text, style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)));

  // Panel header ke andar action button (gradient par white)
  Widget _headerAction(String text, VoidCallback onTap, ThemeModel theme) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(text, style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
      ),
    );
  }

  // ------------------------------------------------------------ growth
  Widget _growthPanel(ThemeModel theme) {
    final tt = theme.textTheme;
    final g = asList(d['growth']);
    final sales = [for (final m in g) toNum(asMap(m)['sales']).toDouble()];
    final maxVal = sales.isEmpty ? 1.0 : sales.reduce((a, b) => a > b ? a : b);

    return AppPanel(
      title: 'Sales Growth',
      headerIcon: Icons.bar_chart,
      headerGradient: theme.blueGrad,
      headerTrailing: _subLabel('Monthly overview', theme),
      child: SizedBox(
        height: 160,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (var i = 0; i < sales.length; i++)
              Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 24,
                    height: (sales[i] / (maxVal == 0 ? 1 : maxVal)) * 120 + 10,
                    decoration: BoxDecoration(
                      gradient: theme.blueGrad,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(asMap(g[i])['month'].toString(), style: tt.labelSmall),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ target
  Widget _targetPanel(ThemeModel theme, Map<String, dynamic> s) {
    final tt = theme.textTheme;
    final target = toNum(s['target_revenue']);
    final achieved = toNum(s['sales_achieved']);
    final pct = target > 0 ? (achieved / target).clamp(0.0, 1.0).toDouble() : 0.0;

    return AppPanel(
      title: 'Monthly Target',
      headerIcon: Icons.flag_outlined,
      headerGradient: theme.greenGrad,
      headerTrailing: _subLabel('Won deals only', theme),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: pct,
                  strokeWidth: 12,
                  backgroundColor: theme.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(pct >= 1 ? theme.successColor : theme.tealHighlight),
                ),
              ),
              Text('${(pct * 100).toInt()}%', style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _kv('Achieved', 'Rs. ${fmtNum(achieved)}', theme),
        const SizedBox(height: 8),
        _kv('Remaining', 'Rs. ${fmtNum(target - achieved < 0 ? 0 : target - achieved)}', theme),
      ]),
    );
  }

  Widget _kv(String k, String v, ThemeModel theme) {
    final tt = theme.textTheme;
    return Row(children: [
      Text(k, style: tt.bodySmall),
      const Spacer(),
      Text(v, style: tt.titleSmall),
    ]);
  }

  // ------------------------------------------------------------ funnel
  Widget _funnelPanel(ThemeModel theme) {
    final tt = theme.textTheme;
    final f = asMap(d['funnel']);
    final rows = <MapEntry<String, int>>[
      MapEntry('New Lead', toNum(f['new']).toInt()),
      MapEntry('Contacted', toNum(f['contacted']).toInt()),
      MapEntry('Interested', toNum(f['interested']).toInt()),
      MapEntry('Meeting Scheduled', toNum(f['meeting_scheduled']).toInt()),
      MapEntry('Quotation Sent', toNum(f['quotation_sent']).toInt()),
      MapEntry('Won', toNum(f['won']).toInt()),
    ];
    var max = 0;
    for (final r in rows) {
      if (r.value > max) max = r.value;
    }

    return AppPanel(
      title: 'Lead Conversion Funnel',
      headerIcon: Icons.filter_alt_outlined,
      headerGradient: theme.purpleGrad,
      headerTrailing: _subLabel('Current records', theme),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < rows.length; i++) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(rows[i].key, style: tt.bodySmall),
              Text('${rows[i].value}', style: tt.titleSmall),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: max == 0 ? 0 : rows[i].value / max,
            backgroundColor: theme.surfaceSubtle,
            color: i == rows.length - 1 ? theme.successColor : theme.tealHighlight,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          SizedBox(height: i == rows.length - 1 ? 0 : 12),
        ],
      ]),
    );
  }

  // ---------------------------------------------------------- meetings
  Widget _meetingsPanel(ThemeModel theme) {
    final tt = theme.textTheme;
    final list = asList(d['meetings']);

    return AppPanel(
      title: 'Upcoming Meetings',
      headerIcon: Icons.event_outlined,
      headerGradient: theme.orangeGrad,
      headerTrailing: _headerAction('View calendar', () => NavBus.open('Calendar'), theme),
      child: list.isEmpty
          ? _empty('No upcoming meetings scheduled.', theme)
          : Column(
        children: [
          for (final raw in list)
            Builder(builder: (context) {
              final m = asMap(raw);
              final dt = DateTime.tryParse(m['start'].toString())?.toLocal();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.borderColor),
                    ),
                    child: Column(children: [
                      Text(dt == null ? '-' : DateFormat('d').format(dt), style: tt.titleSmall),
                      Text(dt == null ? '' : DateFormat('MMM').format(dt), style: tt.labelSmall),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((m['lead'] ?? m['title'] ?? 'Meeting').toString(), overflow: TextOverflow.ellipsis, style: tt.titleSmall),
                      Text(
                        [if (dt != null) DateFormat('hh:mm a').format(dt), humanize(m['type'].toString())].join('  •  '),
                        style: tt.labelSmall,
                      ),
                    ]),
                  ),
                ]),
              );
            }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- activity
  Widget _activityPanel(ThemeModel theme) {
    final a = asMap(d['activity']);
    final values = [
      toNum(a['leads']).toDouble(),
      toNum(a['meetings']).toDouble(),
      toNum(a['followups']).toDouble(),
      toNum(a['quotes']).toDouble(),
      toNum(a['deals']).toDouble(),
      toNum(a['actions']).toDouble(),
    ];
    final maxVal = values.isEmpty ? 1.0 : values.reduce((a, b) => a > b ? a : b);

    return AppPanel(
      title: 'Sales Activity',
      headerIcon: Icons.show_chart,
      headerGradient: theme.orangeGrad,
      headerTrailing: _subLabel('This month', theme),
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (var i = 0; i < values.length; i++)
              Container(
                width: 20,
                height: (values[i] / (maxVal == 0 ? 1 : maxVal)) * 120 + 10,
                decoration: BoxDecoration(
                  gradient: theme.orangeGrad,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ recent
  Widget _recentPanel(ThemeModel theme) {
    final tt = theme.textTheme;
    final list = asList(d['recent']);

    return AppPanel(
      title: 'Recent Activity',
      headerIcon: Icons.history,
      headerGradient: theme.purpleGrad,
      headerTrailing: _headerAction('View all', () => NavBus.open('Activity History'), theme),
      child: list.isEmpty
          ? _empty('Your activity will appear here.', theme)
          : Column(
        children: [
          for (final raw in list)
            Builder(builder: (context) {
              final a = asMap(raw);
              final title = (a['description'] ?? humanize(a['type'].toString())).toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: theme.tealHighlight.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(Icons.bolt, size: 16, color: theme.tealHighlight),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall),
                      Text(fmtDateTime(a['at']), style: tt.labelSmall),
                    ]),
                  ),
                ]),
              );
            }),
        ],
      ),
    );
  }

  Widget _empty(String text, ThemeModel theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: Center(child: Text(text, style: theme.textTheme.bodySmall)),
    );
  }
}

// ----------------------------------------------------------------- header

class _Header extends StatelessWidget {
  const _Header({required this.first, required this.onAdd});
  final String first;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Good day, $first 👋', style: tt.headlineMedium),
          const SizedBox(height: 2),
          Text('Here is your personal sales performance at a glance.', style: tt.bodyMedium?.copyWith(color: theme.textMuted)),
        ]),
      ),
      const SizedBox(width: 12),
      FilledButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add Lead'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------------------- hero

class _Hero extends StatelessWidget {
  const _Hero({required this.name, required this.p, required this.target, required this.period});
  final String name;
  final Map<String, dynamic> p;
  final num target;
  final String period;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final l = parts.map((e) => e[0].toUpperCase()).take(2).join();
    return l.isEmpty ? '?' : l;
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final avatar = p['avatar_url']?.toString();
    final code = p['employee_code']?.toString();
    final desg = p['designation']?.toString() ?? 'Sales Executive';
    final w = MediaQuery.of(context).size.width;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: theme.blueGrad,
        boxShadow: [
          BoxShadow(color: theme.blueGrad.colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Flex(
        direction: w >= 700 ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: w >= 700 ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                image: (avatar != null && avatar.isNotEmpty) ? DecorationImage(image: NetworkImage(avatar), fit: BoxFit.cover) : null,
              ),
              child: (avatar != null && avatar.isNotEmpty)
                  ? null
                  : Text(_initials, style: tt.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: tt.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                [desg, if (code != null && code.isNotEmpty) code].join(' · '),
                style: tt.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.8)),
              ),
            ]),
          ]),
          if (w >= 700) const Spacer() else const SizedBox(height: 14),
          Row(
            children: [
              _heroStat(_short(target), 'Monthly target', tt),
              const SizedBox(width: 22),
              _heroStat(period, 'Current period', tt),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStat(String v, String l, TextTheme tt) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
    Text(v, style: tt.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
    Text(l, style: tt.labelSmall?.copyWith(color: Colors.white.withValues(alpha: 0.8))),
  ]);
}

// ------------------------------------------------------------- stat cards

class _StatDef {
  _StatDef(this.title, this.value, this.sub, this.icon, this.tab, {this.filter, this.money = false});
  final String title;
  final num value;
  final String sub;
  final IconData icon;
  final String tab;
  final String? filter;
  final bool money;
}

class _StatGrid extends ConsumerWidget {
  const _StatGrid({required this.stats});
  final List<_StatDef> stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final gradients = [theme.blueGrad, theme.greenGrad, theme.purpleGrad, theme.orangeGrad];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 900 ? 4 : (width >= 500 ? 2 : 1);
        const spacing = 14.0;
        final cardWidth = (width - spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < stats.length; i++)
              SizedBox(
                width: cardWidth,
                child: AppKpiCard(
                  title: stats[i].title,
                  value: stats[i].money ? _short(stats[i].value) : fmtNum(stats[i].value),
                  icon: stats[i].icon,
                  gradient: gradients[i % gradients.length],
                  trendText: stats[i].sub,
                  onTap: () => NavBus.open(stats[i].tab, filter: stats[i].filter),
                ),
              ),
          ],
        );
      },
    );
  }
}