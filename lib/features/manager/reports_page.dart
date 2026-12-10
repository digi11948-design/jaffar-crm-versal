import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:universal_html/html.dart' as html;

import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String _selectedPeriod = 'This Month';

  static const List<String> _periods = ['This Week', 'This Month', 'This Quarter', 'This Year'];

  bool _isInPeriod(DateTime date, String period) {
    final now = DateTime.now();
    final difference = now.difference(date);
    switch (period) {
      case 'This Week':
        return difference.inDays <= 7;
      case 'This Month':
        return difference.inDays <= 30;
      case 'This Quarter':
        return difference.inDays <= 90;
      case 'This Year':
        return difference.inDays <= 365;
      default:
        return true;
    }
  }

  void _exportReport(Map<String, dynamic> stats, List<Map<String, dynamic>> agents) {
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    List<List<dynamic>> rows = [
      ['Report Period', _selectedPeriod],
      [],
      ['KPI', 'Value'],
      ['Total Revenue', stats['revenue']],
      ['Total Leads', stats['leads']],
      ['Conversion Rate', stats['conversion']],
      ['Deals Won', stats['deals']],
      [],
      ['Top Agents', 'Deals Won', 'Revenue', 'Target (%)'],
    ];

    for (var agent in agents) {
      rows.add([agent['name'], agent['deals'], agent['revenue'], agent['target']]);
    }

    String csvData = const ListToCsvConverter().convert(rows);

    if (kIsWeb) {
      final bytes = html.Blob([csvData], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(bytes);
      html.AnchorElement(href: url)
        ..setAttribute("download", "Sales_Report_${_selectedPeriod.replaceAll(' ', '_')}.csv")
        ..click();
      html.Url.revokeObjectUrl(url);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report Downloaded Successfully!', style: tt.bodyMedium?.copyWith(color: Colors.white)),
          backgroundColor: theme.successColor,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('CSV Export only works on Web version.', style: tt.bodyMedium?.copyWith(color: Colors.white)),
          backgroundColor: theme.dangerColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);
    final agentsAsync = ref.watch(agentsStreamProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: leadsAsync.when(
              loading: () => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(theme, tt, null),
                  const SizedBox(height: 40),
                  Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                ],
              ),
              error: (err, stack) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(theme, tt, null),
                  const SizedBox(height: 24),
                  Text('Error: $err', style: tt.bodyMedium?.copyWith(color: theme.dangerColor)),
                ],
              ),
              data: (allLeads) => _buildReport(allLeads, agentsAsync.value ?? [], theme, tt),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReport(List<dynamic> allLeads, List<dynamic> agentsList, ThemeModel theme, TextTheme tt) {
    // 1. Filter Leads by Period
    final filteredLeads = allLeads.where((l) {
      if (l['created_at'] == null) return false;
      final date = DateTime.tryParse(l['created_at'].toString()) ?? DateTime.now();
      return _isInPeriod(date, _selectedPeriod);
    }).toList();

    // 2. Calculate Stats
    int totalLeads = filteredLeads.length;
    int wonDeals = 0;
    double totalRevenue = 0.0;

    for (var l in filteredLeads) {
      if (l['status']?.toString().toLowerCase() == 'won') {
        wonDeals++;
        final budget = l['budget_pkr'];
        if (budget != null) {
          totalRevenue += (budget is num) ? budget.toDouble() : (double.tryParse(budget.toString()) ?? 0.0);
        }
      }
    }

    double conversionRate = totalLeads > 0 ? (wonDeals / totalLeads) * 100 : 0.0;

    String revenueStr = totalRevenue >= 1000000
        ? 'Rs. ${(totalRevenue / 1000000).toStringAsFixed(2)}M'
        : 'Rs. ${(totalRevenue / 1000).toStringAsFixed(1)}K';

    Map<String, dynamic> currentStats = {
      'revenue': revenueStr,
      'leads': '$totalLeads',
      'conversion': '${conversionRate.toStringAsFixed(1)}%',
      'deals': '$wonDeals',
    };

    // 3. Calculate Top Agents
    final Map<String, Map<String, dynamic>> agentStats = {};
    for (var agent in agentsList) {
      agentStats[agent['id'].toString()] = {
        'name': agent['full_name'] ?? 'Unknown',
        'deals': 0,
        'revenueNum': 0.0,
        'revenue': 'Rs. 0',
      };
    }

    for (var l in filteredLeads) {
      final ownerId = l['owner_id']?.toString();
      if (ownerId != null && l['status']?.toString().toLowerCase() == 'won') {
        if (agentStats.containsKey(ownerId)) {
          agentStats[ownerId]!['deals'] += 1;
          final budget = l['budget_pkr'];
          if (budget != null) {
            agentStats[ownerId]!['revenueNum'] += (budget is num) ? budget.toDouble() : (double.tryParse(budget.toString()) ?? 0.0);
          }
        }
      }
    }

    // Convert and format agents
    final topAgents = agentStats.values.map((a) {
      double rev = a['revenueNum'];
      a['revenue'] = rev >= 1000000 ? 'Rs. ${(rev / 1000000).toStringAsFixed(2)}M' : 'Rs. ${(rev / 1000).toStringAsFixed(1)}K';
      a['target'] = (a['deals'] * 10).clamp(0, 120);
      return a;
    }).where((a) => a['deals'] > 0).toList();

    topAgents.sort((a, b) => (b['revenueNum'] as double).compareTo(a['revenueNum'] as double));
    final displayAgents = topAgents.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHero(theme, tt, () => _exportReport(currentStats, displayAgents)),
        const SizedBox(height: 24),
        _buildKpis(currentStats, theme),
        const SizedBox(height: 24),
        _buildChartsSection(displayAgents, wonDeals, totalLeads, theme, tt),
      ],
    );
  }

  // ---------------------------------------------------------------
  // HERO BANNER
  // ---------------------------------------------------------------
  Widget _buildHero(ThemeModel theme, TextTheme tt, VoidCallback? onExport) {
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
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Reports & Analytics', style: tt.headlineMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                "Analyze your team's performance and sales metrics.",
                style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPeriod,
                    dropdownColor: theme.glassBg,
                    style: tt.bodyMedium,
                    icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                    selectedItemBuilder: (context) => _periods
                        .map((p) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(p, style: tt.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                    ))
                        .toList(),
                    items: _periods.map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value, style: tt.bodyMedium));
                    }).toList(),
                    onChanged: (newValue) => setState(() => _selectedPeriod = newValue!),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: onExport,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Export Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: grad.colors.last,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------
  Widget _buildKpis(Map<String, dynamic> stats, ThemeModel theme) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final double cardWidth = w > 900 ? (w - 48) / 4 : (w > 600 ? (w - 16) / 2 : w);

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          AppKpiCard(
            title: 'Total Revenue',
            value: stats['revenue'],
            icon: Icons.payments,
            gradient: theme.orangeGrad,
            trendText: _selectedPeriod,
            trendIcon: null,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Total Leads',
            value: stats['leads'],
            icon: Icons.people_alt,
            gradient: theme.blueGrad,
            trendText: _selectedPeriod,
            trendIcon: null,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Conversion Rate',
            value: stats['conversion'],
            icon: Icons.trending_up,
            gradient: theme.purpleGrad,
            trendText: _selectedPeriod,
            trendIcon: null,
            width: cardWidth,
          ),
          AppKpiCard(
            title: 'Deals Won',
            value: stats['deals'],
            icon: Icons.emoji_events,
            gradient: theme.greenGrad,
            trendText: _selectedPeriod,
            trendIcon: null,
            width: cardWidth,
          ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------
  // CHART + LEADERBOARD PANELS
  // ---------------------------------------------------------------
  Widget _buildChartsSection(List<Map<String, dynamic>> agents, int wonDeals, int totalLeads, ThemeModel theme, TextTheme tt) {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 800;

      final Widget chartPanel = AppPanel(
        title: 'Sales Performance ($_selectedPeriod)',
        headerIcon: Icons.bar_chart,
        headerGradient: theme.blueGrad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Revenue trend over time', style: tt.bodySmall),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildBar('P1', 0.3, theme.tealHighlight, tt),
                  _buildBar('P2', 0.5, theme.successColor, tt),
                  _buildBar('P3', 0.4, theme.goldLight, tt),
                  _buildBar('P4', wonDeals > 0 ? 0.8 : 0.1, theme.dangerColor, tt),
                  _buildBar('P5', totalLeads > 0 ? 0.9 : 0.1, theme.tealHighlight, tt),
                  _buildBar('P6', 1.0, theme.goldLight, tt),
                ],
              ),
            ),
          ],
        ),
      );

      final Widget leaderboardPanel = AppPanel(
        title: 'Top Performing Agents',
        headerIcon: Icons.military_tech,
        headerGradient: theme.purpleGrad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ranked by revenue ($_selectedPeriod)', style: tt.bodySmall),
            const SizedBox(height: 16),
            if (agents.isEmpty)
              Text('No won deals in this period.', style: tt.bodyMedium?.copyWith(color: theme.textMuted))
            else
              ...agents.map((agent) {
                final String name = agent['name'].toString();
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: theme.tealHighlight.withValues(alpha: 0.15),
                            child: Text(
                              name.isNotEmpty ? name[0] : '?',
                              style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Text(agent['revenue'], style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.goldLight)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${agent['deals']} Deals Won', style: tt.labelSmall),
                          Text('${agent['target']}% Target', style: tt.labelSmall?.copyWith(color: theme.tealHighlight)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (agent['target'] as num) / 120.0,
                          backgroundColor: theme.borderColor,
                          valueColor: AlwaysStoppedAnimation<Color>(theme.tealHighlight),
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      );

      if (isWide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: chartPanel),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: leaderboardPanel),
          ],
        );
      } else {
        return Column(
          children: [chartPanel, const SizedBox(height: 16), leaderboardPanel],
        );
      }
    });
  }

  Widget _buildBar(String label, double heightFactor, Color color, TextTheme tt) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 30,
          height: 150 * heightFactor,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: 1.5),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: tt.labelSmall?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}