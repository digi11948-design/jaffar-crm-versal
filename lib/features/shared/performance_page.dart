import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/cyber_background.dart'; // Naya Background
import '../../models/profile.dart';
import '../../providers/dashboard_providers.dart';

class PerformancePage extends ConsumerStatefulWidget {
  const PerformancePage({super.key, required this.profile});
  final Profile profile;

  @override
  ConsumerState<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends ConsumerState<PerformancePage> {
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(agentDashboardProvider);

    // Dynamic theme values
    final isDark = AppThemes.current.isDark;
    final bgColor = AppThemes.current.bgColor;
    final cardBgColor = AppThemes.current.glassBg;
    final teal = AppThemes.current.tealHighlight;
    final gold = AppThemes.current.goldLight;
    final textMain = AppThemes.current.textMain;
    final textMuted = AppThemes.current.textMuted;

    return CyberBackground( // NAYA BACKGROUND
      child: Scaffold(
        backgroundColor: Colors.transparent, // Transparent taake background dikhe
        body: async.when(
          loading: () => Center(child: CircularProgressIndicator(color: teal)),
          error: (e, _) => Center(child: Text('Could not load performance: $e', style: TextStyle(color: textMain))),
          data: (d) {
            final p = asMap(d['performance']);
            final m = asMap(d['money']);
            final target = toNum(p['target_revenue']);
            final revenue = toNum(p['revenue_pkr']);
            final pctValue = target > 0 ? (revenue / target).clamp(0.0, 1.0) : 0.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Header
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('JAFFAR SALES CRM / WORKSPACE',
                            style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: teal)),
                        const SizedBox(height: 4),
                        Text('My Performance',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: textMain)),
                        Text('Personal KPIs, sales activity and conversion performance.',
                            style: TextStyle(color: textMuted)),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Hero Profile
                    _parallaxCard(
                      cardBgColor: cardBgColor,
                      isDark: isDark,
                      child: LayoutBuilder(builder: (context, c) {
                        final wide = c.maxWidth > 700;
                        return Flex(
                          direction: wide ? Axis.horizontal : Axis.vertical,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 60, height: 60,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: LinearGradient(colors: [teal, teal.withValues(alpha: 0.6), gold]),
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  child: Container(
                                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(14)),
                                    child: Center(child: Text(widget.profile.fullName.substring(0, 1).toUpperCase(), style: TextStyle(color: teal, fontSize: 22, fontWeight: FontWeight.bold))),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.profile.fullName, style: TextStyle(color: textMain, fontSize: 20, fontWeight: FontWeight.bold)),
                                    Text('Sales Agent • Enterprise APAC CRM', style: TextStyle(color: textMuted, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                            if (wide) const Spacer() else const SizedBox(height: 20),
                            Wrap(
                              spacing: 12, runSpacing: 12,
                              children: [
                                _kpiChip('Performance', '${(pctValue * 100).toStringAsFixed(1)}%', '+4.2% Growth', teal, textMuted, textMain),
                                _kpiChip('Target Revenue', fmtPkr(target), 'Monthly Target', gold, textMuted, textMain),
                                _kpiChip('Closed Deals', fmtNum(p['deals_won']), 'Verified', textMain, textMuted, textMain),
                              ],
                            ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(height: 24),

                    // Cards Grid
                    LayoutBuilder(builder: (context, constraints) {
                      final wide = constraints.maxWidth > 900;
                      return Column(
                        children: [
                          Flex(
                            direction: wide ? Axis.horizontal : Axis.vertical,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Radial Ring Card
                              Expanded(flex: wide ? 4 : 0, child: _parallaxCard(
                                cardBgColor: cardBgColor,
                                isDark: isDark,
                                child: Column(
                                  children: [
                                    Text('Target Achievement', style: TextStyle(color: textMain, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 20),
                                    SizedBox(
                                      height: 180, width: 180,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          CircularProgressIndicator(
                                            value: pctValue,
                                            strokeWidth: 12,
                                            backgroundColor: teal.withValues(alpha: 0.1),
                                            color: gold,
                                          ),
                                          Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text('${(pctValue * 100).toStringAsFixed(1)}%', style: TextStyle(color: teal, fontSize: 32, fontWeight: FontWeight.w900)),
                                                Text('ACHIEVED', style: TextStyle(color: gold, fontSize: 10, fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    _infoRow('Sales Achieved', fmtPkr(revenue), teal, textMain, textMuted, isDark),
                                    const SizedBox(height: 8),
                                    _infoRow('Monthly Target', fmtPkr(target), gold, textMain, textMuted, isDark),
                                  ],
                                ),
                              )),
                              if (wide) const SizedBox(width: 24) else const SizedBox(height: 24),

                              // Revenue Graph Card
                              Expanded(flex: wide ? 8 : 0, child: _parallaxCard(
                                cardBgColor: cardBgColor,
                                isDark: isDark,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Revenue Acceleration', style: TextStyle(color: textMain, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 20),
                                    SizedBox(
                                      height: 200,
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _bar(0.4, 'May', teal, textMuted),
                                          _bar(0.6, 'Jun', teal, textMuted),
                                          _bar(0.85, 'Jul', gold, textMuted),
                                          _bar(0.7, 'Aug', teal, textMuted),
                                          _bar(1.0, 'Sep', AppThemes.current.successColor, textMuted),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                            ],
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 24),

                    // Commission & Activity
                    LayoutBuilder(builder: (context, constraints) {
                      final wide = constraints.maxWidth > 800;
                      return Flex(
                        direction: wide ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: wide ? 1 : 0,
                            child: _parallaxCard(
                              cardBgColor: cardBgColor,
                              isDark: isDark,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Commission Breakdown', style: TextStyle(color: textMain, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 20),
                                  _infoRow('Pending', fmtPkr(m['commission_pending_pkr']), gold, textMain, textMuted, isDark),
                                  const SizedBox(height: 12),
                                  _infoRow('Approved', fmtPkr(m['commission_approved_pkr']), teal, textMain, textMuted, isDark),
                                  const SizedBox(height: 12),
                                  _infoRow('Paid', fmtPkr(m['commission_paid_this_month_pkr']), AppThemes.current.successColor, textMain, textMuted, isDark),
                                ],
                              ),
                            ),
                          ),
                          if (wide) const SizedBox(width: 24) else const SizedBox(height: 24),
                          Expanded(
                            flex: wide ? 1 : 0,
                            child: _parallaxCard(
                              cardBgColor: cardBgColor,
                              isDark: isDark,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Activity This Month', style: TextStyle(color: textMain, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 20),
                                  _infoRow('Leads Created', fmtNum(p['leads_created']), teal, textMain, textMuted, isDark),
                                  const SizedBox(height: 12),
                                  _infoRow('Meetings Done', fmtNum(p['meetings_done']), teal, textMain, textMuted, isDark),
                                  const SizedBox(height: 12),
                                  _infoRow('Deals Won', fmtNum(p['deals_won']), gold, textMain, textMuted, isDark),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- 3D Parallax Card Widget ---
  Widget _parallaxCard({required Color cardBgColor, required bool isDark, required Widget child}) {
    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Transform(
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001) // Perspective
              ..rotateX((1 - value) * 0.1)
              ..rotateY((1 - value) * -0.1),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppThemes.current.borderColor),
                boxShadow: [
                  BoxShadow(
                    color: AppThemes.current.tealHighlight.withValues(alpha: 0.05),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }

  Widget _kpiChip(String title, String value, String sub, Color color, Color textMuted, Color textMain) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(title, style: TextStyle(color: textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
          Text(sub, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 9)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, Color valueColor, Color textMain, Color textMuted, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppThemes.current.textMain.withValues(alpha: 0.05) : AppThemes.current.bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppThemes.current.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: textMuted, fontSize: 13)),
          Text(value, style: TextStyle(color: valueColor, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _bar(double percent, String label, Color color, Color textMuted) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 45,
          height: 160 * percent,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color, color.withValues(alpha: 0.3)]
            ),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 15, spreadRadius: 2)],
          ),
        ),
        const SizedBox(height: 12),
        Text(label, style: TextStyle(color: textMuted, fontSize: 12, fontFamily: 'monospace')),
      ],
    );
  }
}