import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/constants/locations.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/picker_field.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class AddLeadScreen extends ConsumerStatefulWidget {
  const AddLeadScreen({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<AddLeadScreen> createState() => _AddLeadScreenState();
}

class _SocialRow {
  _SocialRow() : platform = 'Facebook';
  String platform;
  final TextEditingController link = TextEditingController();
}

class _AddLeadScreenState extends ConsumerState<AddLeadScreen> {
  static const _platforms = ['Facebook', 'Instagram', 'LinkedIn', 'TikTok', 'X', 'YouTube', 'Other'];

  static const _interest = {'hot': 'Very interested', 'warm': 'Interested', 'cold': 'Not sure'};
  static const _priorities = {'low': 'Low', 'medium': 'Medium', 'high': 'High', 'urgent': 'Urgent'};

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
    for (final c in [_business, _contact, _phone, _whatsapp, _email, _website, _address, _category, _notes]) {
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
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.glassBg,
        title: Text('Possible duplicate', style: tt.titleLarge),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('A lead with the same phone or email already exists:', style: tt.bodyMedium),
              const SizedBox(height: 12),
              for (final d in dups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '${asMap(d)['lead_code']}  •  ${asMap(d)['business_name']}'
                          '  •  ${humanize(asMap(d)['status'].toString())}'
                          '  •  ${asMap(d)['owner_name'] ?? 'Unassigned'}',
                      style: tt.bodyMedium),
                ),
              const SizedBox(height: 8),
              Text('Do you still want to save this lead?', style: tt.bodyMedium),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save anyway')),
        ],
      ),
    );
    return go == true;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() { _saving = true; _error = null; });
    final db = Supabase.instance.client;
    try {
      final dups = await db.rpc('find_duplicate_leads', params: {
        'p_phone': _n(_phone), 'p_email': _n(_email), 'p_whatsapp': _n(_whatsapp),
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

  // ---------------------------------------------------------------- UI helpers

  Widget _buildHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: theme.blueGrad.colors.first.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add lead', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            widget.canAssign
                ? 'Create a new lead and optionally assign it to a sales agent'
                : 'Create a new lead - it will be sent for approval',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  Widget _field(
      TextEditingController c,
      String label, {
        IconData? icon,
        TextInputType? type,
        int lines = 1,
        String? Function(String?)? validator,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        maxLines: lines,
        enabled: !_saving,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
        ),
      ),
    );
  }

  Widget _socialSection(ThemeModel theme) {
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
                    dropdownColor: theme.glassBg,
                    decoration: const InputDecoration(labelText: 'Platform'),
                    items: [for (final p in _platforms) DropdownMenuItem(value: p, child: Text(p))],
                    onChanged: _saving ? null : (v) => setState(() => _social[i].platform = v ?? _social[i].platform),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _social[i].link,
                    keyboardType: TextInputType.url,
                    enabled: !_saving,
                    decoration: const InputDecoration(labelText: 'Link', hintText: 'https://'),
                  ),
                ),
                if (_social.length > 1)
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: _saving ? null : () => setState(() { _social[i].link.dispose(); _social.removeAt(i); }),
                    icon: Icon(Icons.close, color: theme.textMuted),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _saving ? null : () => setState(() => _social.add(_SocialRow())),
            icon: const Icon(Icons.add),
            label: const Text('Add another link'),
          ),
        ),
      ],
    );
  }

  Widget _businessPanel(ThemeModel theme) {
    return AppPanel(
      title: 'Business',
      headerIcon: Icons.business_outlined,
      headerGradient: theme.blueGrad,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _field(_business, 'Business name *',
                icon: Icons.business_outlined,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Business name is required' : null),
            _field(_contact, 'Contact person', icon: Icons.person_outline),
            _field(_category, 'Business category', icon: Icons.category_outlined),
          ],
        ),
      ),
    );
  }

  Widget _contactPanel(ThemeModel theme) {
    return AppPanel(
      title: 'Contact',
      headerIcon: Icons.contact_phone_outlined,
      headerGradient: theme.greenGrad,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _field(_phone, 'Phone', icon: Icons.phone_outlined, type: TextInputType.phone),
            _field(_whatsapp, 'WhatsApp', icon: Icons.chat_outlined, type: TextInputType.phone),
            _field(_email, 'Email', icon: Icons.mail_outline, type: TextInputType.emailAddress, validator: (v) {
              final t = v?.trim() ?? '';
              if (t.isEmpty) return null;
              return t.contains('@') && t.contains('.') ? null : 'Enter a valid email';
            }),
            _field(_website, 'Website', icon: Icons.language, type: TextInputType.url),
          ],
        ),
      ),
    );
  }

  Widget _socialPanel(ThemeModel theme) {
    return AppPanel(
      title: 'Social links',
      headerIcon: Icons.share_outlined,
      headerGradient: theme.purpleGrad,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _socialSection(theme),
      ),
    );
  }

  Widget _locationPanel(ThemeModel theme) {
    return AppPanel(
      title: 'Location',
      headerIcon: Icons.location_on_outlined,
      headerGradient: theme.orangeGrad,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: PickerField(
                label: 'Country',
                icon: Icons.public,
                value: _country,
                options: Locations.countries,
                allowManual: true,
                enabled: !_saving,
                onChanged: (v) => setState(() { if (v != _country) _city = null; _country = v; }),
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
          ],
        ),
      ),
    );
  }

  Widget _detailsPanel(ThemeModel theme, AsyncValue<dynamic> agents) {
    final tt = theme.textTheme;
    return AppPanel(
      title: 'Lead details',
      headerIcon: Icons.assignment_outlined,
      headerGradient: theme.blueGrad,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: DropdownButtonFormField<String?>(
                initialValue: _interestLevel,
                isExpanded: true,
                dropdownColor: theme.glassBg,
                decoration: const InputDecoration(
                  labelText: 'Interest level',
                  prefixIcon: Icon(Icons.favorite_border),
                ),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Not set')),
                  for (final e in _interest.entries) DropdownMenuItem<String?>(value: e.key, child: Text(e.value)),
                ],
                onChanged: _saving ? null : (v) => setState(() => _interestLevel = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: DropdownButtonFormField<String>(
                initialValue: _priority,
                isExpanded: true,
                dropdownColor: theme.glassBg,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                items: [for (final e in _priorities.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: _saving ? null : (v) => setState(() => _priority = v ?? _priority),
              ),
            ),
            if (!widget.canAssign)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<String>(
                  initialValue: _source,
                  isExpanded: true,
                  dropdownColor: theme.glassBg,
                  decoration: const InputDecoration(
                    labelText: 'Lead source',
                    prefixIcon: Icon(Icons.alt_route),
                  ),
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
                  loading: () => LinearProgressIndicator(color: theme.tealHighlight),
                  error: (e, _) => Text(
                    'Could not load agents: $e',
                    style: tt.bodyMedium?.copyWith(color: theme.dangerColor),
                  ),
                  data: (list) => DropdownButtonFormField<String?>(
                    initialValue: _owner,
                    isExpanded: true,
                    dropdownColor: theme.glassBg,
                    decoration: const InputDecoration(
                      labelText: 'Assign to Sales Agent (optional)',
                      prefixIcon: Icon(Icons.assignment_ind_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Leave unassigned')),
                      for (final a in list)
                        DropdownMenuItem<String?>(
                          value: a['id'] as String,
                          child: Text(a['full_name'].toString(), overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: _saving ? null : (v) => setState(() => _owner = v),
                  ),
                ),
              ),
            _field(_notes, 'Notes', icon: Icons.notes, lines: 3),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.dangerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.dangerColor.withValues(alpha: 0.3)),
      ),
      child: Text(_error!, style: tt.bodyMedium?.copyWith(color: theme.dangerColor)),
    );
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final agents = ref.watch(agentsProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      appBar: AppBar(
        backgroundColor: theme.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: theme.textMain),
        title: Text('Add lead', style: tt.titleLarge),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(theme),
                  const SizedBox(height: 24),
                  _businessPanel(theme),
                  const SizedBox(height: 20),
                  _contactPanel(theme),
                  const SizedBox(height: 20),
                  _socialPanel(theme),
                  const SizedBox(height: 20),
                  _locationPanel(theme),
                  const SizedBox(height: 20),
                  _detailsPanel(theme, agents),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    _errorBox(theme),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: _saving
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                        : const Text('Save lead', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}