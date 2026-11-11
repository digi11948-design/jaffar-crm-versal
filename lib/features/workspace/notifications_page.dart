import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/workspace_providers.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _isCardView = true;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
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
                                  style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: theme.hintColor)),
                              const SizedBox(height: 4),
                              Text('Notifications',
                                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(10),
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
                            style: TextStyle(color: theme.hintColor),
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
                            icon: const Icon(Icons.done_all),
                            label: const Text('Mark all as read'),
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
          color: active ? AppColors.primary.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? AppColors.primary : Colors.grey),
      ),
    );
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

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isRead ? null : color.withValues(alpha: 0.05),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(n['title'] ?? 'Notification',
            style: TextStyle(fontWeight: isRead ? FontWeight.w500 : FontWeight.w800)),
        subtitle: n['body'] != null ? Text(n['body']) : null,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(dmy(n['created_at']), style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
            if (!isRead)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: InkWell(
                  onTap: () async {
                    await Supabase.instance.client
                        .from('notifications')
                        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
                        .eq('id', n['id']);
                  },
                  child: Text('Mark read', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ),
          ],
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
    final theme = Theme.of(context);
    final isRead = n['is_read'] == true;
    final (icon, color) = _getIconAndColor(n['type']);

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isRead ? null : color.withValues(alpha: 0.05),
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
                Text(dmy(n['created_at']), style: TextStyle(fontSize: 11, color: theme.hintColor)),
              ],
            ),
            const SizedBox(height: 12),
            Text(n['title'] ?? 'Notification',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: isRead ? FontWeight.w600 : FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 4),
            if (n['body'] != null)
              Expanded(
                child: Text(n['body'], maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: theme.hintColor)),
              )
            else
              const Spacer(),
            if (!isRead)
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () async {
                    await Supabase.instance.client
                        .from('notifications')
                        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
                        .eq('id', n['id']);
                  },
                  child: Text('Mark read', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  (IconData, Color) _getIconAndColor(String? type) {
    if (type == null) return (Icons.notifications_outlined, AppColors.primary);
    if (type.contains('lead')) return (Icons.person_outline, AppColors.cyan);
    if (type.contains('meeting')) return (Icons.event_outlined, AppColors.orange);
    if (type.contains('payment')) return (Icons.payments_outlined, AppColors.success);
    return (Icons.notifications_outlined, AppColors.primary);
  }
}