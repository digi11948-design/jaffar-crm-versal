import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart'; // Theme import
import '../../core/helpers/format.dart';
import '../../providers/lead_providers.dart';

/// The one flow every lead follows.
const kStageLabels = [
  'Lead added',
  'Meeting',
  'Quotation',
  'Negotiation',
  'Won',
];

const kMeetingTypes = {
  'client_office': 'Client office',
  'online': 'Online',
  'company_office': 'Company office',
  'phone': 'Phone',
};

/// Which step of the flow a database status belongs to.
/// 0 Lead added (new, contacted, interested) | 1 Meeting | 2 Quotation
/// 3 Negotiation | 4 Won | -1 anything else (Lost or custom).
int stageIndex(String status) {
  switch (status) {
    case 'new':
    case 'contacted':
    case 'interested':
      return 0;
    case 'meeting_scheduled':
    case 'meeting_completed':
      return 1;
    case 'quotation_sent':
      return 2;
    case 'negotiation':
      return 3;
    case 'won':
      return 4;
    default:
      return -1;
  }
}

void flowMsg(BuildContext c, String t, {bool bad = false}) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    content: Text(t),
    backgroundColor: bad ? AppThemes.current.dangerColor : null,
  ));
}

void refreshLeadData(WidgetRef ref) {
  ref.invalidate(leadsProvider);
  ref.invalidate(leadDetailProvider);
  ref.invalidate(pendingApprovalsProvider);
}

// ---------------------------------------------------------------- badges

class FlowBadge extends StatelessWidget {
  const FlowBadge(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(text,
          style:
          TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11)),
    );
  }
}

/// "Unapproved", "Rejected" and "Update unapproved" badges for a lead row.
List<Widget> leadBadges(Map<String, dynamic> l) {
  final a = l['approval_status']?.toString() ?? 'approved';
  return [
    if (a == 'pending') FlowBadge('Unapproved', AppThemes.current.goldLight),
    if (a == 'rejected') FlowBadge('Rejected', AppThemes.current.dangerColor),
    if (l['has_pending_update'] == true)
      FlowBadge('Update unapproved', AppThemes.current.goldLight),
  ];
}

Color updateStatusColor(String s) {
  switch (s) {
    case 'approved':
      return AppThemes.current.successColor;
    case 'rejected':
      return AppThemes.current.dangerColor;
    default:
      return AppThemes.current.goldLight;
  }
}

// -------------------------------------------------------------- timeline

/// Lead added → Meeting → Quotation → Negotiation → Won.
/// Done steps are green, the current step is blue, a step waiting for
/// Manager approval is orange.
class StageTimeline extends StatelessWidget {
  const StageTimeline({super.key, required this.status, this.pendingStatus});
  final String status;
  final String? pendingStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cur = stageIndex(status);
    final pend = pendingStatus == null ? -1 : stageIndex(pendingStatus!);
    final lost = status == 'lost';

    Widget dot(int i) {
      final done = !lost && cur >= 0 && i < cur;
      final current = !lost && i == cur;
      final waiting = i == pend && i != cur;
      Color c;
      IconData icon;
      bool filled;
      if (waiting) {
        c = AppThemes.current.goldLight;
        icon = Icons.hourglass_top;
        filled = false;
      } else if (done) {
        c = AppThemes.current.successColor;
        icon = Icons.check;
        filled = true;
      } else if (current) {
        c = AppThemes.current.tealHighlight;
        icon = i == 4 ? Icons.emoji_events : Icons.circle;
        filled = true;
      } else {
        c = theme.hintColor;
        icon = Icons.circle_outlined;
        filled = false;
      }
      return SizedBox(
        width: 58,
        child: Column(children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: filled ? c : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(color: c, width: 2),
            ),
            child: Icon(icon,
                size: current && i != 4 ? 8 : 15,
                color: filled ? AppThemes.current.textMain : c),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(kStageLabels[i],
                style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                    (current || waiting) ? FontWeight.w800 : FontWeight.w500,
                    color: (current || waiting || done)
                        ? null
                        : theme.hintColor)),
          ),
        ]),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < kStageLabels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(top: 13),
                color: (!lost && cur >= 0 && i <= cur)
                    ? AppThemes.current.successColor
                    : theme.dividerColor,
              ),
            ),
          dot(i),
        ],
      ],
    );
  }
}

/// Note + meeting + follow-up lines of one lead update.
class UpdateLines extends StatelessWidget {
  const UpdateLines(this.u, {super.key});
  final Map<String, dynamic> u;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget line(IconData i, String t) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Icon(i, size: 15, color: theme.hintColor),
        const SizedBox(width: 6),
        Expanded(child: Text(t, style: theme.textTheme.bodySmall)),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(u['note']?.toString() ?? ''),
      if (u['meeting_at'] != null)
        line(
            Icons.event_outlined,
            'Meeting: ${fmtDateTime(u['meeting_at'])} '
                '(${kMeetingTypes[u['meeting_type']] ?? u['meeting_type']})'),
      if (u['followup_at'] != null)
        line(Icons.phone_callback_outlined,
            'Follow-up: ${fmtDateTime(u['followup_at'])}'),
    ]);
  }
}

// ---------------------------------------------------------------- actions

Future<DateTime?> _pickDateTime(BuildContext c, DateTime? initial) async {
  final now = DateTime.now();
  final d = await showDatePicker(
    context: c,
    initialDate: initial ?? now,
    firstDate: now.subtract(const Duration(days: 1)),
    lastDate: now.add(const Duration(days: 730)),
  );
  if (d == null || !c.mounted) return null;
  final t = await showTimePicker(
    context: c,
    initialTime: TimeOfDay.fromDateTime(initial ?? now),
  );
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

/// Agent (or Manager) sends a stage update with a note.
/// Agent: goes to the Manager for approval. Manager/Admin: applied at once.
Future<void> showUpdateDialog(
    BuildContext context,
    WidgetRef ref, {
      required String leadId,
      required String currentStatus,
      required bool isManager,
    }) async {
  final stages = await ref.read(leadStatusesProvider.future);
  if (!context.mounted) return;
  final opts =
  stages.where((s) => s['code'] != 'won' && s['code'] != 'lost').toList();
  if (opts.isEmpty) {
    flowMsg(context, 'No stages are available', bad: true);
    return;
  }

  String stage = opts.any((s) => s['code'] == currentStatus)
      ? currentStatus
      : opts.first['code'] as String;
  final note = TextEditingController();
  DateTime? meetingAt;
  DateTime? followAt;
  String meetingType = 'client_office';
  String? error;
  bool busy = false;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        Future<void> pick(bool meeting) async {
          final v = await _pickDateTime(ctx, meeting ? meetingAt : followAt);
          if (v == null) return;
          setS(() {
            if (meeting) {
              meetingAt = v;
            } else {
              followAt = v;
            }
          });
        }

        Future<void> send() async {
          if (note.text.trim().isEmpty) {
            setS(() => error = 'Write a note about what happened');
            return;
          }
          setS(() {
            busy = true;
            error = null;
          });
          try {
            await Supabase.instance.client.rpc('submit_lead_update', params: {
              'p_lead': leadId,
              'p_status': stage,
              'p_note': note.text.trim(),
              'p_meeting_at': meetingAt?.toUtc().toIso8601String(),
              'p_followup_at': followAt?.toUtc().toIso8601String(),
              'p_meeting_type': meetingType,
            });
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              refreshLeadData(ref);
              flowMsg(
                  context,
                  isManager
                      ? 'Update applied'
                      : 'Update sent to your Manager for approval');
            }
          } on PostgrestException catch (e) {
            setS(() {
              busy = false;
              error = e.message;
            });
          }
        }

        return AlertDialog(
          title: const Text('Update lead'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: stage,
                    decoration: const InputDecoration(labelText: 'Stage'),
                    items: [
                      for (final s in opts)
                        DropdownMenuItem(
                            value: s['code'] as String,
                            child: Text(s['label'].toString())),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setS(() => stage = v ?? stage),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: note,
                    maxLines: 3,
                    enabled: !busy,
                    decoration: const InputDecoration(
                        labelText: 'What happened? (note) *'),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => pick(true),
                        icon: const Icon(Icons.event_outlined, size: 18),
                        label: Text(
                            meetingAt == null
                                ? 'Meeting date (optional)'
                                : fmtDateTime(meetingAt!.toIso8601String()),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    if (meetingAt != null)
                      IconButton(
                          onPressed: () => setS(() => meetingAt = null),
                          icon: const Icon(Icons.close, size: 18)),
                  ]),
                  if (meetingAt != null) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: meetingType,
                      decoration:
                      const InputDecoration(labelText: 'Meeting type'),
                      items: [
                        for (final e in kMeetingTypes.entries)
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                      ],
                      onChanged: busy
                          ? null
                          : (v) => setS(() => meetingType = v ?? meetingType),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => pick(false),
                        icon: const Icon(Icons.phone_callback_outlined,
                            size: 18),
                        label: Text(
                            followAt == null
                                ? 'Next follow-up (optional)'
                                : fmtDateTime(followAt!.toIso8601String()),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ),
                    if (followAt != null)
                      IconButton(
                          onPressed: () => setS(() => followAt = null),
                          icon: const Icon(Icons.close, size: 18)),
                  ]),
                  const SizedBox(height: 12),
                  Text(
                      isManager
                          ? 'This will be applied straight away.'
                          : 'This goes to your Manager. Until it is approved the lead shows "Update unapproved".',
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).hintColor)),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(error!,
                        style: TextStyle(color: AppThemes.current.dangerColor)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: busy ? null : send,
              child: Text(busy ? 'Sending...' : 'Submit'),
            ),
          ],
        );
      },
    ),
  );
}

Future<String?> _askReason(BuildContext context, String title) async {
  final c = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: c,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Reason (the Agent will see this) *'),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel')),
        FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject')),
      ],
    ),
  );
  if (ok != true) return null;
  final t = c.text.trim();
  if (t.isEmpty) {
    if (context.mounted) flowMsg(context, 'A reason is required', bad: true);
    return null;
  }
  return t;
}

/// Manager/Admin approves or rejects a new lead. Returns true on success.
Future<bool> decideLead(
    BuildContext context, WidgetRef ref, String id, bool approve) async {
  String? note;
  if (!approve) {
    note = await _askReason(context, 'Reject this lead');
    if (note == null) return false;
  }
  try {
    await Supabase.instance.client.rpc('decide_lead',
        params: {'p_id': id, 'p_approve': approve, 'p_note': note});
    if (context.mounted) {
      refreshLeadData(ref);
      flowMsg(context, approve ? 'Lead approved' : 'Lead rejected');
    }
    return true;
  } on PostgrestException catch (e) {
    if (context.mounted) flowMsg(context, e.message, bad: true);
    return false;
  }
}

/// Manager/Admin approves or rejects an Agent's update. Returns true on success.
Future<bool> decideUpdate(
    BuildContext context, WidgetRef ref, String id, bool approve) async {
  String? note;
  if (!approve) {
    note = await _askReason(context, 'Reject this update');
    if (note == null) return false;
  }
  try {
    await Supabase.instance.client.rpc('decide_lead_update',
        params: {'p_id': id, 'p_approve': approve, 'p_note': note});
    if (context.mounted) {
      refreshLeadData(ref);
      flowMsg(context, approve ? 'Update approved' : 'Update rejected');
    }
    return true;
  } on PostgrestException catch (e) {
    if (context.mounted) flowMsg(context, e.message, bad: true);
    return false;
  }
}