import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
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
import 'profile_page.dart'; // Naya Profile page (jo humne abhi banaya)
import '../workspace/notifications_page.dart';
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
        NavItem(
          'Notifications',
          Icons.notifications_none,
          glyph: '♢',
          // Agar aapke dashboard se count mil raha ho toh yahan pass kar sakte hain
        ),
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
        const _PlaceholderPage('My Performance'),
        const NotificationsPage(),
        const _PlaceholderPage('Activity History'),
        const ProfilePage(), // Yahan naya profile page lag gaya
      ],
    );
  }
}

// Ye class un pages ke liye hai jo abhi bane nahi hain
class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.construction, size: 60, color: AppColors.orange),
          const SizedBox(height: 16),
          Text('$title is coming soon',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('This page is being built and will be available in the next update.'),
        ],
      ),
    );
  }
}