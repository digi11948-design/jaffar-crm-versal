import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/nav_bus.dart';
import '../../providers/calendar_providers.dart';

class CalendarPage extends ConsumerWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthState = ref.watch(calendarMonthProvider);
    final asyncEvents = ref.watch(calendarEventsProvider);
    final theme = Theme.of(context);

    final firstDayOfMonth = DateTime(monthState.year, monthState.month, 1);
    final daysInMonth = DateTime(monthState.year, monthState.month + 1, 0).day;
    final firstWeekday = firstDayOfMonth.weekday % 7;

    void changeMonth(int delta) {
      ref.read(calendarMonthProvider.notifier).changeMonth(delta);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('JAFFAR SALES CRM / WORKSPACE',
                          style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700,
                              color: theme.hintColor)),
                      const SizedBox(height: 4),
                      Text('Calendar',
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text('Monthly schedule for meetings, visits and follow-ups.',
                          style: TextStyle(color: theme.hintColor)),
                    ],
                  ),
                ),
                IconButton(
                    onPressed: () => changeMonth(-1),
                    icon: const Icon(Icons.chevron_left)),
                Text(
                    DateFormat('MMMM yyyy').format(firstDayOfMonth),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                IconButton(
                    onPressed: () => changeMonth(1),
                    icon: const Icon(Icons.chevron_right)),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final day in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
                          Expanded(
                            child: Center(
                              child: Text(day,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: theme.hintColor,
                                      fontSize: 12)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    asyncEvents.when(
                      loading: () => const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())),
                      error: (e, _) => Center(child: Text('Could not load events: $e')),
                      data: (events) {
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            childAspectRatio: 1.2,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: firstWeekday + daysInMonth,
                          itemBuilder: (context, index) {
                            if (index < firstWeekday) {
                              return const SizedBox.shrink();
                            }
                            final day = index - firstWeekday + 1;
                            final date = DateTime(monthState.year, monthState.month, day);
                            final dayEvents = events.where((e) => e.time.year == date.year && e.time.month == date.month && e.time.day == date.day).toList();
                            final isToday = DateTime.now().year == date.year && DateTime.now().month == date.month && DateTime.now().day == date.day;

                            return InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                if (dayEvents.isEmpty) return;
                                if (dayEvents.any((e) => e.type == 'meeting')) {
                                  NavBus.open('Meetings');
                                } else if (dayEvents.any((e) => e.type == 'follow_up')) {
                                  NavBus.open('Follow-ups');
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isToday ? AppColors.primary : theme.dividerColor,
                                    width: isToday ? 2 : 1,
                                  ),
                                  color: isToday ? AppColors.primary.withValues(alpha: 0.05) : null,
                                ),
                                padding: const EdgeInsets.all(6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('$day',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                                          color: isToday ? AppColors.primary : null,
                                        )),
                                    const SizedBox(height: 4),
                                    Expanded(
                                      child: ListView(
                                        padding: EdgeInsets.zero,
                                        children: [
                                          for (final e in dayEvents)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 2),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: (e.type == 'meeting' ? AppColors.cyan : AppColors.orange).withValues(alpha: 0.2),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  e.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: e.type == 'meeting' ? AppColors.cyan : AppColors.orange,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}