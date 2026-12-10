import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../providers/dashboard_providers.dart';
import '../../providers/followup_providers.dart';
import '../../providers/lead_provider.dart';
import '../../providers/meeting_providers.dart';

/// One row in Today / This week / This month. It is built from the agent's
/// tasks, follow-ups and meetings, so nothing is added by hand.
class _Item {
  _Item({
    required this.kind,
    required this.id,
    required this.title,
    required this.sub,
    required this.due,
    required this.done,
    required this.group,
    required this.icon,
    this.who,
    this.waiting = false,
    this.status = '',
  });

  final String kind; // task | followup | meeting
  final String id;
  final String title;
  final String sub;
  final DateTime? due;
  final bool done;
  final String group;
  final IconData icon;
  final String? who;
  final bool waiting; // meeting waiting for Manager approval
  final String status;
}

const _groupOrder = [
  'Messages',
  'Calls',
  'Quotations',
  'Meetings',
  'Visits',
  'Tasks',
  'Other',
];

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key, required this.canAssign});
  final bool canAssign; // true = Manager / Admin (view only plus + Task)

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage> {
  late String _view; // today | week | month

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    final f = NavBus.takeFilter('Tasks');
    _view = (f == 'week' || f == 'month') ? f! : 'today';
  }

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  // ---------------------------------------------------------------- data

  List<_Item> _build(
      List<Map<String, dynamic>> tasks,
      List<Map<String, dynamic>> followUps,
      List<Map<String, dynamic>> meetings,
      ) {
    final out = <_Item>[];

    for (final t in tasks) {
      final s = t['status'].toString();
      if (s == 'cancelled') continue;
      final cat = t['category'].toString().toLowerCase();
      String group = 'Tasks';
      IconData icon = Icons.task_alt;
      if (cat.contains('quot')) {
        group = 'Quotations';
        icon = Icons.request_quote_outlined;
      } else if (cat.contains('call')) {
        group = 'Calls';
        icon = Icons.phone_outlined;
      } else if (cat.contains('message') || cat.contains('whatsapp')) {
        group = 'Messages';
        icon = Icons.chat_outlined;
      }
      out.add(_Item(
        kind: 'task',
        id: t['id'].toString(),
        title: t['title'].toString(),
        sub: [
          humanize(t['category'].toString()),
          if (t['description'] != null) t['description'].toString(),
        ].join('  •  '),
        due: DateTime.tryParse(t['due_at']?.toString() ?? '')?.toLocal(),
        done: s == 'completed',
        group: group,
        icon: icon,
        who: asMap(t['assignee'])['full_name']?.toString(),
        status: s,
      ));
    }

    for (final f in followUps) {
      final s = f['status'].toString();
      if (s != 'pending' && s != 'completed') continue;
      final type = f['follow_up_type'].toString();
      String group = 'Other';
      IconData icon = Icons.phone_callback_outlined;
      if (type == 'call') {
        group = 'Calls';
        icon = Icons.phone_outlined;
      } else if (type == 'whatsapp' || type == 'email') {
        group = 'Messages';
        icon = type == 'email' ? Icons.mail_outline : Icons.chat_outlined;
      } else if (type == 'meeting') {
        group = 'Meetings';
        icon = Icons.event_outlined;
      } else if (type == 'visit') {
        group = 'Visits';
        icon = Icons.directions_walk;
      }
      out.add(_Item(
        kind: 'followup',
        id: f['id'].toString(),
        title: asMap(f['lead'])['business_name']?.toString() ?? 'Follow-up',
        sub: [
          'Follow-up ${humanize(type).toLowerCase()}',
          if (f['notes'] != null) f['notes'].toString(),
        ].join('  •  '),
        due: DateTime.tryParse(f['due_at'].toString())?.toLocal(),
        done: s == 'completed',
        group: group,
        icon: icon,
        who: asMap(f['assignee'])['full_name']?.toString(),
        status: s,
      ));
    }

    for (final m in meetings) {
      final s = m['status'].toString();
      if (s != 'scheduled' &&
          s != 'rescheduled' &&
          s != 'completed' &&
          s != 'pending_approval') {
        continue;
      }
      out.add(_Item(
        kind: 'meeting',
        id: m['id'].toString(),
        title: asMap(m['lead'])['business_name']?.toString() ??
            m['title'].toString(),
        sub: [
          'Meeting',
          humanize(m['meeting_type'].toString()),
          if (m['location'] != null) m['location'].toString(),
        ].join('  •  '),
        due: DateTime.tryParse(m['scheduled_start'].toString())?.toLocal(),
        done: s == 'completed',
        group: 'Meetings',
        icon: Icons.event_outlined,
        who: asMap(m['agent'])['full_name']?.toString(),
        waiting: s == 'pending_approval',
        status: s,
      ));
    }

    out.sort((a, b) {
      final x = a.due ?? DateTime(2100);
      final y = b.due ?? DateTime(2100);
      return x.compareTo(y);
    });
    return out;
  }

  // ------------------------------------------------------------- actions

  Future<String?> _askNotes(String title, String label) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: c,
            maxLines: 4,
            autofocus: true,
            decoration: InputDecoration(labelText: label),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Mark done')),
        ],
      ),
    );
    if (ok != true) return null;
    if (c.text.trim().isEmpty) {
      _msg('A short note is required', bad: true);
      return null;
    }
    return c.text.trim();
  }

  Future<void> _markDone(_Item it) async {
    try {
      if (it.kind == 'task') {
        await _db.from('tasks').update({'status': 'completed'}).eq('id', it.id);
        ref.invalidate(tasksProvider);
      } else if (it.kind == 'followup') {
        final n = await _askNotes('Complete follow-up', 'What was discussed? *');
        if (n == null) return;
        await _db
            .from('follow_ups')
            .update({'status': 'completed', 'outcome_notes': n}).eq('id', it.id);
        ref.invalidate(followUpsProvider);
      } else {
        final n = await _askNotes('Complete meeting', 'Meeting outcome *');
        if (n == null) return;
        await _db
            .from('meetings')
            .update({'status': 'completed', 'outcome_notes': n}).eq('id', it.id);
        ref.invalidate(meetingsProvider);
      }
      ref.invalidate(agentDashboardProvider);
      _msg('Marked as done');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  Future<void> _start(_Item it) async {
    try {
      await _db.from('tasks').update({'status': 'in_progress'}).eq('id', it.id);
      ref.invalidate(tasksProvider);
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  void _open(_Item it) {
    if (it.kind == 'followup') NavBus.open('Follow-ups');
    if (it.kind == 'meeting') NavBus.open('Meetings');
  }

  Future<void> _add() async {
    final cats = await ref.read(taskCategoriesProvider.future);
    final agents =
    widget.canAssign ? await ref.read(agentsProvider.future) : const [];
    if (!mounted) return;
    if (cats.isEmpty) {
      _msg('No task categories found', bad: true);
      return;
    }

    final title = TextEditingController();
    final desc = TextEditingController();
    String category = cats.any((c) => c['code'] == 'other')
        ? 'other'
        : cats.first['code'].toString();
    String priority = 'medium';
    String? agentId;
    DateTime? due;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New task'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: title,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(labelText: 'Title *')),
                const SizedBox(height: 12),
                TextField(
                    controller: desc,
                    maxLines: 2,
                    decoration:
                    const InputDecoration(labelText: 'Details (optional)')),
                const SizedBox(height: 12),
                if (widget.canAssign) ...[
                  DropdownButtonFormField<String>(
                    initialValue: agentId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Assign to *'),
                    items: [
                      for (final a in agents)
                        DropdownMenuItem(
                            value: a['id'] as String,
                            child: Text(a['full_name'].toString())),
                    ],
                    onChanged: (v) => setS(() => agentId = v),
                  ),
                  const SizedBox(height: 12),
                ],
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in cats)
                      DropdownMenuItem(
                          value: c['code'] as String,
                          child: Text(c['label'].toString())),
                  ],
                  onChanged: (v) => setS(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: [
                    for (final p in const ['low', 'medium', 'high', 'urgent'])
                      DropdownMenuItem(value: p, child: Text(humanize(p))),
                  ],
                  onChanged: (v) => setS(() => priority = v ?? priority),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(due == null
                      ? 'Due date (optional)'
                      : fmtDateTime(due!.toUtc().toIso8601String())),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now(),
                      firstDate:
                      DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d == null || !ctx.mounted) return;
                    final t = await showTimePicker(
                        context: ctx, initialTime: TimeOfDay.now());
                    if (t == null) return;
                    setS(() => due =
                        DateTime(d.year, d.month, d.day, t.hour, t.minute));
                  },
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: (title.text.trim().isEmpty ||
                    (widget.canAssign && agentId == null))
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final uid = _db.auth.currentUser!.id;
      await _db.from('tasks').insert({
        'title': title.text.trim(),
        'description': desc.text.trim().isEmpty ? null : desc.text.trim(),
        'category': category,
        'priority': priority,
        'assigned_to': widget.canAssign ? agentId : uid,
        'created_by': uid,
        if (due != null) 'due_at': due!.toUtc().toIso8601String(),
      });
      ref.invalidate(tasksProvider);
      _msg('Task added');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  // ----------------------------------------------------------------- UI

  Widget _row(_Item it, {bool overdue = false}) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isLate = !it.done && it.due != null && it.due!.isBefore(now);
    final color = it.done
        ? AppColors.success
        : (overdue || isLate)
        ? AppColors.danger
        : AppColors.primary;
    final timeText = it.due == null
        ? 'No due date'
        : (_day(it.due!) == _day(now) || _view != 'today')
        ? DateFormat('EEE d MMM, hh:mm a').format(it.due!)
        : '${DateFormat('d MMM').format(it.due!)} (was due)';

    Widget? trailing;
    if (!widget.canAssign && !it.done && !it.waiting) {
      trailing = Row(mainAxisSize: MainAxisSize.min, children: [
        if (it.kind == 'task' && it.status == 'todo')
          TextButton(onPressed: () => _start(it), child: const Text('Start')),
        FilledButton(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14)),
          onPressed: () => _markDone(it),
          child: const Text('Done'),
        ),
      ]);
    } else if (it.waiting) {
      trailing = const Chip(label: Text('Waiting approval'));
    } else if (it.done) {
      trailing = const Icon(Icons.check_circle, color: AppColors.success);
    }

    return Card(
      shape: overdue
          ? RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)))
          : null,
      child: ListTile(
        onTap: () => _open(it),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(it.icon, color: color, size: 20),
        ),
        title: Text(it.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              decoration: it.done ? TextDecoration.lineThrough : null,
              color: it.done ? theme.hintColor : null,
            )),
        subtitle: Text(
          [
            timeText,
            it.sub,
            if (widget.canAssign && it.who != null) it.who!,
          ].where((e) => e.isNotEmpty).join('  •  '),
          style: TextStyle(color: isLate ? AppColors.danger : null),
        ),
        trailing: trailing,
      ),
    );
  }

  Widget _heading(String text, {int? count, Color? color, IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
        ],
        Text(text,
            style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text('$count',
              style: TextStyle(color: Theme.of(context).hintColor)),
        ],
      ]),
    );
  }

  List<Widget> _grouped(List<_Item> items) {
    final out = <Widget>[];
    for (final g in _groupOrder) {
      final list = items.where((e) => e.group == g).toList();
      if (list.isEmpty) continue;
      out.add(_heading(g, count: list.length));
      for (final it in list) {
        out.add(Padding(
            padding: const EdgeInsets.only(bottom: 6), child: _row(it)));
      }
    }
    return out;
  }

  List<Widget> _todayView(List<_Item> all) {
    final today = _day(DateTime.now());
    final overdue = all
        .where((e) => !e.done && e.due != null && e.due!.isBefore(today))
        .toList();
    final due = all
        .where((e) => e.due != null && _day(e.due!) == today)
        .toList();
    final nodate = all.where((e) => e.due == null && !e.done).toList();
    final done = due.where((e) => e.done).length;

    return [
      Text(
        '${due.length} due today  •  $done done  •  ${overdue.length} overdue',
        style: TextStyle(color: Theme.of(context).hintColor),
      ),
      const SizedBox(height: 12),
      _cards(due, 'Due today'),
      if (overdue.isNotEmpty) ...[
        _heading('Overdue',
            count: overdue.length,
            color: AppColors.danger,
            icon: Icons.warning_amber_rounded),
        for (final it in overdue)
          Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _row(it, overdue: true)),
      ],
      ..._grouped(due),
      if (nodate.isNotEmpty) ...[
        _heading('No due date', count: nodate.length),
        for (final it in nodate)
          Padding(
              padding: const EdgeInsets.only(bottom: 6), child: _row(it)),
      ],
      if (overdue.isEmpty && due.isEmpty && nodate.isEmpty)
        _empty('Nothing due today. Enjoy the quiet.'),
    ];
  }

  List<Widget> _weekView(List<_Item> all) {
    final today = _day(DateTime.now());
    final end = today.add(const Duration(days: 7));
    final overdue = all
        .where((e) => !e.done && e.due != null && e.due!.isBefore(today))
        .toList();
    final week = all
        .where((e) =>
    e.due != null && !e.due!.isBefore(today) && e.due!.isBefore(end))
        .toList();
    final done = week.where((e) => e.done).length;

    final out = <Widget>[
      Text(
        '${week.length} items in the next 7 days  •  $done done  •  ${overdue.length} overdue',
        style: TextStyle(color: Theme.of(context).hintColor),
      ),
      const SizedBox(height: 12),
      _cards(week, 'Next 7 days'),
    ];
    if (overdue.isNotEmpty) {
      out.add(_heading('Overdue',
          count: overdue.length,
          color: AppColors.danger,
          icon: Icons.warning_amber_rounded));
      for (final it in overdue) {
        out.add(Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _row(it, overdue: true)));
      }
    }
    for (var i = 0; i < 7; i++) {
      final d = today.add(Duration(days: i));
      final list = week.where((e) => _day(e.due!) == d).toList();
      if (list.isEmpty) continue;
      out.add(_heading(
          i == 0 ? 'Today, ${DateFormat('d MMM').format(d)}' : DateFormat('EEEE, d MMM').format(d),
          count: list.length));
      for (final it in list) {
        out.add(Padding(
            padding: const EdgeInsets.only(bottom: 6), child: _row(it)));
      }
    }
    if (overdue.isEmpty && week.isEmpty) out.add(_empty('Nothing planned this week.'));
    return out;
  }

  Widget _metric(String title, String value, String sub, IconData icon,
      Color color) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.hintColor)),
                  Text(value,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  Text(sub,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.hintColor)),
                ]),
          ),
        ]),
      ),
    );
  }
  Widget _cards(List<_Item> scope, String sub) {
    int done(String k) => scope.where((e) => e.kind == k && e.done).length;
    int total(String k) => scope.where((e) => e.kind == k).length;
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 640 ? 3 : 1;
      const gap = 12.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        SizedBox(
            width: w,
            child: _metric(
                'Meetings done',
                '${done('meeting')} / ${total('meeting')}',
                sub,
                Icons.event_available_outlined,
                AppColors.cyan)),
        SizedBox(
            width: w,
            child: _metric(
                'Follow-ups done',
                '${done('followup')} / ${total('followup')}',
                sub,
                Icons.phone_callback_outlined,
                AppColors.primary)),
        SizedBox(
            width: w,
            child: _metric(
                'Tasks done',
                '${done('task')} / ${total('task')}',
                sub,
                Icons.task_alt,
                AppColors.success)),
      ]);
    });
  }
  List<Widget> _monthView(List<_Item> all) {
    final now = DateTime.now();
    final m0 = DateTime(now.year, now.month, 1);
    final m1 = DateTime(now.year, now.month + 1, 1);
    final today = _day(now);
    final month = all
        .where((e) => e.due != null && !e.due!.isBefore(m0) && e.due!.isBefore(m1))
        .toList();
    final overdue = all
        .where((e) => !e.done && e.due != null && e.due!.isBefore(today))
        .toList();

    final perf = asMap(asMap(ref.watch(agentDashboardProvider).asData?.value)['performance']);

    int doneOf(bool Function(_Item) f) => month.where((e) => f(e) && e.done).length;
    int allOf(bool Function(_Item) f) => month.where(f).length;

    final mTarget = toNum(perf['target_meetings']).toInt();
    final mDone = doneOf((e) => e.kind == 'meeting');
    final mAll = allOf((e) => e.kind == 'meeting');
    final fDone = doneOf((e) => e.kind == 'followup');
    final fAll = allOf((e) => e.kind == 'followup');
    final tDone = doneOf((e) => e.kind == 'task');
    final tAll = allOf((e) => e.kind == 'task');

    final out = <Widget>[
      Text(
        '${DateFormat('MMMM yyyy').format(now)}  •  ${month.where((e) => e.done).length} of ${month.length} done  •  ${overdue.length} overdue',
        style: TextStyle(color: Theme.of(context).hintColor),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 640 ? 3 : 1;
        const gap = 12.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          SizedBox(
              width: w,
              child: _metric(
                  'Meetings done',
                  mTarget > 0 ? '$mDone / $mTarget' : '$mDone / $mAll',
                  mTarget > 0 ? 'Monthly target' : 'Scheduled this month',
                  Icons.event_available_outlined,
                  AppColors.cyan)),
          SizedBox(
              width: w,
              child: _metric('Follow-ups done', '$fDone / $fAll',
                  'Due this month', Icons.phone_callback_outlined, AppColors.primary)),
          SizedBox(
              width: w,
              child: _metric('Tasks done', '$tDone / $tAll', 'Due this month',
                  Icons.task_alt, AppColors.success)),
        ]);
      }),
    ];

    if (overdue.isNotEmpty) {
      out.add(_heading('Overdue',
          count: overdue.length,
          color: AppColors.danger,
          icon: Icons.warning_amber_rounded));
      for (final it in overdue) {
        out.add(Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _row(it, overdue: true)));
      }
    }

    // Group the rest of the month by week.
    final weeks = <DateTime, List<_Item>>{};
    for (final it in month) {
      final d = _day(it.due!);
      final start = d.subtract(Duration(days: d.weekday - 1));
      weeks.putIfAbsent(start, () => []).add(it);
    }
    final keys = weeks.keys.toList()..sort();
    for (final k in keys) {
      final list = weeks[k]!;
      final done = list.where((e) => e.done).length;
      final end = k.add(const Duration(days: 6));
      out.add(_heading(
          '${DateFormat('d MMM').format(k)} to ${DateFormat('d MMM').format(end)}',
          count: list.length));
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text('$done done, ${list.length - done} to do',
            style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
      ));
      for (final it in list) {
        out.add(Padding(
            padding: const EdgeInsets.only(bottom: 6), child: _row(it)));
      }
    }
    if (month.isEmpty && overdue.isEmpty) out.add(_empty('Nothing planned this month.'));
    return out;
  }

  Widget _empty(String t) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Center(
        child: Text(t, style: TextStyle(color: Theme.of(context).hintColor))),
  );

  @override
  Widget build(BuildContext context) {
    final tasksA = ref.watch(tasksProvider);
    final fuA = ref.watch(followUpsProvider);
    final meA = ref.watch(meetingsProvider);

    Widget body;
    final err = tasksA.error ?? fuA.error ?? meA.error;
    if (err != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(err.toString(), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () {
                  ref.invalidate(tasksProvider);
                  ref.invalidate(followUpsProvider);
                  ref.invalidate(meetingsProvider);
                },
                child: const Text('Retry')),
          ]),
        ),
      );
    } else if (!tasksA.hasValue || !fuA.hasValue || !meA.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final all = _build(tasksA.value!, fuA.value!, meA.value!);
      final children = _view == 'week'
          ? _weekView(all)
          : _view == 'month'
          ? _monthView(all)
          : _todayView(all);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: children,
      );
    }

    Widget chip(String key, String label) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _view == key,
        onSelected: (_) => setState(() => _view = key),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.canAssign
          ? FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Task'),
      )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                chip('today', 'Today'),
                chip('week', 'This week'),
                chip('month', 'This month'),
              ]),
            ),
            Expanded(child: body),
          ]),
        ),
      ),
    );
  }
}
