import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/workspace_providers.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class NotificationsPage extends ConsumerStatefulWidget {
  // YAHAN FIX: Ab yeh 2 arguments (String, String?) accept karega
  final Function(String pageName, String? id)? onNavigate;
  const NotificationsPage({super.key, this.onNavigate});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _isCardView = true;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: async.when(
          loading: () => Center(child: CircularProgressIndicator(color: _tealHighlight)),
          error: (e, _) => errorBox(e, () => ref.invalidate(notificationsProvider)),
          data: (list) {
            final unreadCount = list.where((n) => n['is_read'] != true).length;

            return Column(
              children: [
                // Header & Toggle
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('JAFFAR SALES CRM / WORKSPACE',
                                style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: _tealHighlight)),
                            const SizedBox(height: 4),
                            Text('Notifications',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _textMain)),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: _glassBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _toggleBtn(Icons.view_list, !_isCardView, () => setState(() => _isCardView = false)),
                            _toggleBtn(Icons.grid_view, _isCardView, () => setState(() => _isCardView = true)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Actions (Mark all read)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          unreadCount == 0 ? 'You have no new notifications.' : 'You have $unreadCount unread notifications.',
                          style: TextStyle(color: _textMuted),
                        ),
                      ),
                      if (unreadCount > 0)
                        TextButton.icon(
                          onPressed: () async {
                            final db = Supabase.instance.client;
                            final uid = db.auth.currentUser!.id;
                            await db
                                .from('notifications')
                                .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
                                .eq('user_id', uid)
                                .eq('is_read', false);
                          },
                          icon: Icon(Icons.done_all, color: _tealHighlight, size: 18),
                          label: Text('Mark all as read', style: TextStyle(color: _tealHighlight, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Content
                Expanded(
                  child: list.isEmpty
                      ? emptyCard(context, 'You have no notifications yet.')
                      : _isCardView ? _buildGrid(list) : _buildList(list),
                ),
              ],
            );
          },
        ),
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
          color: active ? _tealHighlight.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? _tealHighlight : _textMuted),
      ),
    );
  }

  // --- Handle Notification Click ---
  void _handleNotificationTap(Map<String, dynamic> n) async {
    // 1. Mark as read if not already read
    if (n['is_read'] != true) {
      await Supabase.instance.client
          .from('notifications')
          .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
          .eq('id', n['id']);
    }

    // 2. Navigate to related page
    final type = n['type']?.toString().toLowerCase() ?? '';

    // YAHAN FIX: Database se ID nikal rahe hain (Lead ID)
    // Agar aapke database mein column ka naam kuch aur hai toh yahan change kar lena (jaise 'related_id' ya 'target_id')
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

  // --- List View ---
  Widget _buildList(List<Map<String, dynamic>> list) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i]),
    );
  }

  Widget _listItem(Map<String, dynamic> n) {
    final isRead = n['is_read'] == true;
    final (icon, color) = _getIconAndColor(n['type']);

    return InkWell(
      onTap: () => _handleNotificationTap(n),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: isRead ? _glassBg : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isRead ? _borderColor : color.withValues(alpha: 0.3)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(n['title'] ?? 'Notification',
              style: TextStyle(fontWeight: isRead ? FontWeight.w500 : FontWeight.w800, color: _textMain)),
          subtitle: n['body'] != null ? Text(n['body'], style: TextStyle(color: _textMuted, fontSize: 13)) : null,
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(dmy(n['created_at']), style: TextStyle(fontSize: 11, color: _textMuted)),
              if (!isRead)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Unread', style: TextStyle(fontSize: 11, color: _tealHighlight, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Grid View ---
  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 160,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i]),
    );
  }

  Widget _cardItem(Map<String, dynamic> n) {
    final isRead = n['is_read'] == true;
    final (icon, color) = _getIconAndColor(n['type']);

    return InkWell(
      onTap: () => _handleNotificationTap(n),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: isRead ? _glassBg : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isRead ? _borderColor : color.withValues(alpha: 0.3)),
        ),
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
                  Text(dmy(n['created_at']), style: TextStyle(fontSize: 11, color: _textMuted)),
                ],
              ),
              const SizedBox(height: 12),
              Text(n['title'] ?? 'Notification',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: isRead ? FontWeight.w600 : FontWeight.w800, fontSize: 14, color: _textMain)),
              const SizedBox(height: 4),
              if (n['body'] != null)
                Expanded(
                  child: Text(n['body'], maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: _textMuted)),
                )
              else
                const Spacer(),
              if (!isRead)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('Unread', style: TextStyle(fontSize: 11, color: _tealHighlight, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  (IconData, Color) _getIconAndColor(String? type) {
    if (type == null) return (Icons.notifications_outlined, _tealHighlight);
    if (type.contains('lead')) return (Icons.person_outline, _tealHighlight);
    if (type.contains('meeting')) return (Icons.event_outlined, _goldLight);
    if (type.contains('payment')) return (Icons.payments_outlined, AppThemes.current.successColor);
    return (Icons.notifications_outlined, _tealHighlight);
  }
}