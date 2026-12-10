import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/calendar_providers.dart';
import '../../providers/theme_provider.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  // Jis din par user ne tap kiya (null = aaj, agar aaj isi mahine mein ho).
  DateTime? _selected;

  // Har build par current theme se hi colors lete hain.
  ThemeModel get theme => AppThemes.current;

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _changeMonth(int delta) {
    ref.read(calendarMonthProvider.notifier).changeMonth(delta);
    setState(() => _selected = null);
  }

  void _goToday() {
    final now = DateTime.now();
    final s = ref.read(calendarMonthProvider);
    final delta = (now.year - s.year) * 12 + (now.month - s.month);
    if (delta != 0) {
      ref.read(calendarMonthProvider.notifier).changeMonth(delta);
    }
    setState(() => _selected = DateTime(now.year, now.month, now.day));
  }

  Color _typeColor(dynamic type) {
    switch (type) {
      case 'meeting':
        return theme.primaryColor;
      case 'follow_up':
        return theme.goldLight;
      default:
        return theme.textMuted;
    }
  }

  IconData _typeIcon(dynamic type) {
    switch (type) {
      case 'meeting':
        return Icons.groups;
      case 'follow_up':
        return Icons.alarm;
      default:
        return Icons.event;
    }
  }

  String _typeLabel(dynamic type) {
    switch (type) {
      case 'meeting':
        return 'Meeting';
      case 'follow_up':
        return 'Follow-up';
      default:
        return humanize(type?.toString() ?? 'event');
    }
  }

  List<dynamic> _eventsOn(List<dynamic> events, DateTime d) {
    final list = events.where((e) => _same(e.time as DateTime, d)).toList();
    list.sort((a, b) => (a.time as DateTime).compareTo(b.time as DateTime));
    return list;
  }

  void _openEvent(dynamic e) {
    if (e.type == 'meeting') {
      NavBus.open('Meetings');
    } else if (e.type == 'follow_up') {
      NavBus.open('Follow-ups');
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);

    final monthState = ref.watch(calendarMonthProvider);
    final asyncEvents = ref.watch(calendarEventsProvider);

    final firstDayOfMonth = DateTime(monthState.year, monthState.month, 1);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildHeader(firstDayOfMonth),
            const SizedBox(height: 24),
            asyncEvents.when(
              loading: () => Padding(
                padding: const EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator(color: theme.primaryColor)),
              ),
              error: (e, _) => _buildError(e),
              data: (events) => _buildBody(monthState.year, monthState.month, events),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(int year, int month, List<dynamic> events) {
    final now = DateTime.now();
    final monthEvents = events
        .where((e) => (e.time as DateTime).year == year && (e.time as DateTime).month == month)
        .toList();
    final meetings = monthEvents.where((e) => e.type == 'meeting').length;
    final followUps = monthEvents.where((e) => e.type == 'follow_up').length;
    final todayCount = events.where((e) => _same(e.time as DateTime, now)).length;

    // Selected din: user ka chuna hua, warna aaj (agar isi mahine mein ho).
    DateTime? selected = _selected;
    if (selected == null || selected.year != year || selected.month != month) {
      selected = (now.year == year && now.month == month)
          ? DateTime(now.year, now.month, now.day)
          : null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStats(meetings, followUps, monthEvents.length, todayCount),
        const SizedBox(height: 24),
        _buildCalendarPanel(year, month, events, selected),
        const SizedBox(height: 24),
        _buildAgendaPanel(events, selected),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER (month navigation hero banner mein)
  // ---------------------------------------------------------------------------
  Widget _buildHeader(DateTime firstDayOfMonth) {
    Widget navBtn(IconData icon, String tip, VoidCallback onTap) => IconButton(
      onPressed: onTap,
      tooltip: tip,
      icon: Icon(icon, color: Colors.white),
      style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.2)),
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: theme.primaryColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calendar', style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            'Monthly schedule for meetings, visits and follow-ups.',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              navBtn(Icons.chevron_left, 'Previous month', () => _changeMonth(-1)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(firstDayOfMonth),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              navBtn(Icons.chevron_right, 'Next month', () => _changeMonth(1)),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _goToday,
                icon: const Icon(Icons.today, size: 18, color: Colors.white),
                label: const Text('Today', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------------
  Widget _buildStats(int meetings, int followUps, int total, int today) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Meetings',
          value: '$meetings',
          icon: Icons.groups,
          gradient: theme.blueGrad,
          trendText: 'This month',
        ),
        AppKpiCard(
          title: 'Follow-ups',
          value: '$followUps',
          icon: Icons.alarm,
          gradient: theme.orangeGrad,
          trendText: 'This month',
        ),
        AppKpiCard(
          title: 'Total Events',
          value: '$total',
          icon: Icons.event_available,
          gradient: theme.purpleGrad,
          trendText: 'Scheduled this month',
        ),
        AppKpiCard(
          title: 'Today',
          value: '$today',
          icon: Icons.today,
          gradient: theme.greenGrad,
          trendText: 'Events today',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // MONTH GRID (chhoti screen par dots, badi screen par event chips)
  // ---------------------------------------------------------------------------
  Widget _buildCalendarPanel(int year, int month, List<dynamic> events, DateTime? selected) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday % 7; // Sunday = 0
    final now = DateTime.now();

    return AppPanel(
      title: 'Month View',
      headerIcon: Icons.calendar_month,
      headerGradient: theme.blueGrad,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool compact = constraints.maxWidth < 560;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (final day in const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
                    Expanded(
                      child: Center(
                        child: Text(
                          compact ? day.substring(0, 1) : day,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.textMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisExtent: compact ? 52 : 96,
                  crossAxisSpacing: compact ? 4 : 8,
                  mainAxisSpacing: compact ? 4 : 8,
                ),
                itemCount: firstWeekday + daysInMonth,
                itemBuilder: (context, index) {
                  if (index < firstWeekday) return const SizedBox.shrink();
                  final day = index - firstWeekday + 1;
                  final date = DateTime(year, month, day);
                  final dayEvents = _eventsOn(events, date);
                  final isToday = _same(date, now);
                  final isSelected = selected != null && _same(date, selected);
                  return _buildDayCell(date, dayEvents, isToday, isSelected, compact);
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _legendDot(theme.primaryColor, 'Meeting'),
                  const SizedBox(width: 16),
                  _legendDot(theme.goldLight, 'Follow-up'),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted)),
      ],
    );
  }

  Widget _buildDayCell(
      DateTime date,
      List<dynamic> dayEvents,
      bool isToday,
      bool isSelected,
      bool compact,
      ) {
    final Color borderColor =
    (isSelected || isToday) ? theme.primaryColor : theme.borderColor;
    final double borderWidth = isSelected ? 2 : (isToday ? 1.5 : 1);
    final Color bg = isSelected
        ? theme.primaryColor.withValues(alpha: 0.12)
        : (isToday ? theme.primaryColor.withValues(alpha: 0.05) : theme.surfaceSubtle);

    final dayText = Text(
      '${date.day}',
      style: TextStyle(
        fontSize: compact ? 12 : 14,
        fontWeight: (isToday || isSelected) ? FontWeight.w900 : FontWeight.w600,
        color: (isToday || isSelected) ? theme.primaryColor : theme.textMain,
      ),
    );

    Widget content;
    if (compact) {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          dayText,
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final e in dayEvents.take(3))
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(color: _typeColor(e.type), shape: BoxShape.circle),
                ),
            ],
          ),
        ],
      );
    } else {
      final shown = dayEvents.take(2).toList();
      final extra = dayEvents.length - shown.length;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dayText,
          const SizedBox(height: 4),
          for (final e in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: _typeColor(e.type).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e.title.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _typeColor(e.type),
                  ),
                ),
              ),
            ),
          if (extra > 0)
            Text('+$extra more', style: TextStyle(fontSize: 10, color: theme.textMuted)),
        ],
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _selected = date),
      child: Container(
        padding: EdgeInsets.all(compact ? 4 : 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: borderWidth),
          color: bg,
        ),
        child: ClipRect(child: content),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // AGENDA (selected din ke events)
  // ---------------------------------------------------------------------------
  Widget _buildAgendaPanel(List<dynamic> events, DateTime? selected) {
    final dayEvents = selected == null ? const <dynamic>[] : _eventsOn(events, selected);

    return AppPanel(
      title: selected == null ? 'Day Agenda' : DateFormat('EEEE, d MMMM yyyy').format(selected),
      headerIcon: Icons.event_note,
      headerGradient: theme.purpleGrad,
      headerTrailing: selected == null
          ? null
          : Text(
        '${dayEvents.length} event${dayEvents.length == 1 ? '' : 's'}',
        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
      ),
      child: selected == null
          ? _agendaMessage('Select a day on the calendar to see its schedule.')
          : dayEvents.isEmpty
          ? _agendaMessage('No meetings or follow-ups on this day.')
          : Column(
        children: [
          for (var i = 0; i < dayEvents.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _buildAgendaItem(dayEvents[i]),
          ],
        ],
      ),
    );
  }

  Widget _agendaMessage(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted),
        ),
      ),
    );
  }

  Widget _buildAgendaItem(dynamic e) {
    final color = _typeColor(e.type);
    final time = DateFormat('hh:mm a').format(e.time as DateTime);

    return AppCard(
      onTap: () => _openEvent(e),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_typeIcon(e.type), color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '$time  •  ${_typeLabel(e.type)}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: theme.textMuted),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ERROR
  // ---------------------------------------------------------------------------
  Widget _buildError(Object error) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: theme.dangerColor),
              const SizedBox(height: 8),
              Text(
                'Could not load events: $error',
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(calendarEventsProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}