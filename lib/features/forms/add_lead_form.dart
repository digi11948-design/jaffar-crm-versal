import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/locations.dart';
import '../../core/widgets/picker_field.dart';
import 'form_kit.dart';

/// Opens the Add Lead popup. Returns true when a lead was saved.
Future<bool?> showAddLeadForm(BuildContext context) =>
    showDialog<bool>(context: context, builder: (_) => const _AddLeadForm());

class _SocialRow {
  _SocialRow(this.platform, {this.custom = false});
  String platform;
  final bool custom;
  final TextEditingController name = TextEditingController();
  final TextEditingController link = TextEditingController();

  String get key => (custom ? name.text : platform).trim().toLowerCase();

  void dispose() {
    name.dispose();
    link.dispose();
  }
}

class _AddLeadForm extends StatefulWidget {
  const _AddLeadForm();

  @override
  State<_AddLeadForm> createState() => _AddLeadFormState();
}

class _AddLeadFormState extends State<_AddLeadForm> {
  // Lead source -> (label, database source). The label is kept in source_detail.
  static const _sources = <String, String>{
    'Website': 'self_generated',
    'Referral': 'self_generated',
    'Social Media': 'self_generated',
    'Cold Call': 'self_generated',
    'Event': 'self_generated',
    'Walk-in': 'walking',
    'Other': 'self_generated',
  };
  static const _statuses = {
    'new': 'New Lead',
    'contacted': 'Contacted',
    'interested': 'Interested',
  };

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _budget = TextEditingController();
  final _notes = TextEditingController();
  final List<_SocialRow> _social = [
    for (final p in ['Facebook', 'Instagram', 'LinkedIn', 'Website', 'TikTok', 'YouTube'])
      _SocialRow(p),
  ];

  String? _country = 'Pakistan';
  String? _city;
  String _source = 'Website';
  String _service = kServiceChoices.first.label;
  String _status = 'new';
  DateTime? _nextFollowup;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _company, _email, _address, _budget, _notes]) {
      c.dispose();
    }
    for (final r in _social) {
      r.dispose();
    }
    super.dispose();
  }

  String? _n(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Map<String, String> _socialMap() {
    final out = <String, String>{};
    for (final r in _social) {
      final link = r.link.text.trim();
      final key = r.key;
      if (link.isEmpty || key.isEmpty) continue;
      var k = key;
      var i = 2;
      while (out.containsKey(k)) {
        k = '${key}_$i';
        i++;
      }
      out[k] = link;
    }
    return out;
  }

  Future<bool> _confirmDuplicate(List<dynamic> dups) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Possible duplicate'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('A lead with the same phone or email already exists:'),
              const SizedBox(height: 12),
              for (final d in dups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '${(d as Map)['lead_code']}  •  ${d['business_name']}  •  ${d['owner_name'] ?? 'Unassigned'}'),
                ),
              const SizedBox(height: 8),
              const Text('Do you still want to save this lead?'),
            ],
          ),
        ),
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
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    final budgetText = _budget.text.trim().replaceAll(',', '');
    final budget = budgetText.isEmpty ? null : num.tryParse(budgetText);
    if (budgetText.isNotEmpty && (budget == null || budget < 0)) {
      setState(() => _error = 'Budget must be a number.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = Supabase.instance.client;
    try {
      final dups = await db.rpc('find_duplicate_leads', params: {
        'p_phone': _n(_phone),
        'p_email': _n(_email),
        'p_whatsapp': null,
      });
      if (dups is List && dups.isNotEmpty) {
        if (!await _confirmDuplicate(dups)) {
          if (mounted) setState(() => _saving = false);
          return;
        }
      }

      final uid = db.auth.currentUser!.id;
      final person = _name.text.trim();
      final code =
          kServiceChoices.firstWhere((s) => s.label == _service).code;
      final row = await db
          .from('leads')
          .insert({
        'business_name': _n(_company) ?? person,
        'contact_person': person,
        'phone': _n(_phone),
        'email': _n(_email),
        'country': _country,
        'city': _city,
        'location': _n(_address),
        'source': _sources[_source] ?? 'self_generated',
        'source_detail': _source,
        'service_codes': code == null ? <String>[] : [code],
        'status': _status,
        'approval_status': 'pending',
        'budget_pkr': budget,
        'notes': _n(_notes),
        'social_links': _socialMap(),
        'owner_id': uid,
        'created_by': uid,
      })
          .select('id')
          .single();

      if (_nextFollowup != null) {
        final d = _nextFollowup!;
        await db.from('follow_ups').insert({
          'lead_id': row['id'],
          'assigned_to': uid,
          'created_by': uid,
          'follow_up_type': 'call',
          'due_at': DateTime(d.year, d.month, d.day, 11).toUtc().toIso8601String(),
          'status': 'pending',
          'notes': 'First follow-up (set while adding the lead)',
        });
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

  Widget _socialSection(BuildContext context) {
    return labeled(
      context,
      'Social links (platform and URL)',
      Column(children: [
        for (var i = 0; i < _social.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(
                width: 118,
                child: _social[i].custom
                    ? TextFormField(
                  controller: _social[i].name,
                  decoration: const InputDecoration(
                      isDense: true, hintText: 'Platform'),
                )
                    : InputDecorator(
                  decoration: const InputDecoration(isDense: true),
                  child: Text(_social[i].platform,
                      style: const TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _social[i].link,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                      isDense: true, hintText: 'https://profile-or-website-url'),
                ),
              ),
              if (_social[i].custom)
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() {
                    _social[i].dispose();
                    _social.removeAt(i);
                  }),
                ),
            ]),
          ),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () =>
                setState(() => _social.add(_SocialRow('', custom: true))),
            child: const Text('+ Add new platform'),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: FormShell(
        title: 'Add Lead',
        saving: _saving,
        error: _error,
        onSave: _save,
        children: [
          twoCols(
            labeled(
                context,
                'Client / contact name *',
                FText(
                    controller: _name,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Name is required'
                        : null)),
            labeled(
                context,
                'Phone *',
                FText(
                    controller: _phone,
                    keyboard: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Phone is required'
                        : null)),
          ),
          twoCols(
            labeled(context, 'Company', FText(controller: _company)),
            labeled(
                context,
                'Email',
                FText(
                    controller: _email,
                    keyboard: TextInputType.emailAddress,
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return null;
                      return t.contains('@') && t.contains('.')
                          ? null
                          : 'Enter a valid email';
                    })),
          ),
          twoCols(
            labeled(
              context,
              'Country',
              PickerField(
                label: 'Country',
                icon: Icons.public,
                value: _country,
                options: Locations.countries,
                allowManual: true,
                enabled: !_saving,
                onChanged: (v) => setState(() {
                  if (v != _country) _city = null;
                  _country = v;
                }),
              ),
            ),
            labeled(
              context,
              'City',
              PickerField(
                label: 'City',
                icon: Icons.location_city_outlined,
                value: _city,
                options: Locations.citiesOf(_country),
                allowManual: true,
                enabled: !_saving && _country != null,
                hint: _country == null ? 'Choose a country first' : 'Select',
                onChanged: (v) => setState(() => _city = v),
              ),
            ),
          ),
          labeled(context, 'Complete address', FText(controller: _address)),
          twoCols(
            labeled(
                context,
                'Lead source',
                FDrop<String>(
                    value: _source,
                    items: {for (final k in _sources.keys) k: k},
                    onChanged: (v) => setState(() => _source = v))),
            labeled(
                context,
                'Service required',
                FDrop<String>(
                    value: _service,
                    items: {for (final s in kServiceChoices) s.label: s.label},
                    onChanged: (v) => setState(() => _service = v))),
          ),
          twoCols(
            labeled(
                context,
                'Lead status',
                FDrop<String>(
                    value: _status,
                    items: _statuses,
                    onChanged: (v) => setState(() => _status = v))),
            labeled(
                context,
                'Budget (PKR)',
                FText(controller: _budget, keyboard: TextInputType.number)),
          ),
          labeled(
            context,
            'Next follow-up date',
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: DateBox(
                    value: _nextFollowup,
                    onChanged: (d) => setState(() => _nextFollowup = d)),
              ),
            ),
          ),
          labeled(context, 'Notes / requirements',
              FText(controller: _notes, lines: 3)),
          _socialSection(context),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}