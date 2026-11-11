import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'form_kit.dart';

/// Opens the Add Meeting popup. Returns true when a meeting was saved.
Future<bool?> showAddMeetingForm(BuildContext context) =>
    showDialog<bool>(context: context, builder: (_) => const _AddMeetingForm());

class _AddMeetingForm extends StatefulWidget {
  const _AddMeetingForm();

  @override
  State<_AddMeetingForm> createState() => _AddMeetingFormState();
}

class _AddMeetingFormState extends State<_AddMeetingForm> {
  static const _types = {
    'client_office': 'Physical Visit',
    'online': 'Online Meeting',
    'company_office': 'Company Office',
    'phone': 'Phone Call',
  };
  static const _statuses = {
    'scheduled': 'Scheduled',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
  };

  final _form = GlobalKey<FormState>();
  final _client = TextEditingController();
  final _where = TextEditingController();
  final _agenda = TextEditingController();
  final _notes = TextEditingController();

  Map<String, dynamic>? _lead;
  DateTime _date = DateTime.now();
  TimeOfDay _start = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay? _end = const TimeOfDay(hour: 11, minute: 0);
  String _type = 'client_office';
  String _status = 'scheduled';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_client, _where, _agenda, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<bool> _confirmConflict(
      DateTime start, DateTime end, String uid) async {
    try {
      final dayStart = DateTime(start.year, start.month, start.day);
      final rows = await Supabase.instance.client
          .from('meetings')
          .select('title,scheduled_start,scheduled_end')
          .eq('agent_id', uid)
          .inFilter('status', ['scheduled', 'rescheduled'])
          .gte('scheduled_start', dayStart.toUtc().toIso8601String())
          .lt('scheduled_start', end.toUtc().toIso8601String());
      final clashes = <String>[];
      for (final r in rows as List) {
        final m = Map<String, dynamic>.from(r as Map);
        final s = DateTime.parse(m['scheduled_start'].toString()).toLocal();
        final e = m['scheduled_end'] == null
            ? s.add(const Duration(hours: 1))
            : DateTime.parse(m['scheduled_end'].toString()).toLocal();
        if (s.isBefore(end) && e.isAfter(start)) {
          clashes.add(m['title'].toString());
        }
      }
      if (clashes.isEmpty || !mounted) return true;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Meeting time clash'),
          content: Text(
              'You already have a meeting at this time:\n\n${clashes.join('\n')}\n\nSave anyway?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save anyway')),
          ],
        ),
      );
      return go == true;
    } catch (_) {
      return true; // The check is a helper, do not block saving.
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    final start = combine(_date, _start);
    final end = _end == null ? null : combine(_date, _end!);
    if (end != null && !end.isAfter(start)) {
      setState(() => _error = 'End time must be after the start time.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      if (_status == 'scheduled' &&
          !await _confirmConflict(
              start, end ?? start.add(const Duration(hours: 1)), uid)) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      final name = _client.text.trim();
      final agenda = _agenda.text.trim();
      final notes = _notes.text.trim();
      final where = _where.text.trim();
      final isLink = where.startsWith('http');
      final row = await db
          .from('meetings')
          .insert({
        'lead_id': _lead?['id'],
        'title': agenda.isEmpty ? 'Meeting with $name' : '$name: $agenda',
        'meeting_type': _type,
        'status': 'scheduled',
        'scheduled_start': start.toUtc().toIso8601String(),
        'scheduled_end': end?.toUtc().toIso8601String(),
        'location': isLink || where.isEmpty ? null : where,
        'meeting_link': isLink ? where : null,
        'agent_id': uid,
        'created_by': uid,
        'outcome_notes': notes.isEmpty ? null : notes,
      })
          .select('id')
          .single();
      if (_status != 'scheduled') {
        await db
            .from('meetings')
            .update({'status': _status}).eq('id', row['id'] as String);
      }
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: FormShell(
        title: 'Add Meeting',
        saving: _saving,
        error: _error,
        onSave: _save,
        children: [
          twoCols(
            labeled(
              context,
              'Client / lead name *',
              LeadPicker(
                controller: _client,
                hint: 'Type a name, pick a lead',
                onPicked: (l) => setState(() => _lead = l),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Client name is required'
                    : null,
              ),
            ),
            labeled(context, 'Date *',
                DateBox(value: _date, onChanged: (d) {
                  if (d != null) setState(() => _date = d);
                })),
          ),
          twoCols(
            labeled(context, 'Start time *',
                TimeBox(value: _start, onChanged: (t) => setState(() => _start = t))),
            labeled(
              context,
              'End time',
              TimeBox(value: _end, onChanged: (t) => setState(() => _end = t)),
            ),
          ),
          twoCols(
            labeled(
                context,
                'Meeting type',
                FDrop<String>(
                    value: _type,
                    items: _types,
                    onChanged: (v) => setState(() => _type = v))),
            labeled(context, 'Location / meeting link',
                FText(controller: _where, hint: 'Address or https:// link')),
          ),
          labeled(
              context,
              'Status',
              FDrop<String>(
                  value: _status,
                  items: _statuses,
                  onChanged: (v) => setState(() => _status = v))),
          labeled(context, 'Agenda', FText(controller: _agenda, lines: 3)),
          labeled(context, 'Discussion notes / outcome',
              FText(controller: _notes, lines: 3),
              last: true),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}