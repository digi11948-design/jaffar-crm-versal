import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../leads/add_lead_screen.dart';
import 'approvals_page.dart';
import 'my_team_page.dart';
import 'team_leads_page.dart';
import 'sales_documents_page.dart';
import 'meetings_tasks_page.dart';
import 'reports_page.dart';
import '../shared/notifications_page.dart';
import '../shared/profile_page.dart';
import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class ManagerHome extends ConsumerStatefulWidget {
  final dynamic profile;

  const ManagerHome({super.key, this.profile});

  @override
  ConsumerState<ManagerHome> createState() => _ManagerHomeState();
}

class _ManagerHomeState extends ConsumerState<ManagerHome> {
  static const double _targetRevenue = 7500000.0;

  String _activePage = 'Dashboard';
  int _activeTabIndex = 0;
  String? _pendingLeadId;
  bool _loggingOut = false;

  ThemeModel get theme => AppThemes.current;

  // ---------------------------------------------------------------------------
  // Safe profile helpers (profile dynamic hai - Map ho ya model, crash nahi hoga)
  // ---------------------------------------------------------------------------
  String? get _profileName {
    try {
      final dynamic p = widget.profile;
      if (p == null) return null;
      final dynamic n = p is Map ? (p['full_name'] ?? p['fullName']) : p.fullName;
      if (n is String && n.trim().isNotEmpty) return n.trim();
    } catch (_) {}
    return null;
  }

  String? get _profileEmail {
    try {
      final dynamic p = widget.profile;
      if (p == null) return null;
      final dynamic e = p is Map ? p['email'] : p.email;
      if (e is String && e.trim().isNotEmpty) return e.trim();
    } catch (_) {}
    return null;
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good Morning';
    if (hour >= 12 && hour < 17) return 'Good Afternoon';
    if (hour >= 17 && hour < 21) return 'Good Evening';
    return 'Good Night';
  }

  String _formatPkr(double value) {
    return value >= 1000000
        ? 'Rs. ${(value / 1000000).toStringAsFixed(2)}M'
        : 'Rs. ${(value / 1000).toStringAsFixed(1)}K';
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: theme.glassBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isError ? theme.dangerColor : theme.tealHighlight,
            width: 0.8,
          ),
        ),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: isError ? theme.dangerColor : theme.tealHighlight,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      _showSnackBar('Logging out...');
      await Supabase.instance.client.auth.signOut();
    } catch (e) {
      _loggingOut = false;
      _showSnackBar('Logout failed: ${e.toString()}', isError: true);
    }
  }

  Future<void> _openAddLeadScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddLeadScreen(canAssign: true)),
    );
    if (!mounted) return;
    if (result == true) {
      _showSnackBar('Lead added successfully!');
    }
  }

  void _goToPage(String page, {String? leadId}) {
    setState(() {
      _activePage = page;
      _pendingLeadId = leadId;
    });
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // Shell sirf pending COUNT watch karta hai (select) - poori leads list nahi.
  // Is se har stream emit pe poora shell rebuild nahi hota.
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 900;

    final int pendingCount = ref.watch(
      leadsStreamProvider.select((async) {
        final list = async.valueOrNull;
        if (list == null) return 0;
        return list.where((l) => l['approval_status'] == 'pending').length;
      }),
    );

    return Scaffold(
      backgroundColor: theme.bgColor,
      drawer: isDesktop ? null : Drawer(child: _buildSidebar(pendingCount)),
      body: Column(
        children: [
          _buildTopHeader(isDesktop, pendingCount),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isDesktop) _buildSidebar(pendingCount),
                Expanded(child: _getPageContent(isDesktop, pendingCount)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TOP HEADER
  // ---------------------------------------------------------------------------
  Widget _buildTopHeader(bool isDesktop, int pendingCount) {
    final name = _profileName;
    final email = _profileEmail;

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
              color: theme.tealHighlight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor),
            ),
            child: Text(
              'JCRM',
              style: theme.textTheme.titleSmall?.copyWith(color: theme.goldLight, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          if (isDesktop)
            Text(
              'Jaffar Sales CRM',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          const Spacer(),
          if (isDesktop)
            SizedBox(
              width: 250,
              height: 36,
              child: TextField(
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Search telemetry, leads...',
                  hintStyle: theme.textTheme.bodySmall,
                  filled: true,
                  fillColor: theme.bgColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.goldLight),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 16),
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_outlined, color: theme.tealHighlight),
                onPressed: () => _goToPage('Notifications'),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: theme.goldLight, shape: BoxShape.circle),
                    child: Text(
                      '$pendingCount',
                      style: TextStyle(color: theme.bgColor, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.goldLight,
            child: Text(
              name != null ? name.substring(0, 1).toUpperCase() : 'M',
              style: TextStyle(color: theme.bgColor, fontWeight: FontWeight.bold),
            ),
          ),
          if (isDesktop) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${name ?? 'Manager'} (Manager)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    email ?? 'manager@jaffarcrm.com',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.tealHighlight),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SIDEBAR
  // ---------------------------------------------------------------------------
  Widget _buildSidebar(int pendingCount) {
    final items = <Map<String, dynamic>>[
      {'title': 'Dashboard', 'icon': Icons.grid_view_rounded},
      {'title': 'Approvals', 'icon': Icons.verified_outlined, 'badge': pendingCount > 0 ? pendingCount.toString() : null},
      {'title': 'My Team', 'icon': Icons.people_outline},
      {'title': 'Leads', 'icon': Icons.person_add_alt_1_outlined},
      {'title': 'Sales & Documents', 'icon': Icons.description_outlined},
      {'title': 'Meetings & Tasks', 'icon': Icons.calendar_today_outlined},
      {'title': 'Reports', 'icon': Icons.bar_chart_outlined},
      {'title': 'Notifications', 'icon': Icons.notifications_none_outlined},
      {'title': 'My Profile', 'icon': Icons.account_circle_outlined},
    ];

    final bool themeInList = AppThemes.allThemes.any((t) => t.name == theme.name);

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
                  onTap: () {
                    final scaffold = Scaffold.maybeOf(context);
                    if (scaffold != null && scaffold.isDrawerOpen) scaffold.closeDrawer();
                    _goToPage(item['title'] as String);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isActive ? theme.tealHighlight.withValues(alpha: 0.1) : Colors.transparent,
                      border: Border(
                        left: BorderSide(color: isActive ? theme.tealHighlight : Colors.transparent, width: 4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'] as IconData, size: 20, color: isActive ? theme.tealHighlight : theme.textMuted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item['title'] as String,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isActive ? theme.tealHighlight : theme.textMain,
                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                        if (item['badge'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: theme.dangerColor, borderRadius: BorderRadius.circular(10)),
                            child: Text(
                              item['badge'] as String,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.textMain),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.bgColor.withValues(alpha: 0.5),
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
                    Text('Select Theme', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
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
                      value: themeInList ? theme.name : null,
                      isExpanded: true,
                      dropdownColor: theme.glassBg,
                      icon: Icon(Icons.arrow_drop_down, color: theme.tealHighlight),
                      style: theme.textTheme.bodySmall,
                      items: AppThemes.allThemes.map((t) {
                        return DropdownMenuItem<String>(value: t.name, child: Text(t.name));
                      }).toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        final selected = AppThemes.allThemes.firstWhere((t) => t.name == val);
                        ref.read(themeModeProvider.notifier).state = selected;
                        AppThemes.current = selected;
                        setState(() {}); // UI refresh ke liye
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
                  color: theme.dangerColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.dangerColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: theme.dangerColor),
                    const SizedBox(width: 10),
                    Text(
                      'Logout',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.dangerColor, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PAGE SWITCH
  // ---------------------------------------------------------------------------
  Widget _getPageContent(bool isDesktop, int pendingCount) {
    switch (_activePage) {
      case 'Dashboard':
        return _buildDashboard(isDesktop, pendingCount);
      case 'Approvals':
        return ApprovalsPage();
      case 'My Team':
        return MyTeamPage();
      case 'Leads':
        return TeamLeadsPage(initialLeadId: _pendingLeadId);
      case 'Sales & Documents':
        return SalesDocumentsPage();
      case 'Meetings & Tasks':
        return MeetingsTasksPage();
      case 'Reports':
        return ReportsPage();
      case 'Notifications':
        return NotificationsPage(
          onNavigate: (String pageName, String? id) => _goToPage(pageName, leadId: id),
        );
      case 'My Profile':
        return ProfilePage();
      default:
        return Center(child: Text('Page not found', style: TextStyle(color: theme.textMain)));
    }
  }

  // ---------------------------------------------------------------------------
  // DASHBOARD (leads + agents sirf yahan watch hote hain)
  // ---------------------------------------------------------------------------
  Widget _buildDashboard(bool isDesktop, int pendingCount) {
    return Consumer(
      builder: (context, ref, _) {
        final leadsAsync = ref.watch(leadsStreamProvider);
        final agentsAsync = ref.watch(agentsStreamProvider);

        // Pehli baar data nahi aya:
        if (!leadsAsync.hasValue) {
          if (leadsAsync.hasError) {
            return _buildErrorState(
              leadsAsync.error,
                  () => ref.invalidate(leadsStreamProvider),
            );
          }
          return Center(child: CircularProgressIndicator(color: theme.tealHighlight));
        }

        final List<Map<String, dynamic>> leads = leadsAsync.value!
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        int dealsWon = 0;
        double totalRevenue = 0.0;
        for (final l in leads) {
          if (l['status']?.toString().toLowerCase() == 'won') {
            dealsWon++;
            final budget = l['budget_pkr'];
            if (budget is num) {
              totalRevenue += budget.toDouble();
            } else if (budget != null) {
              totalRevenue += double.tryParse(budget.toString()) ?? 0.0;
            }
          }
        }

        final int activeAgents =
            agentsAsync.valueOrNull?.where((a) => a['status'] == 'active').length ?? 0;

        final double goalPercentage = (totalRevenue / _targetRevenue).clamp(0.0, 1.0).toDouble();
        final String revenueStr = _formatPkr(totalRevenue);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroBanner(),
              const SizedBox(height: 24),
              _buildTabsHeader(),
              const SizedBox(height: 24),
              if (_activeTabIndex == 0) ...[
                _buildKpiGrid(
                  pendingCount,
                  totalRevenue: revenueStr,
                  dealsWon: dealsWon,
                  activeAgents: activeAgents,
                ),
                const SizedBox(height: 24),
                _buildChartsSection(
                  isDesktop,
                  goalPercentage: goalPercentage,
                  totalRevenue: revenueStr,
                ),
                const SizedBox(height: 24),
                _buildDeepAnalyticsChart(leads),
                const SizedBox(height: 24),
                _buildActivityFeed(leads),
              ] else ...[
                _buildPerformanceAnalyticsView(isDesktop, leads),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorState(Object? error, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: theme.dangerColor, size: 40),
              const SizedBox(height: 12),
              Text('Leads load nahi ho sakin', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                '$error',
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${_getGreeting()}, ${_profileName?.split(' ').first ?? 'Manager'}',
                  style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'Real-time sales metrics and telemetry console.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: _openAddLeadScreen,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Lead', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTabsHeader() {
    const tabs = ['Executive Overview', 'Performance & Analytics'];
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.borderColor))),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _activeTabIndex == index;
          return InkWell(
            onTap: () => setState(() => _activeTabIndex = index),
            child: Container(
              padding: const EdgeInsets.only(bottom: 12, right: 24),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: isSelected ? theme.tealHighlight : Colors.transparent, width: 2),
                ),
              ),
              child: Text(
                tabs[index],
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? theme.tealHighlight : theme.textMuted,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildKpiGrid(
      int pendingCount, {
        required String totalRevenue,
        required int dealsWon,
        required int activeAgents,
      }) {
    final cards = <Widget>[
      AppKpiCard(title: 'Team Revenue', value: totalRevenue, icon: Icons.monetization_on, gradient: theme.blueGrad, trendText: 'Lifetime won value'),
      AppKpiCard(title: 'Deals Won', value: '$dealsWon', icon: Icons.check_circle_outline, gradient: theme.greenGrad, trendText: 'Closed successfully'),
      AppKpiCard(title: 'Active Agents', value: '$activeAgents', icon: Icons.people_outline, gradient: theme.purpleGrad, trendText: 'Online & ready'),
      AppKpiCard(title: 'Pending Approvals', value: '$pendingCount', icon: Icons.pending_actions, gradient: theme.orangeGrad, trendText: 'Needs authorization'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          final row = <Widget>[];
          for (var i = 0; i < cards.length; i++) {
            if (i > 0) row.add(const SizedBox(width: 16));
            row.add(Expanded(child: cards[i]));
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: row);
        }
        return Column(
          children: [
            for (var i = 0; i < cards.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == cards.length - 1 ? 0 : 16),
                child: SizedBox(width: double.infinity, child: cards[i]),
              ),
          ],
        );
      },
    );
  }

  // Fixed-height SizedBox hata diye - AppPanel apni height khud le ga,
  // is se overflow errors (jo debug mein har frame spam karte hain) nahi aayenge.
  Widget _buildChartsSection(
      bool isDesktop, {
        required double goalPercentage,
        required String totalRevenue,
      }) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: _buildRevenueChartCard()),
          const SizedBox(width: 16),
          Expanded(flex: 1, child: _buildGoalGaugeCard(goalPercentage, totalRevenue)),
        ],
      );
    }
    return Column(
      children: [
        _buildRevenueChartCard(),
        const SizedBox(height: 16),
        _buildGoalGaugeCard(goalPercentage, totalRevenue),
      ],
    );
  }

  Widget _buildRevenueChartCard() {
    const double maxVal = 100.0;
    const values = <double>[35, 48, 62, 85, 100];
    const labels = <String>['May', 'Jun', 'Jul', 'Aug', 'Sep'];

    return AppPanel(
      title: 'Team Revenue Trajectory',
      headerIcon: Icons.bar_chart,
      headerGradient: theme.blueGrad,
      headerTrailing: Text('Last 5 Months', style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70)),
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(values.length, (index) {
            final double heightFactor = values[index] / maxVal;
            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 40,
                  height: 140 * heightFactor,
                  decoration: BoxDecoration(
                    color: index == values.length - 1 ? theme.goldLight : theme.tealHighlight,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(labels[index], style: theme.textTheme.bodySmall),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildGoalGaugeCard(double goalPercentage, String totalRevenue) {
    final int percentInt = (goalPercentage * 100).toInt();
    final String targetStr = _targetRevenue >= 1000000
        ? 'Rs. ${(_targetRevenue / 1000000).toStringAsFixed(1)}M'
        : 'Rs. ${_targetRevenue.toStringAsFixed(0)}';

    return AppPanel(
      title: 'Goal Achievement',
      headerIcon: Icons.track_changes,
      headerGradient: theme.greenGrad,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 130,
                height: 130,
                child: CircularProgressIndicator(
                  value: goalPercentage,
                  strokeWidth: 10,
                  backgroundColor: theme.borderColor,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.tealHighlight),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$percentInt%', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text(
                    'ACHIEVED',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.tealHighlight,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$totalRevenue generated / $targetStr Target',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PERFORMANCE TAB
  // ---------------------------------------------------------------------------
  Widget _buildPerformanceAnalyticsView(bool isDesktop, List<Map<String, dynamic>> leads) {
    final kpis = <Widget>[
      _buildKpiCard('Conversion Rate', '24.5%', '↑ 3.2% vs last month', theme.tealHighlight),
      _buildKpiCard('Avg Deal Size', 'Rs. 125K', '↑ 8.1% vs last month', theme.goldLight),
      _buildKpiCard('Team Efficiency', '88%', 'Top 10% in company', theme.successColor),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 600) {
              return Column(
                children: [
                  for (var i = 0; i < kpis.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == kpis.length - 1 ? 0 : 12),
                      child: SizedBox(width: double.infinity, child: kpis[i]),
                    ),
                ],
              );
            }
            final row = <Widget>[];
            for (var i = 0; i < kpis.length; i++) {
              if (i > 0) row.add(const SizedBox(width: 16));
              row.add(Expanded(child: kpis[i]));
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: row);
          },
        ),
        const SizedBox(height: 24),
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildTeamLeaderboard()),
              const SizedBox(width: 16),
              Expanded(child: _buildDeepAnalyticsChart(leads)),
            ],
          )
        else ...[
          _buildTeamLeaderboard(),
          const SizedBox(height: 24),
          _buildDeepAnalyticsChart(leads),
        ],
      ],
    );
  }

  Widget _buildKpiCard(String title, String value, String subtitle, Color borderColor, {bool isAlert = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
        boxShadow: [
          BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(letterSpacing: 1.0),
                ),
              ),
              if (isAlert)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: theme.dangerColor, shape: BoxShape.circle),
                ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: isAlert
                    ? theme.dangerColor
                    : (borderColor == theme.goldLight ? theme.goldLight : theme.textMain),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isAlert ? theme.dangerColor : theme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamLeaderboard() {
    final team = <({String name, String deals, String revenue, double score, Color color})>[
      (name: 'Agent Beta', deals: '18 Deals', revenue: 'Rs. 1.85M', score: 0.95, color: theme.tealHighlight),
      (name: 'Agent Gamma', deals: '12 Deals', revenue: 'Rs. 1.20M', score: 0.75, color: theme.goldLight),
      (name: 'Agent Delta', deals: '8 Deals', revenue: 'Rs. 0.80M', score: 0.55, color: theme.successColor),
    ];

    return AppPanel(
      title: 'Team Leaderboard',
      headerIcon: Icons.leaderboard,
      headerGradient: theme.purpleGrad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Agent ranking by revenue this month', style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted)),
          const SizedBox(height: 20),
          for (final t in team)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t.name, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
                      Text(t.revenue, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: t.color)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t.deals, style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted)),
                      Text('${(t.score * 100).toInt()}% Target', style: theme.textTheme.bodySmall?.copyWith(color: t.color)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: t.score,
                      backgroundColor: theme.borderColor,
                      valueColor: AlwaysStoppedAnimation<Color>(t.color),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeepAnalyticsChart(List<Map<String, dynamic>> leads) {
    int countWhere(bool Function(String s) test) =>
        leads.where((l) => test(l['status']?.toString().toLowerCase() ?? '')).length;

    final int newCount = countWhere((s) => s == 'new');
    final int contacted = countWhere((s) => s == 'contacted');
    final int meeting = countWhere((s) => s.contains('meeting'));
    final int won = countWhere((s) => s == 'won');

    final int maxVal = [newCount, contacted, meeting, won, 1].reduce((a, b) => a > b ? a : b);

    return AppPanel(
      title: 'Sales Funnel Deep Dive',
      headerIcon: Icons.filter_alt,
      headerGradient: theme.orangeGrad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Total leads moving through the pipeline', style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted)),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildFunnelBar('New\n($newCount)', newCount / maxVal, theme.tealHighlight),
              _buildFunnelBar('Contacted\n($contacted)', contacted / maxVal, theme.successColor),
              _buildFunnelBar('Meeting\n($meeting)', meeting / maxVal, theme.goldLight),
              _buildFunnelBar('Won\n($won)', won / maxVal, theme.dangerColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFunnelBar(String label, double heightFactor, Color color) {
    final double factor = heightFactor <= 0 ? 0.05 : heightFactor.clamp(0.05, 1.0).toDouble();

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            SizedBox(
              height: 120,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  height: 120 * factor,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    border: Border.all(color: color, width: 1.5),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityFeed(List<Map<String, dynamic>> leads) {
    final recentLeads = leads.take(3).toList();

    return AppPanel(
      title: 'Recent Lead Activity',
      headerIcon: Icons.history,
      headerGradient: theme.blueGrad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (recentLeads.isEmpty)
            Text('No recent activity', style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted))
          else
            for (final item in recentLeads)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.bgColor.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.borderColor),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: theme.tealHighlight.withValues(alpha: 0.15),
                      child: Icon(Icons.person, size: 14, color: theme.tealHighlight),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: RichText(
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: theme.textTheme.bodySmall,
                          children: [
                            TextSpan(text: 'New lead: ', style: TextStyle(color: theme.textMuted)),
                            TextSpan(
                              text: (item['business_name'] ?? 'Unknown').toString(),
                              style: TextStyle(fontWeight: FontWeight.bold, color: theme.textMain),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      humanizeStatus((item['status'] ?? 'new').toString()),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.tealHighlight,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String humanizeStatus(String status) {
    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
        .join(' ');
  }
}