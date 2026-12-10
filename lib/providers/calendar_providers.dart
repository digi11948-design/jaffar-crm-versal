import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CalendarMonth {
  CalendarMonth(this.year, this.month);
  final int year;
  final int month;

  @override
  bool operator ==(Object other) =>
      other is CalendarMonth && other.year == year && other.month == month;

  @override
  int get hashCode => year * 100 + month;
}

// Naya format: StateProvider ki jagah NotifierProvider use hota hai
class CalendarMonthNotifier extends Notifier<CalendarMonth> {
  @override
  CalendarMonth build() {
    final now = DateTime.now();
    return CalendarMonth(now.year, now.month);
  }

  void changeMonth(int delta) {
    final newMonth = state.month + delta;
    if (newMonth > 12) {
      state = CalendarMonth(state.year + 1, 1);
    } else if (newMonth < 1) {
      state = CalendarMonth(state.year - 1, 12);
    } else {
      state = CalendarMonth(state.year, newMonth);
    }
  }
}

final calendarMonthProvider =
NotifierProvider<CalendarMonthNotifier, CalendarMonth>(CalendarMonthNotifier.new);

class CalendarEvent {
  CalendarEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.time,
    required this.isAllDay,
  });
  final String id;
  final String title;
  final String type;
  final DateTime time;
  final bool isAllDay;
}

final calendarEventsProvider =
FutureProvider.autoDispose<List<CalendarEvent>>((ref) async {
  final monthState = ref.watch(calendarMonthProvider);
  final db = Supabase.instance.client;

  final start = DateTime(monthState.year, monthState.month, 1);
  final end = DateTime(monthState.year, monthState.month + 1, 0);
  final startStr = start.toUtc().toIso8601String();
  final endStr = end.toUtc().toIso8601String();

  final meetingsQuery = db
      .from('meetings')
      .select('id, title, scheduled_start')
      .gte('scheduled_start', startStr)
      .lte('scheduled_start', endStr);

  final followupsQuery = db
      .from('follow_ups')
      .select('id, notes, due_at, lead:leads(business_name)')
      .gte('due_at', startStr)
      .lte('due_at', endStr)
      .eq('status', 'pending');

  final results = await Future.wait([meetingsQuery, followupsQuery]);
  final meetings = List<Map<String, dynamic>>.from(results[0] as List);
  final followups = List<Map<String, dynamic>>.from(results[1] as List);

  final events = <CalendarEvent>[];

  for (final m in meetings) {
    final dt = DateTime.parse(m['scheduled_start']).toLocal();
    events.add(CalendarEvent(
      id: m['id'],
      title: m['title'] ?? 'Meeting',
      type: 'meeting',
      time: dt,
      isAllDay: false,
    ));
  }

  for (final f in followups) {
    final dt = DateTime.parse(f['due_at']).toLocal();
    final leadName = f['lead']?['business_name'] ?? 'Follow-up';
    events.add(CalendarEvent(
      id: f['id'],
      title: 'Follow-up: $leadName',
      type: 'follow_up',
      time: dt,
      isAllDay: false,
    ));
  }

  return events;
});
