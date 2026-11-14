import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_theme.dart'; // Theme import add kiya
import '../../core/helpers/format.dart';
import '../../providers/agent_profile_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  final _country = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();

  bool _loading = false;
  bool _initialized = false;

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _whatsapp.dispose();
    _email.dispose(); _country.dispose(); _city.dispose(); _address.dispose();
    super.dispose();
  }

  void _initData(Map<String, dynamic> d) {
    if (_initialized) return;
    _name.text = d['full_name'] ?? '';
    _phone.text = d['phone'] ?? '';
    _whatsapp.text = d['whatsapp'] ?? '';
    _email.text = d['email'] ?? '';
    _country.text = d['country'] ?? '';
    _city.text = d['city'] ?? '';
    _address.text = d['address'] ?? '';
    _initialized = true;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    try {
      final db = Supabase.instance.client;
      await db.from('profiles').update({
        'full_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'whatsapp': _whatsapp.text.trim(),
        'country': _country.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
      }).eq('id', db.auth.currentUser!.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully'), backgroundColor: Color(0xFF14B8A6)),
        );
        ref.invalidate(agentProfileProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(agentProfileProvider);
    final theme = Theme.of(context);
    final teal = AppThemes.current.tealHighlight;
    final bg = AppThemes.current.bgColor;
    final textMain = AppThemes.current.textMain;
    final textMuted = AppThemes.current.textMuted;
    final border = AppThemes.current.borderColor;
    final glass = AppThemes.current.glassBg;

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (data) {
        _initData(data);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('ACCOUNT & PERSONAL DETAILS',
                              style: TextStyle(fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: textMuted)),
                          const SizedBox(height: 4),
                          Text('My Profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: textMain)),
                          Text('Manage your personal information, work details and account preferences.',
                              style: TextStyle(color: textMuted)),
                        ]),
                      ),
                      FilledButton(
                        onPressed: _loading ? null : _save,
                        style: FilledButton.styleFrom(backgroundColor: teal, foregroundColor: bg, minimumSize: const Size(0, 44)),
                        child: _loading ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: bg)) : const Text('Save Changes'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Hero Banner
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.centerRight,
                        colors: [bg, teal.withValues(alpha: 0.8)],
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 78, height: 78, alignment: Alignment.center,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(23), color: teal),
                          child: Text(
                            _name.text.isEmpty ? 'U' : _name.text.substring(0, 1).toUpperCase(),
                            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: bg),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_name.text.isEmpty ? 'Sales Executive' : _name.text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 4),
                            Text('${data['designation'] ?? 'Sales Executive'} · Jaffar Sales CRM', style: const TextStyle(fontSize: 12, color: Color(0xFFC4E8DD))),
                            const SizedBox(height: 12),
                            Wrap(spacing: 8, children: [
                              _Chip(text: 'Employee ID: ${data['employee_id'] ?? 'N/A'}'),
                              const _Chip(text: '● Active Account'),
                            ]),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  LayoutBuilder(builder: (context, c) {
                    final wide = c.maxWidth >= 760;
                    return Column(children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (wide) Expanded(child: _buildPersonalCard(glass, textMain, textMuted, border, teal)),
                        if (wide) const SizedBox(width: 16),
                        if (wide) Expanded(child: _buildJobCard(data, glass, textMain, textMuted, border, teal)),
                      ]),
                      if (!wide) _buildPersonalCard(glass, textMain, textMuted, border, teal), if (!wide) const SizedBox(height: 16), if (!wide) _buildJobCard(data, glass, textMain, textMuted, border, teal),
                      const SizedBox(height: 16),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (wide) Expanded(child: _buildLocationCard(glass, textMain, textMuted, border, teal)),
                        if (wide) const SizedBox(width: 16),
                        if (wide) Expanded(child: _buildSecurityCard(glass, textMain, textMuted, border, teal)),
                      ]),
                      if (!wide) _buildLocationCard(glass, textMain, textMuted, border, teal), if (!wide) const SizedBox(height: 16), if (!wide) _buildSecurityCard(glass, textMain, textMuted, border, teal),
                    ]);
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(String title, String subtitle, List<Widget> children, Color glass, Color textMain, Color textMuted, Color border) {
    return Container(
      decoration: BoxDecoration(
        color: glass,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textMain)),
            Text(subtitle, style: TextStyle(fontSize: 11, color: textMuted)),
          ]),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildPersonalCard(Color glass, Color textMain, Color textMuted, Color border, Color teal) {
    return _buildCard('Personal Information', 'Editable by you', [
      _field('Full Name', _name, textMuted, border, teal, validator: (v) => v!.isEmpty ? 'Required' : null),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field('Mobile Number', _phone, textMuted, border, teal, type: TextInputType.phone)),
        const SizedBox(width: 12),
        Expanded(child: _field('WhatsApp Number', _whatsapp, textMuted, border, teal, type: TextInputType.phone)),
      ]),
      const SizedBox(height: 12),
      _field('Email Address', _email, textMuted, border, teal, enabled: false),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(backgroundColor: teal, foregroundColor: AppThemes.current.bgColor, minimumSize: const Size(0, 40)), child: const Text('Save Personal Details')),
      )
    ], glass, textMain, textMuted, border);
  }

  Widget _buildJobCard(Map<String, dynamic> d, Color glass, Color textMain, Color textMuted, Color border, Color teal) {
    return _buildCard('Job Information', '🔒 Admin managed', [
      Row(children: [
        Expanded(child: _field('Employee ID', TextEditingController(text: d['employee_id'] ?? ''), textMuted, border, teal, enabled: false)),
        const SizedBox(width: 12),
        Expanded(child: _field('Designation', TextEditingController(text: d['designation'] ?? ''), textMuted, border, teal, enabled: false)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field('Department', TextEditingController(text: 'Sales'), textMuted, border, teal, enabled: false)),
        const SizedBox(width: 12),
        Expanded(child: _field('Joining Date', TextEditingController(text: d['joining_date'] ?? ''), textMuted, border, teal, enabled: false)),
      ]),
      const SizedBox(height: 12),
      _field('Reporting Manager', TextEditingController(text: 'Admin'), textMuted, border, teal, enabled: false),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(Icons.lock_outline, size: 16, color: teal),
          const SizedBox(width: 8),
          Expanded(child: Text('Managed by administrator. Official employment details can only be updated by an authorized CRM administrator.', style: TextStyle(fontSize: 10, color: textMain))),
        ]),
      )
    ], glass, textMain, textMuted, border);
  }

  Widget _buildLocationCard(Color glass, Color textMain, Color textMuted, Color border, Color teal) {
    return _buildCard('Location & Contact', 'Editable by you', [
      Row(children: [
        Expanded(child: _field('Country', _country, textMuted, border, teal)),
        const SizedBox(width: 12),
        Expanded(child: _field('City', _city, textMuted, border, teal)),
      ]),
      const SizedBox(height: 12),
      _field('Complete Address', _address, textMuted, border, teal, lines: 2),
      const SizedBox(height: 16),
      Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(backgroundColor: teal, foregroundColor: AppThemes.current.bgColor, minimumSize: const Size(0, 40)), child: const Text('Save Location'))),
    ], glass, textMain, textMuted, border);
  }

  Widget _buildSecurityCard(Color glass, Color textMain, Color textMuted, Color border, Color teal) {
    return _buildCard('Account & Security', 'Secure your account', [
      Text('Change your login password securely.', style: TextStyle(fontSize: 12, color: textMain)),
      const SizedBox(height: 12),
      _field('Current Password', TextEditingController(), textMuted, border, teal, obscure: true),
      const SizedBox(height: 12),
      _field('New Password', TextEditingController(), textMuted, border, teal, obscure: true),
      const SizedBox(height: 12),
      _field('Confirm New Password', TextEditingController(), textMuted, border, teal, obscure: true),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password update requires backend authentication setup.')));
          },
          style: FilledButton.styleFrom(backgroundColor: teal, foregroundColor: AppThemes.current.bgColor, minimumSize: const Size(0, 40)),
          child: const Text('Update Password'),
        ),
      ),
    ], glass, textMain, textMuted, border);
  }

  Widget _field(String label, TextEditingController controller, Color textMuted, Color border, Color teal, {bool obscure = false, bool enabled = true, int lines = 1, TextInputType? type, String? Function(String?)? validator}) {
    final glass = AppThemes.current.glassBg;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textMuted)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          enabled: enabled,
          maxLines: lines,
          keyboardType: type,
          validator: validator,
          style: TextStyle(fontSize: 13, color: enabled ? AppThemes.current.textMain : textMuted),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            filled: true,
            fillColor: enabled ? glass : glass.withValues(alpha: 0.5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: border)),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: teal)),
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      // Yahan '' ki jagah text aur const hata diya hai
      child: Text(
        text,
        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}