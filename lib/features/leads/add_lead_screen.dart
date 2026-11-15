import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/constants/locations.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/picker_field.dart';
import '../../providers/lead_providers.dart';

/// Add lead form.
class AddLeadScreen extends ConsumerStatefulWidget {
  const AddLeadScreen({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<AddLeadScreen> createState() => _AddLeadScreenState();
}

class _SocialRow {
  _SocialRow([this.platform = 'Facebook']);
  String platform;
  final TextEditingController link = TextEditingController();
}

class _AddLeadScreenState extends ConsumerState<AddLeadScreen> {
  static const _platforms = [
    'Facebook',
    'Instagram',
    'LinkedIn',
    'TikTok',
    'X',
    'YouTube',
    'Other',
  ];

  static const _interest = {
    'hot': 'Very interested',
    'warm': 'Interested',
    'cold': 'Not sure',
  };

  static const _priorities = {
    'low': 'Low',
    'medium': 'Medium',
    'high': 'High',
    'urgent': 'Urgent',
  };

  final _form = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  final _address = TextEditingController();
  final _category = TextEditingController();
  final _notes = TextEditingController();
  final List<_SocialRow> _social = [_SocialRow()];

  String? _country = 'Pakistan';
  String? _city;
  String? _interestLevel;
  String _priority = 'medium';
  String _source = 'self_generated';
  String? _owner;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _business, _contact, _phone, _whatsapp, _email,
      _website, _address, _category, _notes,
    ]) {
      c.dispose();
    }
    for (final r in _social) {
      r.link.dispose();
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
      final v = r.link.text.trim();
      if (v.isEmpty) continue;
      final base = r.platform.toLowerCase();
      var key = base;
      var i = 2;
      while (out.containsKey(key)) {
        key = '${base}_$i';
        i++;
      }
      out[key] = v;
    }
    return out;
  }

  Future<bool> _confirmDuplicate(List<dynamic> dups) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppThemes.current.glassBg,
        title: Text('Possible duplicate', style: TextStyle(color: AppThemes.current.textMain)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A lead with the same phone or email already exists:', style: TextStyle(color: AppThemes.current.textMuted)),
              const SizedBox(height: 12),
              for (final d in dups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '${asMap(d)['lead_code']}  •  ${asMap(d)['business_name']}'
                          '  •  ${humanize(asMap(d)['status'].toString())}'
                          '  •  ${asMap(d)['owner_name'] ?? 'Unassigned'}',
                      style: TextStyle(color: AppThemes.current.textMain)),
                ),
              const SizedBox(height: 8),
              Text('Do you still want to save this lead?', style: TextStyle(color: AppThemes.current.textMuted)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: AppThemes.current.textMuted))),
          FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: AppThemes.current.tealHighlight,
                  foregroundColor: AppThemes.current.bgColor),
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
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = Supabase.instance.client;
    try {
      final dups = await db.rpc('find_duplicate_leads', params: {
        'p_phone': _n(_phone),
        'p_email': _n(_email),
        'p_whatsapp': _n(_whatsapp),
      });
      if (dups is List && dups.isNotEmpty) {
        final go = await _confirmDuplicate(dups);
        if (!go) {
          if (mounted) setState(() => _saving = false);
          return;
        }
      }

      final uid = db.auth.currentUser!.id;
      await db.from('leads').insert({
        'business_name': _business.text.trim(),
        'contact_person': _n(_contact),
        'phone': _n(_phone),
        'whatsapp': _n(_whatsapp),
        'email': _n(_email),
        'website': _n(_website),
        'social_links': _socialMap(),
        'country': _country,
        'city': _city,
        'location': _n(_address),
        'category': _n(_category),
        'notes': _n(_notes),
        'temperature': _interestLevel,
        'priority': _priority,
        'source': widget.canAssign ? 'manager_assigned' : _source,
        'owner_id': widget.canAssign ? _owner : uid,
        'created_by': uid,
        'approval_status': widget.canAssign ? 'approved' : 'pending',
      });
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDec({String? label, String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: AppThemes.current.textMuted),
      hintStyle: TextStyle(color: AppThemes.current.textMuted.withValues(alpha: 0.5)),
      prefixIcon: icon == null ? null : Icon(icon, color: AppThemes.current.textMuted),
      filled: true,
      fillColor: AppThemes.current.bgColor.withValues(alpha: 0.5),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppThemes.current.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: AppThemes.current.tealHighlight),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {IconData? icon,
        TextInputType? type,
        int lines = 1,
        String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        maxLines: lines,
        enabled: !_saving,
        validator: validator,
        style: TextStyle(color: AppThemes.current.textMain),
        decoration: _inputDec(label: label, icon: icon),
      ),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 10),
    child: Text(t,
        style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppThemes.current.tealHighlight)),
  );

  Widget _socialSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _social.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<String>(
                    initialValue: _social[i].platform,
                    isExpanded: true,
                    dropdownColor: AppThemes.current.glassBg,
                    style: TextStyle(color: AppThemes.current.textMain),
                    decoration: _inputDec(label: 'Platform'),
                    items: [
                      for (final p in _platforms)
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setState(
                            () => _social[i].platform = v ?? _social[i].platform),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _social[i].link,
                    keyboardType: TextInputType.url,
                    enabled: !_saving,
                    style: TextStyle(color: AppThemes.current.textMain),
                    decoration: _inputDec(label: 'Link', hint: 'https://'),
                  ),
                ),
                if (_social.length > 1)
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                      _social[i].link.dispose();
                      _social.removeAt(i);
                    }),
                    icon: Icon(Icons.close, color: AppThemes.current.textMuted),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _saving ? null : () => setState(() => _social.add(_SocialRow())),
            icon: Icon(Icons.add, color: AppThemes.current.tealHighlight),
            label: Text('Add another link', style: TextStyle(color: AppThemes.current.tealHighlight)),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final agents = ref.watch(agentsProvider);
    return Scaffold(
      backgroundColor: AppThemes.current.bgColor, // Background Fix
      appBar: AppBar(
        backgroundColor: AppThemes.current.glassBg, // AppBar Fix
        iconTheme: IconThemeData(color: AppThemes.current.textMain),
        title: Text('Add lead', style: TextStyle(color: AppThemes.current.textMain)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _section('Business'),
                _field(_business, 'Business name *',
                    icon: Icons.business_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Business name is required'
                        : null),
                _field(_contact, 'Contact person', icon: Icons.person_outline),
                _field(_category, 'Business category', icon: Icons.category_outlined),

                _section('Contact'),
                _field(_phone, 'Phone', icon: Icons.phone_outlined, type: TextInputType.phone),
                _field(_whatsapp, 'WhatsApp', icon: Icons.chat_outlined, type: TextInputType.phone),
                _field(_email, 'Email',
                    icon: Icons.mail_outline,
                    type: TextInputType.emailAddress,
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return null;
                      return t.contains('@') && t.contains('.')
                          ? null
                          : 'Enter a valid email';
                    }),
                _field(_website, 'Website', icon: Icons.language, type: TextInputType.url),

                _section('Social links'),
                _socialSection(),

                _section('Location'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: PickerField(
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
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: PickerField(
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
                _field(_address, 'House, street, area', icon: Icons.place_outlined, lines: 2),

                _section('Lead details'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<String?>(
                    initialValue: _interestLevel,
                    dropdownColor: AppThemes.current.glassBg,
                    style: TextStyle(color: AppThemes.current.textMain),
                    decoration: _inputDec(label: 'Interest level', icon: Icons.favorite_border),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Not set')),
                      for (final e in _interest.entries)
                        DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: _saving ? null : (v) => setState(() => _interestLevel = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: DropdownButtonFormField<String>(
                    initialValue: _priority,
                    dropdownColor: AppThemes.current.glassBg,
                    style: TextStyle(color: AppThemes.current.textMain),
                    decoration: _inputDec(label: 'Priority', icon: Icons.flag_outlined),
                    items: [
                      for (final e in _priorities.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: _saving ? null : (v) => setState(() => _priority = v ?? _priority),
                  ),
                ),
                if (!widget.canAssign)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      initialValue: _source,
                      dropdownColor: AppThemes.current.glassBg,
                      style: TextStyle(color: AppThemes.current.textMain),
                      decoration: _inputDec(label: 'Lead source', icon: Icons.alt_route),
                      items: const [
                        DropdownMenuItem(value: 'self_generated', child: Text('Self generated')),
                        DropdownMenuItem(value: 'walking', child: Text('Walking lead')),
                      ],
                      onChanged: _saving ? null : (v) => setState(() => _source = v ?? _source),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: agents.when(
                      loading: () => LinearProgressIndicator(color: AppThemes.current.tealHighlight),
                      error: (e, _) => Text('Could not load agents: $e', style: TextStyle(color: AppThemes.current.dangerColorAccent)),
                      data: (list) => DropdownButtonFormField<String?>(
                        initialValue: _owner,
                        dropdownColor: AppThemes.current.glassBg,
                        style: TextStyle(color: AppThemes.current.textMain),
                        decoration: _inputDec(label: 'Assign to Sales Agent (optional)', icon: Icons.assignment_ind_outlined),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('Leave unassigned')),
                          for (final a in list)
                            DropdownMenuItem<String?>(
                                value: a['id'] as String,
                                child: Text(a['full_name'].toString())),
                        ],
                        onChanged: _saving ? null : (v) => setState(() => _owner = v),
                      ),
                    ),
                  ),
                _field(_notes, 'Notes', icon: Icons.notes, lines: 3),

                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppThemes.current.dangerColorAccent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppThemes.current.dangerColorAccent),
                    ),
                    child: Text(_error!,
                        style: TextStyle(color: AppThemes.current.dangerColorAccent)),
                  ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppThemes.current.tealHighlight,
                    foregroundColor: AppThemes.current.bgColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _saving
                      ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: AppThemes.current.bgColor),
                  )
                      : const Text('Save lead', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}