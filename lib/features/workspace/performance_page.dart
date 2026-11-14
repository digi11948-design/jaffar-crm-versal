import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../models/profile.dart';
import '../../providers/dashboard_providers.dart';

// --- Agent Branding Colors ---
const _primaryTeal = Color(0xFF0F766E);
const _deepTeal = Color(0xFF0B4F4A);
const _brightTeal = Color(0xFF14B8A6);
const _moneyGold = Color(0xFFB7791F);
const _lightTeal = Color(0xFF5EEAD4);
const _lightGold = Color(0xFFF2C14E);
const _bgLight = Color(0xFFF4F7FC);

class PerformancePage extends ConsumerStatefulWidget {
  const PerformancePage({super.key, required this.profile});
  final Profile profile;

  @override
  ConsumerState<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends ConsumerState<PerformancePage> with TickerProviderStateMixin {
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(agentDashboardProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF0A1226) : _bgLight;
    final cardBgColor = isDark ? const Color(0xFF111C3A) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load performance: $e')),
        data: (d) {
          final p = asMap(d['performance']);
          final m = asMap(d['money']);
          final target = toNum(p['target_revenue']);
          final revenue = toNum(p['revenue_pkr']);
          final pctValue = target > 0 ? (revenue / target).clamp(0.0, 1.0) : 0.0;

          return Stack(
            children: [
              // Background Ambient Orbs (3D effect)
              if (!isDark) ...[
                Positioned(
                  top: -100, left: -100,
                  child: AnimatedBuilder(
                    animation: _floatController,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(40 * _floatController.value, 30 * _floatController.value),
                      child: Container(
                        width: 600, height: 600,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [_brightTeal.withValues(alpha: 0.1), Colors.transparent], stops: const [0.0, 0.7]),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -100, right: -100,
                  child: AnimatedBuilder(
                    animation: _floatController,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(-30 * _floatController.value, -40 * _floatController.value),
                      child: Container(
                        width: 500, height: 500,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [_lightGold.withValues(alpha: 0.08), Colors.transparent], stops: const [0.0, 0.7]),
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              // Main Content
              Center(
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
                              style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: theme.hintColor)),
                          const SizedBox(height: 4),
                          Text('My Performance',
                              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                          Text('Personal KPIs, sales activity and conversion performance.',
                              style: TextStyle(color: theme.hintColor)),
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
                                      gradient: const LinearGradient(colors: [_brightTeal, _primaryTeal, _lightGold]),
                                    ),
                                    padding: const EdgeInsets.all(2),
                                    child: Container(
                                      decoration: BoxDecoration(color: isDark ? _bgLight : Colors.white, borderRadius: BorderRadius.circular(14)),
                                      child: Center(child: Text(widget.profile.fullName.substring(0, 1).toUpperCase(), style: const TextStyle(color: _brightTeal, fontSize: 22, fontWeight: FontWeight.bold))),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(widget.profile.fullName, style: TextStyle(color: isDark ? Colors.white : _deepTeal, fontSize: 20, fontWeight: FontWeight.bold)),
                                      Text('Sales Agent • Enterprise APAC CRM', style: TextStyle(color: isDark ? _lightTeal : _primaryTeal, fontSize: 12)),
                                    ],
                                  ),
                                ],
                              ),
                              if (wide) const Spacer() else const SizedBox(height: 20),
                              Wrap(
                                spacing: 12, runSpacing: 12,
                                children: [
                                  _kpiChip('Performance', '${(pctValue * 100).toStringAsFixed(1)}%', '+4.2% Growth', isDark ? _lightTeal : _primaryTeal, isDark),
                                  _kpiChip('Target Revenue', fmtPkr(target), 'Monthly Target', isDark ? _lightGold : _moneyGold, isDark),
                                  _kpiChip('Closed Deals', fmtNum(p['deals_won']), 'Verified', isDark ? Colors.white : _deepTeal, isDark),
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
                                      Text('Target Achievement', style: TextStyle(color: isDark ? Colors.white : _deepTeal, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 20),
                                      SizedBox(
                                        height: 180, width: 180,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            CircularProgressIndicator(
                                              value: pctValue,
                                              strokeWidth: 12,
                                              backgroundColor: (isDark ? _brightTeal : _primaryTeal).withValues(alpha: 0.1),
                                              color: isDark ? _lightGold : _moneyGold,
                                            ),
                                            Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text('${(pctValue * 100).toStringAsFixed(1)}%', style: TextStyle(color: isDark ? _lightTeal : _primaryTeal, fontSize: 32, fontWeight: FontWeight.w900)),
                                                  Text('ACHIEVED', style: TextStyle(color: isDark ? _lightGold : _moneyGold, fontSize: 10, fontWeight: FontWeight.bold)),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      _infoRow('Sales Achieved', fmtPkr(revenue), isDark ? _lightTeal : _primaryTeal, theme, isDark),
                                      const SizedBox(height: 8),
                                      _infoRow('Monthly Target', fmtPkr(target), isDark ? _lightGold : _moneyGold, theme, isDark),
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
                                      Text('Revenue Acceleration', style: TextStyle(color: isDark ? Colors.white : _deepTeal, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 20),
                                      SizedBox(
                                        height: 200,
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                          children: [
                                            _bar(0.4, 'May', isDark ? _brightTeal : _primaryTeal, isDark, theme),
                                            _bar(0.6, 'Jun', isDark ? _brightTeal : _primaryTeal, isDark, theme),
                                            _bar(0.85, 'Jul', isDark ? _lightGold : _moneyGold, isDark, theme),
                                            _bar(0.7, 'Aug', isDark ? _brightTeal : _primaryTeal, isDark, theme),
                                            _bar(1.0, 'Sep', isDark ? _lightTeal : _brightTeal, isDark, theme),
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
                                    Text('Commission Breakdown', style: TextStyle(color: isDark ? Colors.white : _deepTeal, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 20),
                                    _infoRow('Pending', fmtPkr(m['commission_pending_pkr']), AppColors.orange, theme, isDark),
                                    const SizedBox(height: 12),
                                    _infoRow('Approved', fmtPkr(m['commission_approved_pkr']), isDark ? _lightTeal : _primaryTeal, theme, isDark),
                                    const SizedBox(height: 12),
                                    _infoRow('Paid', fmtPkr(m['commission_paid_this_month_pkr']), AppColors.success, theme, isDark),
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
                                    Text('Activity This Month', style: TextStyle(color: isDark ? Colors.white : _deepTeal, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 20),
                                    _infoRow('Leads Created', fmtNum(p['leads_created']), isDark ? _lightTeal : _primaryTeal, theme, isDark),
                                    const SizedBox(height: 12),
                                    _infoRow('Meetings Done', fmtNum(p['meetings_done']), isDark ? _lightTeal : _primaryTeal, theme, isDark),
                                    const SizedBox(height: 12),
                                    _infoRow('Deals Won', fmtNum(p['deals_won']), isDark ? _lightGold : _moneyGold, theme, isDark),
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
              ),
            ],
          );
        },
      ),
    );
  }

  // --- 3D Parallax Card Widget (Hover karne par 3D tilt hota hai) ---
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
                border: Border.all(color: isDark ? _brightTeal.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.05)),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black.withValues(alpha: 0.3) : _primaryTeal.withValues(alpha: 0.08),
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

  Widget _kpiChip(String title, String value, String sub, Color color, bool isDark) {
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
          Text(title, style: TextStyle(color: isDark ? Colors.white54 : _deepTeal.withValues(alpha: 0.6), fontSize: 10, fontWeight: FontWeight.bold)),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
          Text(sub, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 9)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, Color valueColor, ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.2) : _bgLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isDark ? _brightTeal.withValues(alpha: 0.2) : theme.dividerColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: isDark ? Colors.white70 : _deepTeal.withValues(alpha: 0.7), fontSize: 13)),
          Text(value, style: TextStyle(color: valueColor, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _bar(double percent, String label, Color color, bool isDark, ThemeData theme) {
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
        Text(label, style: TextStyle(color: isDark ? Colors.white54 : _deepTeal.withValues(alpha: 0.6), fontSize: 12, fontFamily: 'monospace')),
      ],
    );
  }
}