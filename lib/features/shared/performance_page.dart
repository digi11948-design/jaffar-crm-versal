import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../models/profile.dart';
import '../../providers/dashboard_providers.dart';
import '../../providers/theme_provider.dart';

/// 1500000 -> "Rs. 1.50M", 12300 -> "Rs. 12.3K", 800 -> "Rs. 800"
String _short(num n) {
  if (n >= 1000000) return 'Rs. ${(n / 1000000).toStringAsFixed(2)}M';
  if (n >= 1000) return 'Rs. ${(n / 1000).toStringAsFixed(1)}K';
  return 'Rs. ${n.toStringAsFixed(0)}';
}

class PerformancePage extends ConsumerStatefulWidget {
  const PerformancePage({super.key, required this.profile});
  final Profile profile;

  @override
  ConsumerState<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends ConsumerState<PerformancePage> {
  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final async = ref.watch(agentDashboardProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero loading/error mein bhi dikhta hai
                _buildHero(theme),
                const SizedBox(height: 24),
                async.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (e, _) => Text(
                    'Could not load performance: $e',
                    textAlign: TextAlign.center,
                    style: tt.bodyLarge?.copyWith(color: theme.dangerColor),
                  ),
                  data: (d) {
                    final p = asMap(d['performance']);
                    final num target = toNum(p['target_revenue']);
                    final num revenue = toNum(p['revenue_pkr']);
                    final int dealsWon = toNum(p['deals_won']).toInt();
                    final int totalDeals = toNum(p['total_deals']).toInt();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildKpis(theme, revenue, target, dealsWon, totalDeals),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Target Progress',
                          headerIcon: Icons.trending_up,
                          headerGradient: theme.greenGrad,
                          child: _buildProgress(theme, revenue, target, dealsWon, totalDeals),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HERO (gradient banner)
  // ---------------------------------------------------------------------
  Widget _buildHero(ThemeModel theme) {
    final tt = theme.textTheme;
    final grad = theme.blueGrad;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: grad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: grad.colors.first.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Performance', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            'Your revenue, target and deals at a glance.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS (responsive width)
  // ---------------------------------------------------------------------
  Widget _buildKpis(ThemeModel theme, num revenue, num target, int dealsWon, int totalDeals) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final double cardWidth = w > 900 ? (w - 48) / 4 : (w > 600 ? (w - 16) / 2 : w);

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          AppKpiCard(
            title: 'Revenue',
            value: _short(revenue),
            icon: Icons.payments_outlined,
            gradient: theme.blueGrad,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Target',
            value: _short(target),
            icon: Icons.flag_outlined,
            gradient: theme.orangeGrad,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Deals Won',
            value: '$dealsWon',
            icon: Icons.emoji_events_outlined,
            gradient: theme.greenGrad,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Total Deals',
            value: '$totalDeals',
            icon: Icons.handshake_outlined,
            gradient: theme.purpleGrad,
            width: cardWidth,
          ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------------
  // TARGET PROGRESS PANEL
  // ---------------------------------------------------------------------
  Widget _buildProgress(ThemeModel theme, num revenue, num target, int dealsWon, int totalDeals) {
    final tt = theme.textTheme;
    final bool hasTarget = target > 0;
    final double ratio = hasTarget ? (revenue / target).toDouble() : 0;
    final double barValue = ratio.clamp(0.0, 1.0);
    final int pct = (ratio * 100).round();
    final Color barColor = ratio >= 1 ? theme.successColor : theme.tealHighlight;
    final int winRate = totalDeals > 0 ? ((dealsWon / totalDeals) * 100).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                hasTarget ? 'Target achieved' : 'No target set',
                style: tt.titleSmall,
              ),
            ),
            if (hasTarget)
              Text('$pct%', style: tt.headlineSmall?.copyWith(color: barColor, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: barValue,
            minHeight: 12,
            backgroundColor: theme.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            _miniStat('Revenue', fmtPkr(revenue), theme.textMain, theme),
            _miniStat('Target', fmtPkr(target), theme.goldLight, theme),
            _miniStat(
              hasTarget && revenue < target ? 'Remaining' : 'Over target',
              fmtPkr((revenue - target).abs()),
              theme.tealHighlight,
              theme,
            ),
          ],
        ),
        Divider(color: theme.borderColor, height: 32),
        Row(
          children: [
            Expanded(child: _miniStat('Deals won', '$dealsWon', theme.successColor, theme)),
            Expanded(child: _miniStat('Total deals', '$totalDeals', theme.tealHighlight, theme)),
            Expanded(child: _miniStat('Win rate', '$winRate%', theme.purpleAccent, theme)),
          ],
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color valueColor, ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label.toUpperCase(), style: tt.labelSmall),
        const SizedBox(height: 4),
        Text(value, style: tt.titleLarge?.copyWith(color: valueColor, fontWeight: FontWeight.w800)),
      ],
    );
  }
}