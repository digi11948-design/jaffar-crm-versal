import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart'; // Theme ab config folder se aa rahi hai
import '../../core/widgets/app_shell.dart';
import '../../models/profile.dart';
import '../calendar/calendar_page.dart';
import '../deals/deals_page.dart';
import '../followups/followups_page.dart';
import '../leads/leads_page.dart';
import '../meetings/meetings_page.dart';
import '../quotations/quotations_page.dart';
import '../tasks/tasks_page.dart';
import 'dashboard_page.dart';

// Shared Pages (Kyunki workspace ab shared ban gaya hai)
import '../shared/profile_page.dart';
import '../shared/notifications_page.dart';
import '../shared/performance_page.dart';
import '../shared/activity_page.dart';

// Leads
import '../leads/walking_leads_page.dart';

class AgentHome extends ConsumerWidget {
  const AgentHome({super.key, required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppShell(
      showQuickAdd: true,
      title: 'Jaffar Sales CRM',
      profile: profile,
      items: const [
        NavItem('Dashboard', Icons.dashboard_outlined, glyph: '◈'),
        NavItem('My Leads', Icons.people_alt_outlined, glyph: '♙'),
        NavItem('Walking Leads', Icons.directions_walk, glyph: '↗'),
        NavItem('Meetings', Icons.event_outlined, glyph: '▦'),
        NavItem('Follow-ups', Icons.phone_callback_outlined, glyph: '◷'),
        NavItem('Calendar', Icons.calendar_month_outlined, glyph: '▣'),
        NavItem('Quotations', Icons.description_outlined, glyph: '▤'),
        NavItem('Deals', Icons.handshake_outlined, glyph: '◇'),
        NavItem('My Performance', Icons.insights_outlined, glyph: '▥'),
        NavItem('Notifications', Icons.notifications_none, glyph: '♢'),
        NavItem('Activity History', Icons.history, glyph: '↺'),
        NavItem('My Profile', Icons.person_outline, glyph: '◎'),
      ],
      pages: [
        DashboardPage(profile: profile),
        LeadsPage(canAssign: false),
        const WalkingLeadsPage(),
        MeetingsPage(canAssign: false),
        FollowUpsPage(canAssign: false),
        const CalendarPage(),
        QuotationsPage(),
        const DealsPage(),
        PerformancePage(profile: profile),
        const NotificationsPage(),
        const ActivityPage(),
        const ProfilePage(),
      ],
    );
  }
}