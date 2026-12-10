import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/portal_shell.dart';
import '../../models/profile.dart';
import '../../providers/theme_provider.dart';

// Agent Pages
import '../calendar/calendar_page.dart';
import '../deals/deals_page.dart';
import '../followups/followups_page.dart';
import '../leads/leads_page.dart';
import '../meetings/meetings_page.dart';
import '../quotations/quotations_page.dart';
import 'dashboard_page.dart';

// Shared Pages
import '../shared/profile_page.dart';
import '../shared/notifications_page.dart';
import '../shared/performance_page.dart';
import '../shared/activity_page.dart';

// Leads
import '../leads/walking_leads_page.dart';

class AgentHome extends ConsumerStatefulWidget {
  final Profile profile;
  const AgentHome({super.key, required this.profile});

  @override
  ConsumerState<AgentHome> createState() => _AgentHomeState();
}

class _AgentHomeState extends ConsumerState<AgentHome> {
  String _activePage = 'Dashboard';

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);

    const navItems = [
      NavItem(title: 'Dashboard', icon: Icons.dashboard_outlined),
      NavItem(title: 'My Leads', icon: Icons.people_alt_outlined),
      NavItem(title: 'Walking Leads', icon: Icons.directions_walk),
      NavItem(title: 'Meetings', icon: Icons.event_outlined),
      NavItem(title: 'Follow-ups', icon: Icons.phone_callback_outlined),
      NavItem(title: 'Calendar', icon: Icons.calendar_month_outlined),
      NavItem(title: 'Quotations', icon: Icons.description_outlined),
      NavItem(title: 'Deals', icon: Icons.handshake_outlined),
      NavItem(title: 'My Performance', icon: Icons.insights_outlined),
      NavItem(title: 'Notifications', icon: Icons.notifications_none),
      NavItem(title: 'Activity History', icon: Icons.history),
      NavItem(title: 'My Profile', icon: Icons.person_outline),
    ];

    return PortalShell(
      portalTitle: 'JCRM AGENT',
      userName: widget.profile.fullName,
      userRoleLabel: 'Sales Agent',
      navItems: navItems,
      activePage: _activePage,
      onPageSelected: (page) => setState(() => _activePage = page),
      body: _getPageContent(),
    );
  }

  Widget _getPageContent() {
    switch (_activePage) {
      case 'Dashboard':
        return DashboardPage(profile: widget.profile);
      case 'My Leads':
        return const LeadsPage(canAssign: false);
      case 'Walking Leads':
        return const WalkingLeadsPage();
      case 'Meetings':
        return const MeetingsPage(canAssign: false);
      case 'Follow-ups':
        return const FollowUpsPage(canAssign: false);
      case 'Calendar':
        return const CalendarPage();
      case 'Quotations':
        return const QuotationsPage();
      case 'Deals':
        return const DealsPage();
      case 'My Performance':
        return PerformancePage(profile: widget.profile);
      case 'Notifications':
        return NotificationsPage(
          onNavigate: (page, id) => setState(() => _activePage = page),
        );
      case 'Activity History':
        return const ActivityPage();
      case 'My Profile':
        return const ProfilePage();
      default:
        return const Center(child: Text('Page not found'));
    }
  }
}
