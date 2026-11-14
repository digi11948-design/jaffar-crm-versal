import 'package:flutter/material.dart';

// Theme import (Path check kar lein)
import '../../app_theme.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  String _activeFilter = 'All'; // All, Unread, Leads, Approvals

  // --- MOCK DATA: NOTIFICATIONS ---
  final List<Map<String, dynamic>> _allNotifications = [
    {
      'id': 1,
      'title': 'New Lead Assigned',
      'message': 'Beta Agent assigned a new high-priority lead "Zenith Corp" to you.',
      'time': '10 mins ago',
      'type': 'Leads',
      'isUnread': true,
      'icon': Icons.person_add,
      'color': Colors.blueAccent,
    },
    {
      'id': 2,
      'title': 'Approval Required',
      'message': 'Delta Agent has requested approval for a discount on "Al-Madina" quotation.',
      'time': '45 mins ago',
      'type': 'Approvals',
      'isUnread': true,
      'icon': Icons.verified,
      'color': const Color(0xFF14B8A6), // Teal
    },
    {
      'id': 3,
      'title': 'Meeting Scheduled',
      'message': 'Gamma Agent scheduled a product demo with "TechNova" for tomorrow at 11:00 AM.',
      'time': '2 hours ago',
      'type': 'Meetings',
      'isUnread': false,
      'icon': Icons.event,
      'color': const Color(0xFFF2C14E), // Gold
    },
    {
      'id': 4,
      'title': 'Task Completed',
      'message': 'Omega Agent has marked "Update CRM with new leads" as completed.',
      'time': '5 hours ago',
      'type': 'Tasks',
      'isUnread': false,
      'icon': Icons.check_circle,
      'color': Colors.greenAccent,
    },
    {
      'id': 5,
      'title': 'System Update',
      'message': 'Your CRM has been successfully updated to version 2.0 with new reports.',
      'time': 'Yesterday',
      'type': 'System',
      'isUnread': false,
      'icon': Icons.system_update,
      'color': Colors.purpleAccent,
    },
  ];

  // Filter Logic
  List<Map<String, dynamic>> get _filteredNotifications {
    if (_activeFilter == 'All') return _allNotifications;
    if (_activeFilter == 'Unread') {
      return _allNotifications.where((n) => n['isUnread'] == true).toList();
    }
    return _allNotifications.where((n) => n['type'] == _activeFilter).toList();
  }

  int get _unreadCount => _allNotifications.where((n) => n['isUnread'] == true).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildFilterTabs(),
              const SizedBox(height: 20),

              if (_filteredNotifications.isEmpty)
                _buildEmptyState()
              else
                ..._filteredNotifications.map((n) => _buildNotificationCard(n)).toList(),
            ],
          ),
        ),
      ),
    );
  }

  // --- HEADER ---
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _tealHighlight, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notifications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text(
                _unreadCount > 0 ? 'You have $_unreadCount unread notifications.' : 'You are all caught up!',
                style: TextStyle(color: _textMuted),
              ),
            ],
          ),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _unreadCount > 0
                    ? () {
                  setState(() {
                    for (var n in _allNotifications) {
                      n['isUnread'] = false;
                    }
                  });
                }
                    : null,
                icon: const Icon(Icons.done_all, size: 16),
                label: const Text('Mark all as read'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _tealHighlight,
                  side: BorderSide(color: _borderColor),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- FILTER TABS ---
  Widget _buildFilterTabs() {
    final filters = ['All', 'Unread', 'Leads', 'Approvals', 'Meetings', 'Tasks'];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: filters.map((f) {
        final isActive = _activeFilter == f;
        return InkWell(
          onTap: () => setState(() => _activeFilter = f),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? _tealHighlight : _glassBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isActive ? _tealHighlight : _borderColor),
            ),
            child: Text(
              f == 'Unread' ? 'Unread ($_unreadCount)' : f,
              style: TextStyle(
                color: isActive ? _bgColor : _textMuted,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // --- NOTIFICATION CARD ---
  Widget _buildNotificationCard(Map<String, dynamic> n) {
    final isUnread = n['isUnread'] == true;
    final color = n['color'] as Color;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isUnread ? _glassBg : _glassBg.withValues(alpha: 0.5), // Unread ones are brighter
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnread ? color.withValues(alpha: 0.5) : _borderColor,
          width: isUnread ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // Mark single as read on click
            if (isUnread) {
              setState(() => n['isUnread'] = false);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Container
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(n['icon'], color: color, size: 22),
                ),
                const SizedBox(width: 16),

                // Text Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            n['title'],
                            style: TextStyle(
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                              fontSize: 15,
                              color: _textMain,
                            ),
                          ),
                          Text(n['time'], style: TextStyle(fontSize: 11, color: _textMuted)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        n['message'],
                        style: TextStyle(
                          fontSize: 13,
                          color: isUnread ? _textMain : _textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Unread Dot Indicator
                if (isUnread)
                  Container(
                    margin: const EdgeInsets.only(left: 12, top: 4),
                    width: 8, height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- EMPTY STATE ---
  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Icon(Icons.notifications_off_outlined, size: 60, color: _textMuted),
          const SizedBox(height: 16),
          Text('No notifications found for "$_activeFilter".', style: TextStyle(color: _textMuted, fontSize: 16)),
        ],
      ),
    );
  }
}