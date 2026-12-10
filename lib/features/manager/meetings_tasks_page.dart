import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_meeting_screen.dart';
import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class MeetingsTasksPage extends ConsumerStatefulWidget {
  const MeetingsTasksPage({super.key});

  @override
  ConsumerState<MeetingsTasksPage> createState() => _MeetingsTasksPageState();
}

class _MeetingsTasksPageState extends ConsumerState<MeetingsTasksPage> {
  int _activeTab = 0; // 0 = Meetings, 1 = Tasks
  bool _isCardView = true;

  // Safe substring: chhoti string par crash nahi karega.
  String _short(dynamic v, int len) {
    final s = v?.toString() ?? '';
    if (s.isEmpty) return 'TBD';
    return s.length >= len ? s.substring(0, len) : s;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final meetingsAsync = ref.watch(meetingsStreamProvider);
    final tasksAsync = ref.watch(tasksStreamProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final meetingCount = meetingsAsync.value?.length ?? 0;
    final taskCount = tasksAsync.value?.length ?? 0;

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHero(theme, tt),
                const SizedBox(height: 24),
                _buildKpis(theme, meetingsAsync.value, tasksAsync.value),
                const SizedBox(height: 24),
                AppPanel(
                  title: _activeTab == 0 ? 'Meetings ($meetingCount)' : 'Tasks ($taskCount)',
                  headerIcon: _activeTab == 0 ? Icons.videocam : Icons.task_alt,
                  headerGradient: _activeTab == 0 ? theme.blueGrad : theme.orangeGrad,
                  headerTrailing: _activeTab == 0 ? _buildViewToggle() : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _tabChip('Meetings ($meetingCount)', 0, theme, tt),
                          _tabChip('Tasks ($taskCount)', 1, theme, tt),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_activeTab == 0)
                        meetingsAsync.when(
                          loading: () => _loading(theme),
                          error: (e, _) => _error(e, theme, tt),
                          data: (meetings) => _isCardView
                              ? _buildMeetingsCardView(meetings, theme, tt)
                              : _buildMeetingsListView(meetings, theme, tt),
                        )
                      else
                        tasksAsync.when(
                          loading: () => _loading(theme),
                          error: (e, _) => _error(e, theme, tt),
                          data: (tasks) => _buildTasksTable(tasks, theme, tt),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // HERO BANNER
  // ---------------------------------------------------------------
  Widget _buildHero(ThemeModel theme, TextTheme tt) {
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
              Text('Meetings & Tasks', style: tt.headlineMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                'Schedule meetings and assign tasks to your team.',
                style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddMeetingScreen()),
              );
              if (result == true) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Meeting Scheduled Successfully!', style: tt.bodyMedium?.copyWith(color: Colors.white)),
                      backgroundColor: theme.successColor,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Schedule Meeting'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: grad.colors.last,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------
  // KPI CARDS (real data)
  // ---------------------------------------------------------------
  Widget _buildKpis(ThemeModel theme, List<Map<String, dynamic>>? meetings, List<Map<String, dynamic>>? tasks) {
    String fmt(int? n) => n == null ? '—' : '$n';

    final int? totalMeetings = meetings?.length;
    final int? upcoming = meetings
        ?.where((m) => (m['status'] ?? 'Upcoming').toString().toLowerCase() == 'upcoming')
        .length;
    final int? totalTasks = tasks?.length;
    final int? highPriority = tasks?.where((t) => t['priority'] == 'High').length;

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final double cardWidth = w > 900 ? (w - 48) / 4 : (w > 600 ? (w - 16) / 2 : w);

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          AppKpiCard(
            title: 'Total Meetings',
            value: fmt(totalMeetings),
            icon: Icons.videocam,
            gradient: theme.blueGrad,
            width: cardWidth,
            trendIcon: null,
            onTap: () => setState(() => _activeTab = 0),
          ),
          AppKpiCard(
            title: 'Upcoming Meetings',
            value: fmt(upcoming),
            icon: Icons.event,
            gradient: theme.greenGrad,
            width: cardWidth,
            trendIcon: null,
          ),
          AppKpiCard(
            title: 'Total Tasks',
            value: fmt(totalTasks),
            icon: Icons.task_alt,
            gradient: theme.purpleGrad,
            width: cardWidth,
            trendIcon: null,
            onTap: () => setState(() => _activeTab = 1),
          ),
          AppKpiCard(
            title: 'High Priority Tasks',
            value: fmt(highPriority),
            icon: Icons.priority_high,
            gradient: theme.orangeGrad,
            width: cardWidth,
            trendIcon: null,
          ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------
  // TABS + VIEW TOGGLE
  // ---------------------------------------------------------------
  Widget _tabChip(String label, int index, ThemeModel theme, TextTheme tt) {
    final isActive = _activeTab == index;
    return Material(
      color: isActive ? theme.tealHighlight : theme.surfaceSubtle,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _activeTab = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: tt.labelSmall?.copyWith(
              color: isActive ? Colors.white : theme.textMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleButton(Icons.grid_view, true),
          _toggleButton(Icons.view_list, false),
        ],
      ),
    );
  }

  Widget _toggleButton(IconData icon, bool isCardType) {
    final isActive = _isCardView == isCardType;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _isCardView = isCardType),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }

  // ---------------------------------------------------------------
  // SHARED STATES
  // ---------------------------------------------------------------
  Widget _loading(ThemeModel theme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
    );
  }

  Widget _error(Object e, ThemeModel theme, TextTheme tt) {
    return Text('Error: $e', style: tt.bodyMedium?.copyWith(color: theme.dangerColor));
  }

  Widget _empty(String msg, ThemeModel theme, TextTheme tt) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(msg, style: tt.bodyMedium?.copyWith(color: theme.textMuted)),
      ),
    );
  }

  Widget _statusPill(String text, ThemeModel theme, TextTheme tt) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: theme.tealHighlight.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
      ),
    );
  }

  // ---------------------------------------------------------------
  // MEETINGS CARD VIEW
  // ---------------------------------------------------------------
  Widget _buildMeetingsCardView(List<Map<String, dynamic>> meetings, ThemeModel theme, TextTheme tt) {
    if (meetings.isEmpty) return _empty('No meetings scheduled.', theme, tt);

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final int cols = w > 900 ? 3 : (w > 600 ? 2 : 1);
      final double cardWidth = (w - 16 * (cols - 1)) / cols;

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: meetings.map((m) {
          return SizedBox(
            width: cardWidth,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(Icons.videocam, color: theme.tealHighlight, size: 24),
                      const SizedBox(width: 8),
                      Flexible(child: _statusPill((m['status'] ?? 'Upcoming').toString(), theme, tt)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    (m['title'] ?? 'Untitled Meeting').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 12, color: theme.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _short(m['meeting_time'], 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }

  // ---------------------------------------------------------------
  // MEETINGS LIST VIEW
  // ---------------------------------------------------------------
  Widget _buildMeetingsListView(List<Map<String, dynamic>> meetings, ThemeModel theme, TextTheme tt) {
    if (meetings.isEmpty) return _empty('No meetings scheduled.', theme, tt);

    return Column(
      children: meetings.map((m) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.videocam, color: theme.tealHighlight, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (m['title'] ?? 'Untitled').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('Status: ${m['status'] ?? 'Upcoming'}', style: tt.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(_short(m['meeting_time'], 16), style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------------------------------------------------------
  // TASKS TABLE
  // ---------------------------------------------------------------
  Widget _buildTasksTable(List<Map<String, dynamic>> tasks, ThemeModel theme, TextTheme tt) {
    if (tasks.isEmpty) return _empty('No tasks found.', theme, tt);

    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 4, child: Text('TASK TITLE', style: tt.labelSmall?.copyWith(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text('PRIORITY', style: tt.labelSmall?.copyWith(fontWeight: FontWeight.bold))),
            Expanded(flex: 2, child: Text('DUE', style: tt.labelSmall?.copyWith(fontWeight: FontWeight.bold))),
          ],
        ),
        Divider(color: theme.borderColor, height: 24),
        ...tasks.map((t) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: theme.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  (t['title'] ?? 'Untitled Task').toString(),
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  (t['priority'] ?? 'Medium').toString(),
                  style: tt.bodyMedium?.copyWith(
                    color: t['priority'] == 'High' ? theme.dangerColor : theme.goldLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(flex: 2, child: Text(_short(t['due_date'], 10), style: tt.bodySmall)),
            ],
          ),
        )),
      ],
    );
  }
}