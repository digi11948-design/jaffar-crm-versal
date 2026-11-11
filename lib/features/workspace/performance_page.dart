import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/dash_charts.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/page_kit.dart';
import '../../models/profile.dart';
import '../../providers/agent_dashboard_v2_provider.dart';

class PerformancePage extends ConsumerWidget {
  const PerformancePage({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(agentDashboardV2Provider);
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => errorBox(e, () => ref.invalidate(agentDashboardV2Provider)),
          data: (d) {
            final s = asMap(d['stats']);
            final target = toNum(s['target_revenue']);
            final achieved = toNum(s['sales_achieved']);
            final pct = target > 0 ? (achieved * 100 / target).toDouble() : 0.0;

            final g = asList(d['growth']);
            final labels = [for (final m in g) asMap(m)['month'].toString()];
            final sales = [for (final m in g) toNum(asMap(m)['sales']).toDouble()];
            final tgt = [for (final m in g) toNum(asMap(m)['target']).toDouble()];

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const PageHead('My Performance', 'Personal KPIs, sales activity and conversion performance.'),

                // Stats row
                LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth >= 800 ? 4 : 2;
                  final w = (c.maxWidth - 14 * (cols - 1)) / cols;
                  final stats = [
                    _StatCard('Leads Added', toNum(s['total_leads']), Icons.person_add_alt_1_outlined, AppColors.primary),
                    _StatCard('Meetings Completed', toNum(s['meetings_today']), Icons.event_available_outlined, AppColors.cyan),
                    _StatCard('Follow-ups Completed', toNum(s['open_followups']), Icons.phone_callback_outlined, AppColors.orange),
                    _StatCard('Deals Won', toNum(s['won_deals']), Icons.emoji_events_outlined, AppColors.success),
                  ];
                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [for (final st in stats) SizedBox(width: w, child: st)],
                  );
                }),

                const SizedBox(height: 20),

                // Target & Chart row
                LayoutBuilder(builder: (context, c) {
                  final wide = c.maxWidth >= 700;
                  final targetCard = TiltCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Target vs Achievement', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 20),
                        Center(child: TargetRing(percent: pct)),
                        const SizedBox(height: 20),
                        _kv(theme, 'Monthly target', money(target)),
                        const SizedBox(height: 6),
                        _kv(theme, 'Sales achieved', money(achieved)),
                      ],
                    ),
                  );

                  final growthCard = TiltCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Sales Growth', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 20),
                        GrowthChart(labels: labels, sales: sales, target: tgt),
                      ],
                    ),
                  );

                  if (!wide) {
                    return Column(children: [targetCard, const SizedBox(height: 14), growthCard]);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: targetCard),
                      const SizedBox(width: 14),
                      Expanded(flex: 2, child: growthCard),
                    ],
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _kv(ThemeData theme, String k, String v) => Row(children: [
    Text(k, style: TextStyle(fontSize: 12, color: theme.hintColor)),
    const Spacer(),
    Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
  ]);
}

class _StatCard extends StatelessWidget {
  const _StatCard(this.title, this.value, this.icon, this.color);
  final String title;
  final num value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TiltCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          CountUpText(value: value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
        ],
      ),
    );
  }
}