import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/theme_provider.dart';
import '../../providers/workspace_providers.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  final Function(String pageName, String? id)? onNavigate;
  const NotificationsPage({super.key, this.onNavigate});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _isCardView = true;
  String _filter = 'all'; // all | unread

  // ---------------------------------------------------------------------
  // ACTIONS (logic pehle jaisa)
  // ---------------------------------------------------------------------
  Future<void> _markAllRead() async {
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    await db
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
        .eq('user_id', uid)
        .eq('is_read', false);
  }

  void _handleNotificationTap(Map<String, dynamic> n) async {
    if (n['is_read'] != true) {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
          .eq('id', n['id']);
    }

    final type = n['type']?.toString().toLowerCase() ?? '';
    String? targetId = n['related_id']?.toString() ?? n['lead_id']?.toString();

    if (widget.onNavigate != null) {
      if (type.contains('lead')) {
        widget.onNavigate!('Leads', targetId);
      } else if (type.contains('approval')) {
        widget.onNavigate!('Approvals', targetId);
      } else if (type.contains('meeting')) {
        widget.onNavigate!('Meetings & Tasks', null);
      } else if (type.contains('payment') || type.contains('quotation')) {
        widget.onNavigate!('Sales & Documents', null);
      } else {
        widget.onNavigate!('Dashboard', null);
      }
    }
  }

  bool _isToday(dynamic iso) {
    final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  // ---------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final async = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(theme),
                const SizedBox(height: 24),
                async.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(60),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (e, _) => errorBox(e, () => ref.invalidate(notificationsProvider)),
                  data: (list) {
                    final unreadCount = list.where((n) => n['is_read'] != true).length;
                    final filtered = _filter == 'unread' ? list.where((n) => n['is_read'] != true).toList() : list;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatsGrid(list, unreadCount, theme),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Inbox (${filtered.length})',
                          headerIcon: Icons.notifications_outlined,
                          headerGradient: theme.purpleGrad,
                          headerTrailing: _buildViewToggle(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildToolbar(unreadCount, theme),
                              const SizedBox(height: 16),
                              if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Center(
                                    child: Text(
                                      list.isEmpty ? 'You have no notifications yet.' : 'No unread notifications.',
                                      style: tt.bodyLarge?.copyWith(color: theme.textMuted),
                                    ),
                                  ),
                                )
                              else if (_isCardView)
                                _buildGrid(filtered, theme)
                              else
                                _buildList(filtered, theme),
                            ],
                          ),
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
  // HEADER (gradient banner)
  // ---------------------------------------------------------------------
  Widget _buildHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: theme.blueGrad.colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Notifications', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(
            'Stay on top of leads, meetings, approvals and payments.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(List<Map<String, dynamic>> list, int unreadCount, ThemeModel theme) {
    final int today = list.where((n) => _isToday(n['created_at'])).length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(title: 'Total', value: '${list.length}', icon: Icons.notifications_outlined, gradient: theme.blueGrad),
        AppKpiCard(title: 'Unread', value: '$unreadCount', icon: Icons.mark_email_unread_outlined, gradient: theme.orangeGrad),
        AppKpiCard(title: 'Read', value: '${list.length - unreadCount}', icon: Icons.done_all, gradient: theme.greenGrad),
        AppKpiCard(title: 'Today', value: '$today', icon: Icons.today_outlined, gradient: theme.purpleGrad),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // TOOLBAR (filter tabs + mark all read) & VIEW TOGGLE
  // ---------------------------------------------------------------------
  Widget _buildToolbar(int unreadCount, ThemeModel theme) {
    final tt = theme.textTheme;
    final tabs = <(String, String)>[
      ('all', 'All'),
      ('unread', 'Unread ($unreadCount)'),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tabs.map((t) {
              final isActive = _filter == t.$1;
              return InkWell(
                onTap: () => setState(() => _filter = t.$1),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isActive ? theme.tealHighlight : theme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isActive ? theme.tealHighlight : theme.borderColor),
                  ),
                  child: Text(
                    t.$2,
                    style: tt.bodyMedium?.copyWith(
                      color: isActive ? Colors.white : theme.textMuted,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (unreadCount > 0)
          TextButton.icon(
            onPressed: _markAllRead,
            icon: Icon(Icons.done_all, color: theme.tealHighlight, size: 18),
            label: Text(
              'Mark all as read',
              style: tt.bodyMedium?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }

  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleBtn(Icons.view_list, !_isCardView, () => setState(() => _isCardView = false)),
          _toggleBtn(Icons.grid_view, _isCardView, () => setState(() => _isCardView = true)),
        ],
      ),
    );
  }

  Widget _toggleBtn(IconData icon, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: active ? Colors.white.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? Colors.white : Colors.white.withValues(alpha: 0.6)),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // LIST VIEW
  // ---------------------------------------------------------------------
  Widget _buildList(List<Map<String, dynamic>> list, ThemeModel theme) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i], theme),
    );
  }

  Widget _listItem(Map<String, dynamic> n, ThemeModel theme) {
    final tt = theme.textTheme;
    final isRead = n['is_read'] == true;
    final (icon, color) = _getIconAndColor(n['type'], theme);

    return Material(
      color: isRead ? theme.surfaceSubtle : color.withValues(alpha: 0.1),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isRead ? theme.borderColor : color.withValues(alpha: 0.3)),
      ),
      child: ListTile(
        onTap: () => _handleNotificationTap(n),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          n['title'] ?? 'Notification',
          style: tt.titleSmall?.copyWith(fontWeight: isRead ? FontWeight.w500 : FontWeight.w800),
        ),
        subtitle: n['body'] != null ? Text(n['body'].toString(), style: tt.bodySmall) : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(dmy(n['created_at']), style: tt.labelSmall),
            if (!isRead)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Unread', style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // GRID VIEW
  // ---------------------------------------------------------------------
  Widget _buildGrid(List<Map<String, dynamic>> list, ThemeModel theme) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 160,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i], theme),
    );
  }

  Widget _cardItem(Map<String, dynamic> n, ThemeModel theme) {
    final tt = theme.textTheme;
    final isRead = n['is_read'] == true;
    final (icon, color) = _getIconAndColor(n['type'], theme);

    return Material(
      color: isRead ? theme.surfaceSubtle : color.withValues(alpha: 0.1),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isRead ? theme.borderColor : color.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        onTap: () => _handleNotificationTap(n),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(icon, color: color, size: 16),
                  ),
                  Text(dmy(n['created_at']), style: tt.labelSmall),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                n['title'] ?? 'Notification',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.titleSmall?.copyWith(fontWeight: isRead ? FontWeight.w600 : FontWeight.w800),
              ),
              const SizedBox(height: 4),
              if (n['body'] != null)
                Expanded(
                  child: Text(n['body'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.bodySmall),
                )
              else
                const Spacer(),
              if (!isRead)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('Unread', style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // ICON / COLOR BY TYPE
  // ---------------------------------------------------------------------
  (IconData, Color) _getIconAndColor(String? type, ThemeModel theme) {
    if (type == null) return (Icons.notifications_outlined, theme.tealHighlight);
    if (type.contains('lead')) return (Icons.person_outline, theme.tealHighlight);
    if (type.contains('meeting')) return (Icons.event_outlined, theme.goldLight);
    if (type.contains('payment')) return (Icons.payments_outlined, theme.successColor);
    if (type.contains('approval')) return (Icons.fact_check_outlined, theme.purpleAccent);
    return (Icons.notifications_outlined, theme.tealHighlight);
  }
}