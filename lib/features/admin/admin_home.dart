import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/portal_shell.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';
import '../manager/team_leads_page.dart';
import '../shared/notifications_page.dart';
import '../shared/profile_page.dart';

class AdminHome extends ConsumerStatefulWidget {
  final dynamic profile;
  const AdminHome({super.key, required this.profile});

  @override
  ConsumerState<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends ConsumerState<AdminHome> {
  String _activePage = 'Dashboard';

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);

    const navItems = [
      NavItem(title: 'Dashboard', icon: Icons.dashboard_outlined),
      NavItem(title: 'All Leads', icon: Icons.people_alt_outlined),
      NavItem(title: 'User Management', icon: Icons.admin_panel_settings_outlined),
      NavItem(title: 'Approvals', icon: Icons.pending_actions),
      NavItem(title: 'System', icon: Icons.settings_system_daydream_outlined),
      NavItem(title: 'Notifications', icon: Icons.notifications_none),
      NavItem(title: 'My Profile', icon: Icons.person_outline),
    ];

    return PortalShell(
      portalTitle: 'JCRM ADMIN',
      userName: widget.profile.fullName ?? 'Admin',
      userRoleLabel: 'Administrator',
      navItems: navItems,
      activePage: _activePage,
      onPageSelected: (page) => setState(() => _activePage = page),
      body: _getPageContent(),
    );
  }

  Widget _getPageContent() {
    switch (_activePage) {
      case 'Dashboard':
        return const _AdminOverviewTab();
      case 'All Leads':
        return const TeamLeadsPage();
      case 'User Management':
        return const _AdminUserManagementTab();
      case 'Approvals':
        return const _AdminApprovalsTab();
      case 'System':
        return const _AdminSystemTab();
      case 'Notifications':
        return NotificationsPage(
          onNavigate: (page, id) => setState(() => _activePage = page),
        );
      case 'My Profile':
        return const ProfilePage();
      default:
        return const Center(child: Text('Page not found'));
    }
  }
}

// =====================================================================
// SHARED HELPERS (is file ke saare tabs use karte hain)
// =====================================================================

/// Safe date: "2026-11-22T10:00..." -> "2026-11-22". Chhoti/khali string par crash nahi.
String _date10(dynamic v) {
  final s = v?.toString() ?? '';
  if (s.isEmpty) return '-';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

class _Kpi {
  final String title;
  final String value;
  final IconData icon;
  final LinearGradient gradient;
  const _Kpi(this.title, this.value, this.icon, this.gradient);
}

/// Page frame: Scaffold + max width + scroll + padding.
Widget _frame(ThemeModel theme, List<Widget> children) {
  return Scaffold(
    backgroundColor: theme.bgColor,
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}

Widget _hero(ThemeModel theme, String title, String subtitle, {Widget? action}) {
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
            Text(title, style: tt.headlineMedium?.copyWith(color: Colors.white)),
            const SizedBox(height: 4),
            Text(subtitle, style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
          ],
        ),
        if (action != null) action,
      ],
    ),
  );
}

Widget _kpiWrap(List<_Kpi> items) {
  return LayoutBuilder(builder: (context, constraints) {
    final w = constraints.maxWidth;
    final int maxCols = w > 900 ? 4 : (w > 600 ? 2 : 1);
    final int cols = items.length < maxCols ? items.length : maxCols;
    final double cardWidth = (w - 16 * (cols - 1)) / cols;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: items
          .map((k) => AppKpiCard(
        title: k.title,
        value: k.value,
        icon: k.icon,
        gradient: k.gradient,
        width: cardWidth,
        trendIcon: null,
      ))
          .toList(),
    );
  });
}

Widget _loading(ThemeModel theme) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
  );
}

Widget _errorText(Object e, ThemeModel theme) {
  return Text('Error: $e', style: theme.textTheme.bodyMedium?.copyWith(color: theme.dangerColor));
}

Widget _emptyText(String msg, ThemeModel theme) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(msg, style: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted)),
    ),
  );
}

Widget _pill(String text, Color color, TextTheme tt) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: tt.labelSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
  );
}

// =====================================================================
// 1. OVERVIEW TAB
// =====================================================================
class _AdminOverviewTab extends ConsumerWidget {
  const _AdminOverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);
    final profilesAsync = ref.watch(profilesStreamProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final Widget body = leadsAsync.when(
      loading: () => _loading(theme),
      error: (e, _) => _errorText(e, theme),
      data: (leads) => profilesAsync.when(
        loading: () => _loading(theme),
        error: (e, _) => _errorText(e, theme),
        data: (profiles) {
          int totalLeads = leads.length;
          int wonLeads = leads.where((l) => l['status'] == 'won').length;
          int totalUsers = profiles.length;
          int pendingApprovals = leads.where((l) => l['approval_status'] == 'pending').length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _kpiWrap([
                _Kpi('Total Leads', '$totalLeads', Icons.people, theme.blueGrad),
                _Kpi('Deals Won', '$wonLeads', Icons.handshake, theme.greenGrad),
                _Kpi('Total Users', '$totalUsers', Icons.admin_panel_settings, theme.purpleGrad),
                _Kpi('Pending Approvals', '$pendingApprovals', Icons.pending_actions, theme.orangeGrad),
              ]),
              const SizedBox(height: 24),
              AppPanel(
                title: 'Recent Company Activity',
                headerIcon: Icons.history,
                headerGradient: theme.blueGrad,
                child: leads.isEmpty
                    ? Text('No activity recorded yet.', style: tt.bodyMedium?.copyWith(color: theme.textMuted))
                    : Column(
                  children: leads.take(5).map((l) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.fiber_manual_record, size: 10, color: theme.tealHighlight),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Lead "${l['business_name'] ?? 'Unknown'}" created (Status: ${l['status'] ?? 'fresh'})',
                              style: tt.bodyMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(_date10(l['created_at']), style: tt.labelSmall),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          );
        },
      ),
    );

    return _frame(theme, [
      _hero(theme, 'Admin Dashboard', 'Company-wide telemetry and overview.'),
      const SizedBox(height: 24),
      body,
    ]);
  }
}

// =====================================================================
// 2. USER MANAGEMENT TAB
// =====================================================================
class _AdminUserManagementTab extends ConsumerWidget {
  const _AdminUserManagementTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final profilesAsync = ref.watch(profilesStreamProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final Widget body = profilesAsync.when(
      loading: () => _loading(theme),
      error: (e, _) => _errorText(e, theme),
      data: (profiles) {
        final int suspended = profiles.where((p) => p['status'] == 'suspended').length;
        final int active = profiles.length - suspended;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kpiWrap([
              _Kpi('Total Users', '${profiles.length}', Icons.groups, theme.blueGrad),
              _Kpi('Active Users', '$active', Icons.verified_user, theme.greenGrad),
              _Kpi('Suspended Users', '$suspended', Icons.block, theme.orangeGrad),
            ]),
            const SizedBox(height: 24),
            AppPanel(
              title: 'Users (${profiles.length})',
              headerIcon: Icons.admin_panel_settings,
              headerGradient: theme.purpleGrad,
              child: profiles.isEmpty
                  ? _emptyText('No users found.', theme)
                  : Column(
                children: [
                  for (final p in profiles) _userTile(p, theme, tt),
                ],
              ),
            ),
          ],
        );
      },
    );

    return _frame(theme, [
      _hero(
        theme,
        'User Management',
        'Manage user accounts, roles, and status.',
        action: ElevatedButton.icon(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('To create auth users securely, use the Supabase dashboard or an Edge Function.')),
            );
          },
          icon: const Icon(Icons.person_add, size: 18),
          label: const Text('Add User'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: theme.blueGrad.colors.last,
          ),
        ),
      ),
      const SizedBox(height: 24),
      body,
    ]);
  }

  Widget _userTile(dynamic p, ThemeModel theme, TextTheme tt) {
    final bool isSuspended = p['status'] == 'suspended';
    final String name = p['full_name']?.toString() ?? 'No Name';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.tealHighlight.withValues(alpha: 0.15),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${p['email']} • Role: ${p['role']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _pill(
            isSuspended ? 'Suspended' : 'Active',
            isSuspended ? theme.dangerColor : theme.successColor,
            tt,
          ),
          IconButton(
            icon: Icon(Icons.edit, color: theme.tealHighlight, size: 20),
            onPressed: () async {
              final newStatus = p['status'] == 'suspended' ? 'active' : 'suspended';
              await Supabase.instance.client
                  .from('profiles')
                  .update({'status': newStatus})
                  .eq('id', p['id']);
            },
            tooltip: 'Toggle Active/Suspended',
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// 3. APPROVALS TAB
// =====================================================================
class _AdminApprovalsTab extends ConsumerWidget {
  const _AdminApprovalsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);
    final theme = AppThemes.current;

    final Widget body = leadsAsync.when(
      loading: () => _loading(theme),
      error: (e, _) => _errorText(e, theme),
      data: (leads) {
        final pendingLeads = leads.where((l) => l['approval_status'] == 'pending').toList();
        final int approved = leads.where((l) => l['approval_status'] == 'approved').length;
        final int rejected = leads.where((l) => l['approval_status'] == 'rejected').length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kpiWrap([
              _Kpi('Pending', '${pendingLeads.length}', Icons.pending_actions, theme.orangeGrad),
              _Kpi('Approved', '$approved', Icons.check_circle_outline, theme.greenGrad),
              _Kpi('Rejected', '$rejected', Icons.cancel_outlined, theme.purpleGrad),
            ]),
            const SizedBox(height: 24),
            AppPanel(
              title: 'Pending Approvals (${pendingLeads.length})',
              headerIcon: Icons.pending_actions,
              headerGradient: theme.orangeGrad,
              child: pendingLeads.isEmpty
                  ? _emptyText('No pending approvals.', theme)
                  : Column(
                children: pendingLeads.map((lead) => _approvalCard(context, ref, lead, theme)).toList(),
              ),
            ),
          ],
        );
      },
    );

    return _frame(theme, [
      _hero(theme, 'Pending Approvals', 'Review and approve or reject pending items.'),
      const SizedBox(height: 24),
      body,
    ]);
  }

  Widget _approvalCard(BuildContext context, WidgetRef ref, Map<String, dynamic> lead, ThemeModel theme) {
    final tt = theme.textTheme;
    final title = lead['business_name'] ?? 'Unknown Business';
    final phone = lead['phone'] ?? 'N/A';
    final source = lead['source'] ?? 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.goldLight.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.person_add_alt_1, color: theme.goldLight, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title.toString(),
                            style: tt.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        _pill('Pending', theme.dangerColor, tt),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Source: ${humanize(source)} • Phone: $phone', style: tt.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _updateStatus(context, ref, lead['id'], 'rejected'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.dangerColor,
                  side: BorderSide(color: theme.dangerColor),
                ),
                child: const Text('Reject'),
              ),
              ElevatedButton(
                onPressed: () => _updateStatus(context, ref, lead['id'], 'approved'),
                child: const Text('Approve'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(BuildContext context, WidgetRef ref, String leadId, String newStatus) async {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    try {
      await ref.read(leadServiceProvider).updateApprovalStatus(
        leadId: leadId,
        status: newStatus,
        note: newStatus == 'approved' ? 'Approved by Admin' : 'Rejected by Admin',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lead ${newStatus == 'approved' ? 'Approved' : 'Rejected'} successfully!',
              style: tt.bodyMedium?.copyWith(color: Colors.white),
            ),
            backgroundColor: newStatus == 'approved' ? theme.successColor : theme.dangerColor,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating lead: $e', style: tt.bodyMedium?.copyWith(color: Colors.white)),
            backgroundColor: theme.dangerColor,
          ),
        );
      }
    }
  }
}

// =====================================================================
// 4. SYSTEM TAB (CRM Health)
// =====================================================================
class _AdminSystemTab extends ConsumerWidget {
  const _AdminSystemTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);
    final profilesAsync = ref.watch(profilesStreamProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final Widget body = leadsAsync.when(
      loading: () => _loading(theme),
      error: (e, _) => _errorText(e, theme),
      data: (leads) => profilesAsync.when(
        loading: () => _loading(theme),
        error: (e, _) => _errorText(e, theme),
        data: (profiles) {
          int suspendedUsers = profiles.where((p) => p['status'] == 'suspended').length;
          int pendingApprovals = leads.where((l) => l['approval_status'] == 'pending').length;
          int unassignedLeads = leads.where((l) => l['owner_id'] == null || l['owner_id'].toString().isEmpty).length;
          int activeLeads = leads.where((l) => l['status'] != 'won' && l['status'] != 'lost').length;

          final bool needsAttention = suspendedUsers > 0 || unassignedLeads > 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _kpiWrap([
                _Kpi('Suspended Users', '$suspendedUsers', Icons.block, suspendedUsers > 0 ? theme.orangeGrad : theme.greenGrad),
                _Kpi('Pending Approvals', '$pendingApprovals', Icons.pending_actions, pendingApprovals > 0 ? theme.orangeGrad : theme.greenGrad),
                _Kpi('Unassigned Leads', '$unassignedLeads', Icons.person_off_outlined, unassignedLeads > 0 ? theme.orangeGrad : theme.greenGrad),
                _Kpi('Total Active Leads', '$activeLeads', Icons.trending_up, theme.blueGrad),
              ]),
              const SizedBox(height: 24),
              AppPanel(
                title: 'System Status',
                headerIcon: needsAttention ? Icons.warning_amber_rounded : Icons.verified_user,
                headerGradient: needsAttention ? theme.orangeGrad : theme.greenGrad,
                child: Row(
                  children: [
                    Icon(
                      needsAttention ? Icons.warning_amber_rounded : Icons.verified_user,
                      color: needsAttention ? theme.goldLight : theme.successColor,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        needsAttention
                            ? 'Action Required: There are unassigned leads or suspended users that need your attention.'
                            : 'All systems operational. No critical alerts found.',
                        style: tt.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return _frame(theme, [
      _hero(theme, 'CRM Health & Operations', 'Monitor critical alerts and operational bottlenecks.'),
      const SizedBox(height: 24),
      body,
    ]);
  }
}