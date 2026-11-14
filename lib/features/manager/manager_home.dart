import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Leads imports
import '../leads/add_lead_screen.dart';
import 'approvals_page.dart';
import 'my_team_page.dart';
import 'team_leads_page.dart';
import 'sales_documents_page.dart';
import 'meetings_tasks_page.dart';
import 'reports_page.dart';
import 'notifications_page.dart';
import 'my_profile_page.dart';

// Naya Theme Import (Path apne project ke hisaab se check karein)
import '../../app_theme.dart';

class ManagerHome extends StatefulWidget {
  final dynamic profile;

  const ManagerHome({Key? key, this.profile}) : super(key: key);

  @override
  State<ManagerHome> createState() => _ManagerHomeState();
}

class _ManagerHomeState extends State<ManagerHome> with TickerProviderStateMixin {
  late AnimationController _bgAnimationController;

  String _activePage = 'Dashboard';
  int _activeTabIndex = 0;

  double _mouseX = 0;
  double _mouseY = 0;

  // Active Theme check karne ke liye
  ThemeModel get theme => AppThemes.current;

  @override
  void initState() {
    super.initState();
    _bgAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();
  }

  @override
  void dispose() {
    _bgAnimationController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: theme.glassBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isError ? Colors.redAccent : theme.tealHighlight,
            width: 0.8,
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: isError ? Colors.redAccent : theme.tealHighlight,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              message,
              style: TextStyle(color: theme.textMain, fontSize: 13),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleLogout() async {
    try {
      _showSnackBar('Terminating session & logging out...');
      await Supabase.instance.client.auth.signOut();
    } catch (e) {
      _showSnackBar('Logout failed: ${e.toString()}', isError: true);
    }
  }

  void _openAddLeadScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddLeadScreen(canAssign: true),
      ),
    );
    if (result == true) {
      _showSnackBar('Lead added successfully!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: MouseRegion(
        onHover: (event) {
          setState(() {
            _mouseX = (event.position.dx - MediaQuery.of(context).size.width / 2) * 0.001;
            _mouseY = (event.position.dy - MediaQuery.of(context).size.height / 2) * 0.001;
          });
        },
        child: Stack(
          children: [
            // Background animation sirf dark themes ke liye
            if (theme.isDark)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _bgAnimationController,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: _CyberBackgroundPainter(
                          animationValue: _bgAnimationController.value,
                          mouseX: _mouseX,
                          mouseY: _mouseY,
                        ),
                      );
                    },
                  ),
                ),
              ),
            Column(
              children: [
                _buildTopHeader(isDesktop),
                Expanded(
                  child: Row(
                    children: [
                      if (isDesktop) _buildSidebar(),
                      Expanded(
                        // Yahan saare pages ko call kiya gaya hai
                        child: _getPageContent(isDesktop),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      drawer: isDesktop ? null : Drawer(child: _buildSidebar()),
    );
  }

  Widget _buildTopHeader(bool isDesktop) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: theme.glassBg,
        border: Border(bottom: BorderSide(color: theme.borderColor, width: 1)),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            Builder(
              builder: (context) => IconButton(
                icon: Icon(Icons.menu, color: theme.tealHighlight),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.tealHighlight.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor),
            ),
            child: Text('JCRM', style: TextStyle(color: theme.goldLight, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          const SizedBox(width: 12),
          if (isDesktop) ...[
            Text('Jaffar Sales CRM', style: TextStyle(color: theme.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
          const Spacer(),
          if (isDesktop)
            SizedBox(
              width: 250,
              height: 36,
              child: TextField(
                style: TextStyle(fontSize: 13, color: theme.textMain),
                decoration: InputDecoration(
                  hintText: 'Search telemetry, leads...',
                  hintStyle: TextStyle(color: theme.textMuted, fontSize: 12),
                  filled: true,
                  fillColor: theme.bgColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.borderColor)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.goldLight)),
                ),
              ),
            ),
          const SizedBox(width: 16),
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_outlined, color: theme.tealHighlight),
                onPressed: () => setState(() => _activePage = 'Notifications'),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: theme.goldLight, shape: BoxShape.circle),
                  child: Text('5', style: TextStyle(color: theme.bgColor, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.goldLight,
                child: Text('A', style: TextStyle(color: theme.bgColor, fontWeight: FontWeight.bold)),
              ),
              if (isDesktop) ...[
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Alfa (Manager)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.textMain)),
                    Text('alfa@jaffarcrm.com', style: TextStyle(fontSize: 10, color: theme.tealHighlight)),
                  ],
                ),
              ]
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final items = [
      {'title': 'Dashboard', 'icon': Icons.grid_view_rounded},
      {'title': 'Approvals', 'icon': Icons.verified_outlined, 'badge': '5'},
      {'title': 'My Team', 'icon': Icons.people_outline},
      {'title': 'Leads', 'icon': Icons.person_add_alt_1_outlined},
      {'title': 'Sales & Documents', 'icon': Icons.description_outlined},
      {'title': 'Meetings & Tasks', 'icon': Icons.calendar_today_outlined},
      {'title': 'Reports', 'icon': Icons.bar_chart_outlined},
      {'title': 'Notifications', 'icon': Icons.notifications_none_outlined},
      {'title': 'My Profile', 'icon': Icons.account_circle_outlined},
    ];

    return Container(
      width: 240,
      color: theme.glassBg,
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isActive = _activePage == item['title'];
                return InkWell(
                  onTap: () => setState(() => _activePage = item['title'] as String),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? theme.tealHighlight.withOpacity(0.1) : Colors.transparent,
                      border: Border(left: BorderSide(color: isActive ? theme.tealHighlight : Colors.transparent, width: 4)),
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'] as IconData, size: 20, color: isActive ? theme.tealHighlight : theme.textMuted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item['title'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              color: isActive ? theme.tealHighlight : theme.textMain,
                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (item.containsKey('badge'))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10)),
                            child: Text(item['badge'] as String, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // --- THEME SELECTOR DROPDOWN ---
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.bgColor.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.palette, size: 16, color: theme.tealHighlight),
                    const SizedBox(width: 8),
                    Text('Select Theme', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.textMain)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: theme.bgColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: theme.borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: theme.name,
                      isExpanded: true,
                      dropdownColor: theme.glassBg,
                      icon: Icon(Icons.arrow_drop_down, color: theme.tealHighlight),
                      style: TextStyle(fontSize: 12, color: theme.textMain),
                      items: AppThemes.allThemes.map((t) {
                        return DropdownMenuItem<String>(
                          value: t.name,
                          child: Text(t.name),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          AppThemes.current = AppThemes.allThemes.firstWhere((t) => t.name == val);
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: InkWell(
              onTap: _handleLogout,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: Colors.redAccent),
                    SizedBox(width: 10),
                    Text('Logout', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getPageContent(bool isDesktop) {
    switch (_activePage) {
      case 'Dashboard':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroBanner(),
              const SizedBox(height: 20),
              _buildTabsHeader(),
              const SizedBox(height: 20),
              if (_activeTabIndex == 0) ...[
                _buildKpiGrid(context),
                const SizedBox(height: 20),
                _buildChartsSection(context, isDesktop),
                const SizedBox(height: 20),
                _buildActivityFeed(),
              ] else ...[
                _buildPerformanceAnalyticsView(isDesktop),
              ],
            ],
          ),
        );
      case 'Approvals': return const ApprovalsPage();
      case 'My Team': return const MyTeamPage();
      case 'Leads': return const TeamLeadsPage();
      case 'Sales & Documents': return const SalesDocumentsPage();
      case 'Meetings & Tasks': return const MeetingsTasksPage();
      case 'Reports': return const ReportsPage();
      case 'Notifications': return const NotificationsPage();
      case 'My Profile': return const MyProfilePage();
      default: return Center(child: Text('Page not found', style: TextStyle(color: theme.textMain)));
    }
  }

  // --- DASHBOARD COMPONENTS ---

  Widget _buildHeroBanner() {
    return _TiltCard(
      child: _buildGlassCard(
        height: 100,
        border: Border(left: BorderSide(color: theme.tealHighlight, width: 4)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Good day, Alfa', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textMain)),
                  const SizedBox(height: 4),
                  Text('Real-time cybernetic sales metrics and telemetry console.', style: TextStyle(fontSize: 13, color: theme.textMuted)),
                ],
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.tealHighlight,
                foregroundColor: theme.bgColor,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                elevation: 6,
              ),
              onPressed: _openAddLeadScreen,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Lead', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabsHeader() {
    final tabs = ['Executive Overview', 'Performance & Analytics'];
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.borderColor))),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _activeTabIndex == index;
          return InkWell(
            onTap: () => setState(() => _activeTabIndex = index),
            child: Container(
              padding: const EdgeInsets.only(bottom: 10, right: 24),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: isSelected ? theme.tealHighlight : Colors.transparent, width: 2)),
              ),
              child: Text(
                tabs[index],
                style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? theme.tealHighlight : theme.textMuted),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context) {
    final cards = [
      _buildKpiCard('Team Revenue', 'Rs. 4.85M', '↑ 14.2% vs last cycle', theme.goldLight),
      _buildKpiCard('Deals Won', '38', 'Target: 45 deals', theme.tealHighlight),
      _buildKpiCard('Active Agents', '3', 'Beta, Gamma synchronized', const Color(0xFF06B6D4)),
      _buildKpiCard('Pending Approvals', '5', 'Needs authorization', Colors.redAccent, isAlert: true),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(children: cards.map((card) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 12.0), child: card))).toList());
        } else {
          return Column(children: cards.map((card) => Padding(padding: const EdgeInsets.only(bottom: 12.0), child: card)).toList());
        }
      },
    );
  }

  Widget _buildKpiCard(String title, String value, String subtitle, Color borderColor, {bool isAlert = false}) {
    return _TiltCard(
      child: _buildGlassCard(
        height: 110,
        border: Border(left: BorderSide(color: borderColor, width: 4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: theme.textMuted)),
                if (isAlert) Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle)),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: isAlert ? Colors.redAccent : (borderColor == theme.goldLight ? theme.goldLight : theme.textMain))),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(subtitle, style: TextStyle(fontSize: 11, color: isAlert ? Colors.redAccent : theme.tealHighlight, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartsSection(BuildContext context, bool isDesktop) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: _TiltCard(child: _buildRevenueChartCard())),
          const SizedBox(width: 16),
          Expanded(flex: 1, child: _TiltCard(child: _buildGoalGaugeCard())),
        ],
      );
    } else {
      return Column(
        children: [
          _TiltCard(child: _buildRevenueChartCard()),
          const SizedBox(height: 16),
          _TiltCard(child: _buildGoalGaugeCard()),
        ],
      );
    }
  }

  Widget _buildRevenueChartCard() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Team Revenue Trajectory (PKR)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.textMain)),
              Text('May - Sep 2026', style: TextStyle(fontSize: 11, color: theme.tealHighlight)),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(height: 180, child: CustomPaint(size: Size.infinite, painter: _RevenueBarChartPainter(isDark: theme.isDark, tealColor: theme.tealHighlight, goldColor: theme.goldLight))),
        ],
      ),
    );
  }

  Widget _buildGoalGaugeCard() {
    return _buildGlassCard(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Quantum Goal Achievement', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.textMain)),
          ),
          const SizedBox(height: 16),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 130, height: 130,
                child: CircularProgressIndicator(
                  value: 0.65,
                  strokeWidth: 10,
                  backgroundColor: theme.borderColor,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.tealHighlight),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('65%', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: theme.textMain)),
                  Text('ACHIEVED', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: theme.tealHighlight)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Rs. 4.85M generated / Rs. 7.5M Benchmark', style: TextStyle(fontSize: 11, color: theme.textMuted)),
        ],
      ),
    );
  }

  Widget _buildPerformanceAnalyticsView(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _TiltCard(child: _buildKpiCard('Conversion Rate', '24.5%', '↑ 3.2% vs last month', theme.tealHighlight))),
            const SizedBox(width: 16),
            Expanded(child: _TiltCard(child: _buildKpiCard('Avg Deal Size', 'Rs. 125K', '↑ 8.1% vs last month', theme.goldLight))),
            const SizedBox(width: 16),
            Expanded(child: _TiltCard(child: _buildKpiCard('Team Efficiency', '88%', 'Top 10% in company', const Color(0xFF06B6D4)))),
          ],
        ),
        const SizedBox(height: 20),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _TiltCard(child: _buildTeamLeaderboard())),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: _TiltCard(child: _buildDeepAnalyticsChart())),
            ],
          )
        else ...[
          _TiltCard(child: _buildTeamLeaderboard()),
          const SizedBox(height: 20),
          _TiltCard(child: _buildDeepAnalyticsChart()),
        ]
      ],
    );
  }

  Widget _buildTeamLeaderboard() {
    final team = [
      {'name': 'Agent Beta', 'deals': '18 Deals', 'revenue': 'Rs. 1.85M', 'score': 0.95, 'color': theme.tealHighlight},
      {'name': 'Agent Gamma', 'deals': '12 Deals', 'revenue': 'Rs. 1.20M', 'score': 0.75, 'color': theme.goldLight},
      {'name': 'Agent Delta', 'deals': '8 Deals', 'revenue': 'Rs. 0.80M', 'score': 0.55, 'color': const Color(0xFF06B6D4)},
    ];
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Team Leaderboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textMain)),
          const SizedBox(height: 4),
          Text('Agent ranking by revenue this month', style: TextStyle(fontSize: 12, color: theme.textMuted)),
          const SizedBox(height: 20),
          ...team.map((t) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t['name'] as String, style: TextStyle(fontWeight: FontWeight.bold, color: theme.textMain)),
                      Text(t['revenue'] as String, style: TextStyle(fontWeight: FontWeight.bold, color: t['color'] as Color)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t['deals'] as String, style: TextStyle(fontSize: 12, color: theme.textMuted)),
                      Text('${((t['score'] as double) * 100).toInt()}% Target', style: TextStyle(fontSize: 11, color: t['color'] as Color)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: t['score'] as double,
                      backgroundColor: theme.borderColor,
                      valueColor: AlwaysStoppedAnimation<Color>(t['color'] as Color),
                      minHeight: 6,
                    ),
                  )
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildDeepAnalyticsChart() {
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sales Funnel Deep Dive', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textMain)),
          const SizedBox(height: 4),
          Text('Total leads moving through the pipeline', style: TextStyle(fontSize: 12, color: theme.textMuted)),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildFunnelBar('New\n(450)', 1.0, theme.tealHighlight),
              _buildFunnelBar('Contacted\n(320)', 0.7, const Color(0xFF06B6D4)),
              _buildFunnelBar('Meeting\n(150)', 0.35, theme.goldLight),
              _buildFunnelBar('Won\n(38)', 0.1, Colors.greenAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFunnelBar(String label, double heightFactor, Color color) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              height: 120 * heightFactor,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                border: Border.all(color: color, width: 1.5),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: theme.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityFeed() {
    final activities = [
      {'initial': 'B', 'color': theme.tealHighlight, 'agent': 'Agent Beta', 'action': 'logged high-priority lead', 'target': '"Apex Logistics"', 'time': '10 mins ago'},
      {'initial': 'G', 'color': theme.goldLight, 'agent': 'Agent Gamma', 'action': 'updated meeting parameters for', 'target': '"Pizza House & Café"', 'time': '45 mins ago'},
      {'initial': 'B', 'color': const Color(0xFF06B6D4), 'agent': 'Agent Beta', 'action': 'requested lead transfer for', 'target': '"Solar Energy Solutions"', 'time': '2 hours ago'},
    ];
    return _TiltCard(
      child: _buildGlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Real-time Telemetry Stream', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.textMain)),
            const SizedBox(height: 16),
            Column(
              children: activities.map((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.bgColor.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.borderColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: (item['color'] as Color).withOpacity(0.2),
                            child: Text(item['initial'] as String, style: TextStyle(color: item['color'] as Color, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                          const SizedBox(width: 12),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(fontSize: 12, color: theme.textMuted),
                              children: [
                                TextSpan(text: '${item['agent']} ', style: TextStyle(fontWeight: FontWeight.bold, color: theme.textMain)),
                                TextSpan(text: '${item['action']} '),
                                TextSpan(text: item['target'] as String, style: TextStyle(fontWeight: FontWeight.bold, color: item['color'] as Color)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(item['time'] as String, style: TextStyle(fontSize: 10, color: theme.textMuted)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard({required Widget child, Border? border, double? height}) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: border ?? Border.all(color: theme.borderColor),
        boxShadow: [
          BoxShadow(color: theme.isDark ? theme.tealHighlight.withOpacity(0.05) : Colors.black.withOpacity(0.05), blurRadius: 16, spreadRadius: 2),
        ],
      ),
      child: child,
    );
  }
}

// --- Reusable 3D Tilt Widget ---
class _TiltCard extends StatefulWidget {
  final Widget child;
  const _TiltCard({required this.child});
  @override
  State<_TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<_TiltCard> {
  double _rotateX = 0;
  double _rotateY = 0;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (event) {
        final size = context.size;
        if (size == null) return;
        final x = event.localPosition.dx;
        final y = event.localPosition.dy;
        setState(() {
          _rotateX = ((y / size.height) - 0.5) * 0.2;
          _rotateY = ((x / size.width) - 0.5) * -0.2;
        });
      },
      onExit: (_) {
        setState(() {
          _rotateX = 0;
          _rotateY = 0;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateX(_rotateX)
          ..rotateY(_rotateY),
        child: widget.child,
      ),
    );
  }
}

// --- Optimized 3D Cyber Background ---
class _CyberBackgroundPainter extends CustomPainter {
  final double animationValue;
  final double mouseX;
  final double mouseY;

  _CyberBackgroundPainter({required this.animationValue, required this.mouseX, required this.mouseY});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5 + mouseX * 50, size.height * 0.4 + mouseY * 50);
    final radius = size.width * 0.25;

    final wireframePaint = Paint()
      ..color = const Color(0xFF14B8A6).withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final particlePaint = Paint()
      ..color = const Color(0xFFF2C14E).withOpacity(0.3)
      ..style = PaintingStyle.fill;

    for (int i = 1; i <= 5; i++) {
      final ringRadius = (radius / 5) * i;
      canvas.drawCircle(center, ringRadius, wireframePaint);
    }

    const particleCount = 40;
    for (int i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * 2 * math.pi + (animationValue * 2 * math.pi);
      final r = radius + math.sin(angle * 3) * 15;
      final dx = center.dx + r * math.cos(angle);
      final dy = center.dy + r * math.sin(angle);
      canvas.drawCircle(Offset(dx, dy), 1.8, particlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberBackgroundPainter oldDelegate) => true;
}

// --- Revenue Bar Chart ---
class _RevenueBarChartPainter extends CustomPainter {
  final bool isDark;
  final Color tealColor;
  final Color goldColor;

  _RevenueBarChartPainter({required this.isDark, required this.tealColor, required this.goldColor});

  @override
  void paint(Canvas canvas, Size size) {
    final labels = ['May', 'Jun', 'Jul', 'Aug', 'Sep'];
    final values = [0.35, 0.48, 0.62, 0.85, 1.0];
    final double barWidth = size.width / (labels.length * 2);

    final linePaint = Paint()
      ..color = isDark ? const Color(0x22FFFFFF) : const Color(0x22000000)
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    for (int i = 0; i < values.length; i++) {
      final x = (i * 2 + 0.5) * barWidth + barWidth * 0.5;
      final barHeight = size.height * values[i] * 0.8;
      final y = size.height - barHeight;

      final isLast = i == values.length - 1;
      final barPaint = Paint()
        ..color = isLast ? goldColor : tealColor
        ..style = PaintingStyle.fill;

      final RRect rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(4),
      );
      canvas.drawRRect(rect, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}