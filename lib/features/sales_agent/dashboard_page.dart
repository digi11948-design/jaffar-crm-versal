import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../core/widgets/dash_charts.dart';
import '../../core/widgets/motion.dart';
import '../../models/profile.dart';
import '../../providers/agent_dashboard_v2_provider.dart';
import '../leads/add_lead_screen.dart';

const _symbolFonts = [
  'Noto Sans Symbols',
  'Noto Sans Symbols 2',
  'Segoe UI Symbol',
  'Arial Unicode MS',
];

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(agentDashboardV2Provider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) {
        final missing = e.toString().contains('agent_dashboard_v2');
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, size: 52, color: AppColors.danger),
              const SizedBox(height: 12),
              const Text('Could not load the dashboard',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                missing
                    ? 'Script 015 has not been run in Supabase yet.'
                    : e.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: () => ref.invalidate(agentDashboardV2Provider),
                  child: const Text('Retry')),
            ]),
          ),
        );
      },
      data: (d) => _Body(d: d, profile: profile),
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
    final theme = Theme.of(context);
    final p = asMap(d['profile']);
    final s = asMap(d['stats']);
    final name = (p['full_name']?.toString().trim().isNotEmpty ?? false)
        ? p['full_name'].toString()
        : profile.fullName;
    final first = name.trim().split(RegExp(r'\s+')).first;

    final wide = MediaQuery.of(context).size.width >= 900;

    final stats = <_StatDef>[
      _StatDef('Total Leads', toNum(s['total_leads']), 'Assigned + self-added',
          '♙', AppColors.mint, 'My Leads'),
      _StatDef('Meetings Today', toNum(s['meetings_today']),
          'Scheduled for today', '▦', AppColors.mint, 'Meetings',
          filter: 'today'),
      _StatDef('Open Follow-ups', toNum(s['open_followups']),
          'Pending / upcoming', '◷', AppColors.gold, 'Follow-ups'),
      _StatDef('Quotations', toNum(s['quotations']), 'Created quotations', '▤',
          const Color(0xFF8B7CF6), 'Quotations'),
      _StatDef('Won Deals', toNum(s['won_deals']), 'Successfully closed', '◇',
          AppColors.mint, 'Deals'),
      _StatDef('Sales Achieved', toNum(s['sales_achieved']), 'Won deal value',
          '↗', AppColors.mint, 'Deals',
          money: true),
      _StatDef('Pending Deals', toNum(s['pending_deals']), 'In progress', '☆',
          AppColors.gold, 'My Leads'),
      _StatDef('Overdue Follow-ups', toNum(s['overdue_followups']),
          'Needs attention', '!', AppColors.danger, 'Follow-ups',
          filter: 'overdue'),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 110),
          children: [
            Reveal(child: _Header(first: first, onAdd: () => _addLead(context, ref))),
            const SizedBox(height: 14),
            Reveal(
                delay: const Duration(milliseconds: 80),
                child: _Hero(
                    name: name,
                    p: p,
                    target: toNum(s['target_revenue']),
                    period: d['period']?.toString() ?? '')),
            const SizedBox(height: 14),
            _StatGrid(stats: stats),
            const SizedBox(height: 14),
            _twoCols(
              wide,
              Reveal(
                  delay: const Duration(milliseconds: 520),
                  child: _growthPanel(context)),
              Reveal(
                  delay: const Duration(milliseconds: 600),
                  child: _targetPanel(context, s)),
            ),
            const SizedBox(height: 14),
            _twoCols(
              wide,
              Reveal(
                  delay: const Duration(milliseconds: 680),
                  child: _funnelPanel(context)),
              Reveal(
                  delay: const Duration(milliseconds: 760),
                  child: _meetingsPanel(context)),
            ),
            const SizedBox(height: 14),
            _twoCols(
              wide,
              Reveal(
                  delay: const Duration(milliseconds: 840),
                  child: _activityPanel(context)),
              Reveal(
                  delay: const Duration(milliseconds: 920),
                  child: _recentPanel(context)),
            ),
            if (d['generated_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Center(
                  child: Text('Updated ${fmtDateTime(d['generated_at'])}',
                      style: TextStyle(color: theme.hintColor, fontSize: 11)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _twoCols(bool wide, Widget a, Widget b) {
    if (!wide) {
      return Column(children: [a, const SizedBox(height: 14), b]);
    }
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(flex: 165, child: a),
        const SizedBox(width: 14),
        Expanded(flex: 100, child: b),
      ]),
    );
  }

  // ---- panels

  Widget _panelHead(BuildContext context, String title, String sub,
      {Widget? action}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ),
        if (action != null)
          action
        else
          Text(sub, style: TextStyle(fontSize: 11, color: theme.hintColor)),
      ]),
    );
  }

  Widget _pillButton(BuildContext context, String text, VoidCallback onTap) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurface2 : AppColors.lightSurface2,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: dark ? AppColors.mintLight : AppColors.forest)),
      ),
    );
  }

  Widget _growthPanel(BuildContext context) {
    final g = asList(d['growth']);
    final labels = [for (final m in g) asMap(m)['month'].toString()];
    final sales = [for (final m in g) toNum(asMap(m)['sales']).toDouble()];
    final target = [for (final m in g) toNum(asMap(m)['target']).toDouble()];
    final theme = Theme.of(context);
    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Sales Growth', 'Monthly overview'),
        GrowthChart(labels: labels, sales: sales, target: target),
        const SizedBox(height: 6),
        Row(children: [
          const _Dot(AppColors.mint),
          const SizedBox(width: 5),
          Text('Sales', style: TextStyle(fontSize: 11, color: theme.hintColor)),
          const SizedBox(width: 14),
          const _Dot(AppColors.gold),
          const SizedBox(width: 5),
          Text('Target pace',
              style: TextStyle(fontSize: 11, color: theme.hintColor)),
        ]),
      ]),
    );
  }

  Widget _targetPanel(BuildContext context, Map<String, dynamic> s) {
    final theme = Theme.of(context);
    final target = toNum(s['target_revenue']);
    final achieved = toNum(s['sales_achieved']);
    final pct = target > 0 ? (achieved * 100 / target).toDouble() : 0.0;
    final remaining = target > achieved ? target - achieved : 0;
    final frac = target > 0 ? (achieved / target).clamp(0, 1).toDouble() : 0.0;
    final dark = theme.brightness == Brightness.dark;

    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Monthly Target', 'Won deals only'),
        Center(child: TargetRing(percent: pct)),
        const SizedBox(height: 14),
        _kv(theme, 'Achieved', 'Rs. ${fmtNum(achieved)}'),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          key: ValueKey(frac),
          tween: Tween<double>(begin: 0, end: frac),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, v, child) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: v,
              minHeight: 8,
              color: AppColors.mint,
              backgroundColor:
              dark ? AppColors.darkSurface2 : AppColors.lightSurface2,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _kv(theme, 'Remaining', 'Rs. ${fmtNum(remaining)}'),
      ]),
    );
  }

  Widget _kv(ThemeData theme, String k, String v) => Row(children: [
    Text(k, style: TextStyle(fontSize: 12, color: theme.hintColor)),
    const Spacer(),
    Text(v, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
  ]);

  Widget _funnelPanel(BuildContext context) {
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
    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Lead Conversion Funnel', 'Current records'),
        for (var i = 0; i < rows.length; i++)
          FunnelBar(
              label: rows[i].key, value: rows[i].value, max: max, index: i),
      ]),
    );
  }

  Widget _meetingsPanel(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final list = asList(d['meetings']);
    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Upcoming Meetings', '',
            action: _pillButton(
                context, 'View calendar', () => NavBus.open('Calendar'))),
        if (list.isEmpty)
          _empty(theme, 'No upcoming meetings scheduled.')
        else
          for (final raw in list)
            Builder(builder: (context) {
              final m = asMap(raw);
              final dt = DateTime.tryParse(m['start'].toString())?.toLocal();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: dark
                          ? AppColors.darkSurface2
                          : AppColors.lightSurface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(children: [
                      Text(dt == null ? '-' : DateFormat('d').format(dt),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      Text(dt == null ? '' : DateFormat('MMM').format(dt),
                          style:
                          TextStyle(fontSize: 10, color: theme.hintColor)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              (m['lead'] ?? m['title'] ?? 'Meeting').toString(),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          Text(
                              [
                                if (dt != null) DateFormat('hh:mm a').format(dt),
                                humanize(m['type'].toString()),
                              ].join('  •  '),
                              style: TextStyle(
                                  fontSize: 11, color: theme.hintColor)),
                        ]),
                  ),
                ]),
              );
            }),
      ]),
    );
  }

  Widget _activityPanel(BuildContext context) {
    final a = asMap(d['activity']);
    const labels = ['Leads', 'Meetings', 'Follow-ups', 'Quotes', 'Deals', 'Actions'];
    final values = [
      toNum(a['leads']).toDouble(),
      toNum(a['meetings']).toDouble(),
      toNum(a['followups']).toDouble(),
      toNum(a['quotes']).toDouble(),
      toNum(a['deals']).toDouble(),
      toNum(a['actions']).toDouble(),
    ];
    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Sales Activity', 'This month'),
        ActivityChart(labels: labels, values: values),
      ]),
    );
  }

  Widget _recentPanel(BuildContext context) {
    final theme = Theme.of(context);
    final list = asList(d['recent']);
    IconData iconOf(String t) {
      switch (t) {
        case 'lead_created':
          return Icons.person_add_alt_1_outlined;
        case 'call':
          return Icons.phone_outlined;
        case 'meeting':
          return Icons.event_outlined;
        case 'follow_up':
          return Icons.phone_callback_outlined;
        case 'quotation':
          return Icons.request_quote_outlined;
        case 'deal':
          return Icons.handshake_outlined;
        case 'whatsapp':
          return Icons.chat_outlined;
        default:
          return Icons.bolt_outlined;
      }
    }

    return TiltCard(
      maxTilt: 0.02,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _panelHead(context, 'Recent Activity', '',
            action: _pillButton(
                context, 'View all', () => NavBus.open('Activity History'))),
        if (list.isEmpty)
          _empty(theme, 'Your activity will appear here.')
        else
          for (final raw in list)
            Builder(builder: (context) {
              final a = asMap(raw);
              final type = a['type'].toString();
              final title = (a['description'] ?? humanize(type)).toString();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.mint.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(iconOf(type), size: 16, color: AppColors.forest),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700)),
                          Text(
                              [
                                if (a['lead'] != null) a['lead'].toString(),
                                fmtDateTime(a['at']),
                              ].join('  •  '),
                              style: TextStyle(
                                  fontSize: 11, color: theme.hintColor)),
                        ]),
                  ),
                ]),
              );
            }),
      ]),
    );
  }

  Widget _empty(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 34),
    child: Center(
      child: Text(text,
          style: TextStyle(color: theme.hintColor, fontSize: 13)),
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

// ----------------------------------------------------------------- header

class _Header extends StatelessWidget {
  const _Header({required this.first, required this.onAdd});
  final String first;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('JAFFAR SALES CRM / WORKSPACE',
              style: TextStyle(
                  fontSize: 10.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: dark ? AppColors.mint : AppColors.forest)),
          const SizedBox(height: 4),
          Text('Good day, $first 👋',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Here is your personal sales performance at a glance.',
              style: TextStyle(fontSize: 13, color: theme.hintColor)),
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

class _Hero extends StatelessWidget {
  const _Hero({
    required this.name,
    required this.p,
    required this.target,
    required this.period,
  });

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
    final avatar = p['avatar_url']?.toString();
    final code = p['employee_code']?.toString();
    final desg = p['designation']?.toString() ?? 'Sales Executive';
    final w = MediaQuery.of(context).size.width;

    final right = Row(mainAxisSize: MainAxisSize.min, children: [
      _heroStat('Rs. ${fmtNum(target)}', 'Monthly target'),
      const SizedBox(width: 22),
      _heroStat(period, 'Current period'),
    ]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF083A35), Color(0xFF0F5A4E), AppColors.mint],
          stops: [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withValues(alpha: 0.35),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Flex(
        direction: w >= 700 ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment:
        w >= 700 ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white54, width: 2),
                gradient: const LinearGradient(
                    colors: [AppColors.mintLight, AppColors.mint]),
                image: (avatar != null && avatar.isNotEmpty)
                    ? DecorationImage(
                    image: NetworkImage(avatar), fit: BoxFit.cover)
                    : null,
              ),
              child: (avatar != null && avatar.isNotEmpty)
                  ? null
                  : Text(_initials,
                  style: const TextStyle(
                      color: AppColors.deep,
                      fontWeight: FontWeight.w800,
                      fontSize: 17)),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  [desg, if (code != null && code.isNotEmpty) code].join(' · '),
                  style: const TextStyle(color: Color(0xFFBFE9DF), fontSize: 12)),
            ]),
          ]),
          if (w >= 700) const Spacer() else const SizedBox(height: 14),
          right,
        ],
      ),
    );
  }

  Widget _heroStat(String v, String l) =>
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(v,
            style: const TextStyle(
                color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
        Text(l, style: const TextStyle(color: Color(0xFFBFE9DF), fontSize: 11)),
      ]);
}

// ------------------------------------------------------------- stat cards

class _StatDef {
  _StatDef(this.title, this.value, this.sub, this.glyph, this.color, this.tab,
      {this.filter, this.money = false});
  final String title;
  final num value;
  final String sub;
  final String glyph;
  final Color color;
  final String tab;
  final String? filter;
  final bool money;
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.stats});
  final List<_StatDef> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 800 ? 4 : (c.maxWidth >= 450 ? 2 : 1);
      const gap = 14.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (var i = 0; i < stats.length; i++)
          SizedBox(
            width: w,
            child: Reveal(
              delay: Duration(milliseconds: 160 + i * 70),
              child: _StatCard(def: stats[i]),
            ),
          ),
      ]);
    });
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.def});
  final _StatDef def;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final valueStyle = const TextStyle(fontSize: 30, fontWeight: FontWeight.w800);

    return TiltCard(
      padding: EdgeInsets.zero,
      onTap: () => NavBus.open(def.tab, filter: def.filter),
      child: Stack(children: [
        Positioned(
          right: -22,
          top: -22,
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                def.color.withValues(alpha: dark ? 0.30 : 0.22),
                def.color.withValues(alpha: 0.0),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(def.title,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.hintColor)),
              ),
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Text(def.glyph,
                    style: TextStyle(
                        fontSize: 13,
                        color: dark ? AppColors.mint : AppColors.forest,
                        fontFamilyFallback: _symbolFonts)),
              ),
            ]),
            const SizedBox(height: 12),
            CountUpText(
                value: def.value,
                prefix: def.money ? 'Rs. ' : '',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(def.sub, style: TextStyle(fontSize: 11, color: theme.hintColor)),
          ]),
        ),
      ]),
    );
  }
}