import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../providers/agent_profile_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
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
          const SnackBar(content: Text('Profile updated successfully'), backgroundColor: AppColors.success),
        );
        ref.invalidate(agentProfileProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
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
                  // Page Header
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ACCOUNT & PERSONAL DETAILS',
                                style: TextStyle(fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: theme.hintColor)),
                            const SizedBox(height: 4),
                            Text('My Profile',
                                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                            Text('Manage your personal information, work details and account preferences.',
                                style: TextStyle(color: theme.hintColor)),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: _loading ? null : _save,
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                        child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Changes'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Hero Banner
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Color(0xFF092D2A), Color(0xFF126B5B)],
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 78, height: 78,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(23),
                            color: const Color(0xFF20BFA9),
                          ),
                          child: Text(
                            _name.text.isEmpty ? 'U' : _name.text.substring(0, 1).toUpperCase(),
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF092D2A)),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_name.text.isEmpty ? 'Sales Executive' : _name.text, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                              const SizedBox(height: 4),
                              Text('${data['designation'] ?? 'Sales Executive'} · Jaffar Sales CRM', style: const TextStyle(fontSize: 12, color: Color(0xFFC4E8DD))),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                children: [
                                  _Chip(text: 'Employee ID: ${data['employee_id'] ?? 'N/A'}'),
                                  const _Chip(text: '● Active Account'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Grid of Cards
                  LayoutBuilder(builder: (context, c) {
                    final wide = c.maxWidth >= 760;
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wide) Expanded(child: _buildPersonalCard()),
                            if (wide) const SizedBox(width: 16),
                            if (wide) Expanded(child: _buildJobCard(data)),
                          ],
                        ),
                        if (!wide) _buildPersonalCard(), if (!wide) const SizedBox(height: 16), if (!wide) _buildJobCard(data),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (wide) Expanded(child: _buildLocationCard()),
                            if (wide) const SizedBox(width: 16),
                            if (wide) Expanded(child: _buildSecurityCard()),
                          ],
                        ),
                        if (!wide) _buildLocationCard(), if (!wide) const SizedBox(height: 16), if (!wide) _buildSecurityCard(),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(String title, String subtitle, List<Widget> children) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                Text(subtitle, style: TextStyle(fontSize: 11, color: theme.hintColor)),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalCard() {
    return _buildCard('Personal Information', 'Editable by you', [
      _field('Full Name', _name, validator: (v) => v!.isEmpty ? 'Required' : null),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field('Mobile Number', _phone, type: TextInputType.phone)),
        const SizedBox(width: 12),
        Expanded(child: _field('WhatsApp Number', _whatsapp, type: TextInputType.phone)),
      ]),
      const SizedBox(height: 12),
      _field('Email Address', _email, enabled: false),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), child: const Text('Save Personal Details')),
      )
    ]);
  }

  Widget _buildJobCard(Map<String, dynamic> d) {
    return _buildCard('Job Information', '🔒 Admin managed', [
      Row(children: [
        Expanded(child: _field('Employee ID', TextEditingController(text: d['employee_id'] ?? ''), enabled: false)),
        const SizedBox(width: 12),
        Expanded(child: _field('Designation', TextEditingController(text: d['designation'] ?? ''), enabled: false)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _field('Department', TextEditingController(text: 'Sales'), enabled: false)),
        const SizedBox(width: 12),
        Expanded(child: _field('Joining Date', TextEditingController(text: d['joining_date'] ?? ''), enabled: false)),
      ]),
      const SizedBox(height: 12),
      _field('Reporting Manager', TextEditingController(text: 'Admin'), enabled: false),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFF0FAF6), borderRadius: BorderRadius.circular(10)),
        child: const Row(children: [
          Icon(Icons.lock_outline, size: 16, color: Color(0xFF42685D)),
          SizedBox(width: 8),
          Expanded(child: Text('Managed by administrator. Official employment details can only be updated by an authorized CRM administrator.', style: TextStyle(fontSize: 10, color: Color(0xFF42685D)))),
        ]),
      )
    ]);
  }

  Widget _buildLocationCard() {
    return _buildCard('Location & Contact', 'Editable by you', [
      Row(children: [
        Expanded(child: _field('Country', _country)),
        const SizedBox(width: 12),
        Expanded(child: _field('City', _city)),
      ]),
      const SizedBox(height: 12),
      _field('Complete Address', _address, lines: 2),
      const SizedBox(height: 16),
      Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), child: const Text('Save Location'))),
    ]);
  }

  Widget _buildSecurityCard() {
    return _buildCard('Account & Security', 'Secure your account', [
      const Text('Change your login password securely.', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 12),
      _field('Current Password', TextEditingController(), obscure: true),
      const SizedBox(height: 12),
      _field('New Password', TextEditingController(), obscure: true),
      const SizedBox(height: 12),
      _field('Confirm New Password', TextEditingController(), obscure: true),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password update requires backend authentication setup.')));
          },
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          child: const Text('Update Password'),
        ),
      ),
    ]);
  }

  Widget _field(String label, TextEditingController controller, {bool obscure = false, bool enabled = true, int lines = 1, TextInputType? type, String? Function(String?)? validator}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF526D65))),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          enabled: enabled,
          maxLines: lines,
          keyboardType: type,
          validator: validator,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            filled: true,
            fillColor: enabled ? const Color(0xFFFBFDFC) : const Color(0xFFF0F5F2),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFDFECE7))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFDFECE7))),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFDFECE7))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFF20BFA9))),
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
      child: Text(text, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}