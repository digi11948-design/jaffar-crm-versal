import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'form_kit.dart';

/// Opens the Add Follow-up popup. Returns true when a follow-up was saved.
Future<bool?> showAddFollowupForm(BuildContext context) => showDialog<bool>(
    context: context, builder: (_) => const _AddFollowupForm());

class _AddFollowupForm extends StatefulWidget {
  const _AddFollowupForm();

  @override
  State<_AddFollowupForm> createState() => _AddFollowupFormState();
}

class _AddFollowupFormState extends State<_AddFollowupForm> {
  static const _purposes = {
    'call': 'Call',
    'whatsapp': 'WhatsApp',
    'email': 'Email',
    'meeting': 'Meeting',
    'visit': 'Visit',
    'other': 'Other',
  };
  static const _statuses = {
    'pending': 'Pending',
    'completed': 'Completed',
  };

  final _form = GlobalKey<FormState>();
  final _client = TextEditingController();
  final _phone = TextEditingController();
  final _discussion = TextEditingController();

  Map<String, dynamic>? _lead;
  DateTime _date = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 11, minute: 0);
  DateTime? _next;
  String _purpose = 'call';
  String _status = 'pending';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_client, _phone, _discussion]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    final discussion = _discussion.text.trim();
    if (_status == 'completed' && discussion.isEmpty) {
      setState(() => _error =
      'Write the discussion / result before marking a follow-up Completed.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser!.id;
    try {
      final name = _client.text.trim();
      final phone = _phone.text.trim();
      // The table has no name or phone column, so for a client who is not
      // one of my leads they are written at the start of the note.
      final head = _lead == null
          ? 'Client: $name${phone.isEmpty ? '' : ' | Phone: $phone'}'
          : null;
      final notes = [if (head != null) head, if (discussion.isNotEmpty) discussion]
          .join('\n');

      Map<String, dynamic> row(DateTime due, String status) => {
        'lead_id': _lead?['id'],
        'assigned_to': uid,
        'created_by': uid,
        'follow_up_type': _purpose,
        'due_at': due.toUtc().toIso8601String(),
        'status': status,
        'notes': notes.isEmpty ? null : notes,
        if (status == 'completed') 'outcome_notes': discussion,
      };

      final due = combine(_date, _time);
      await db.from('follow_ups').insert(row(due, _status));
      if (_next != null) {
        await db
            .from('follow_ups')
            .insert(row(combine(_next!, _time), 'pending'));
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
        title: 'Add Follow-up',
        saving: _saving,
        error: _error,
        onSave: _save,
        children: [
          twoCols(
            labeled(
              context,
              'Client name *',
              LeadPicker(
                controller: _client,
                hint: 'Type a name, pick a lead',
                onPicked: (l) => setState(() {
                  _lead = l;
                  if (l != null && _phone.text.trim().isEmpty) {
                    _phone.text = (l['phone'] ?? '').toString();
                  }
                }),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Client name is required'
                    : null,
              ),
            ),
            labeled(context, 'Contact number',
                FText(controller: _phone, keyboard: TextInputType.phone)),
          ),
          twoCols(
            labeled(context, 'Follow-up date *',
                DateBox(value: _date, onChanged: (d) {
                  if (d != null) setState(() => _date = d);
                })),
            labeled(context, 'Time',
                TimeBox(value: _time, onChanged: (t) => setState(() => _time = t))),
          ),
          twoCols(
            labeled(
                context,
                'Purpose',
                FDrop<String>(
                    value: _purpose,
                    items: _purposes,
                    onChanged: (v) => setState(() => _purpose = v))),
            labeled(
                context,
                'Status',
                FDrop<String>(
                    value: _status,
                    items: _statuses,
                    onChanged: (v) => setState(() => _status = v))),
          ),
          labeled(context, 'Previous discussion / result',
              FText(controller: _discussion, lines: 3)),
          labeled(
            context,
            'Next follow-up date',
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: DateBox(
                    value: _next, onChanged: (d) => setState(() => _next = d)),
              ),
            ),
            last: true,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}