import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../providers/theme_provider.dart';

class AddAgentScreen extends ConsumerStatefulWidget {
  const AddAgentScreen({super.key});

  @override
  ConsumerState<AddAgentScreen> createState() => _AddAgentScreenState();
}

class _AddAgentScreenState extends ConsumerState<AddAgentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _designationController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _canChangePassword = true;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _inlineError;

  @override
  void dispose() {
    _nameController.dispose();
    _designationController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createAgent() async {
    setState(() => _inlineError = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final supabase = Supabase.instance.client;
    final currentSession = supabase.auth.currentSession;

    try {
      final existing = await supabase
          .from('profiles')
          .select('id')
          .eq('email', _emailController.text.trim())
          .maybeSingle();

      if (existing != null) {
        setState(() => _inlineError = 'Yeh email pehle se registered hai!');
        setState(() => _isLoading = false);
        return;
      }

      final authRes = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {
          'full_name': _nameController.text.trim(),
          'designation': _designationController.text.trim(),
          'phone': _phoneController.text.trim(),
          'can_change_password': _canChangePassword,
        },
      );

      if (authRes.user == null) {
        setState(() => _inlineError = 'Account create nahi ho saka. Dobara koshish karein.');
        return;
      }

      await supabase.from('profiles').insert({
        'id': authRes.user!.id,
        'full_name': _nameController.text.trim(),
        'role': 'sales_agent',
        'designation': _designationController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'status': 'active',
        'can_change_password': _canChangePassword,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (currentSession != null && currentSession.refreshToken != null) {
        try {
          await supabase.auth.setSession(currentSession.refreshToken!);
        } catch (_) {}
      }

      if (mounted) {
        final theme = AppThemes.current;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Agent Account Successfully Created!',
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
            ),
            backgroundColor: theme.successColor,
          ),
        );
        Navigator.pop(context, true);
      }
    } on AuthApiException catch (e) {
      if (currentSession != null && currentSession.refreshToken != null) {
        try {
          await supabase.auth.setSession(currentSession.refreshToken!);
        } catch (_) {}
      }
      setState(() => _inlineError = e.code == 'user_already_exists'
          ? 'Yeh email pehle se registered hai!'
          : 'Auth Error: ${e.message}');
    } catch (e) {
      if (currentSession != null && currentSession.refreshToken != null) {
        try {
          await supabase.auth.setSession(currentSession.refreshToken!);
        } catch (_) {}
      }
      setState(() => _inlineError = 'Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.bgColor,
      appBar: AppBar(title: const Text('Add New Agent')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(theme, tt),
                  const SizedBox(height: 24),

                  if (_inlineError != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.dangerColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.dangerColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: theme.dangerColor, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_inlineError!, style: tt.bodyMedium?.copyWith(color: theme.dangerColor)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  AppPanel(
                    title: 'Personal Info',
                    headerIcon: Icons.person,
                    headerGradient: theme.blueGrad,
                    child: _pair(
                      _buildTextField('Full Name', _nameController, Icons.person, theme),
                      _buildTextField('Designation', _designationController, Icons.work, theme),
                    ),
                  ),
                  const SizedBox(height: 16),

                  AppPanel(
                    title: 'Contact',
                    headerIcon: Icons.contact_mail,
                    headerGradient: theme.greenGrad,
                    child: _pair(
                      _buildTextField('Email Address', _emailController, Icons.email, theme, isEmail: true),
                      _buildTextField('Phone Number', _phoneController, Icons.phone, theme, isPhone: true),
                    ),
                  ),
                  const SizedBox(height: 16),

                  AppPanel(
                    title: 'Security',
                    headerIcon: Icons.lock,
                    headerGradient: theme.purpleGrad,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _pair(
                          _buildTextField(
                            'Password',
                            _passwordController,
                            Icons.lock,
                            theme,
                            isPassword: true,
                            obscure: _obscurePassword,
                            onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          _buildTextField(
                            'Confirm Password',
                            _confirmPasswordController,
                            Icons.lock_outline,
                            theme,
                            isPassword: true,
                            obscure: _obscureConfirm,
                            onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            isConfirm: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          title: Text('Allow agent to change password on first login', style: tt.bodySmall),
                          value: _canChangePassword,
                          onChanged: (val) => setState(() => _canChangePassword = val ?? true),
                          activeColor: theme.tealHighlight,
                          checkColor: Colors.white,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isLoading ? null : _createAgent,
                      child: _isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                          : const Text('Create Agent Account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // HERO BANNER
  // ---------------------------------------------------------------
  Widget _buildHero(ThemeModel theme, TextTheme tt) {
    final grad = theme.blueGrad;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: grad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: grad.colors.first.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Agent Details', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            'Create a new account for your sales agent.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.verified_user, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Account Type: Sales Agent',
                  style: tt.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Wide screen par do fields side-by-side, chhoti par ek ke neeche ek.
  Widget _pair(Widget a, Widget b) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth > 560) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 16),
            Expanded(child: b),
          ],
        );
      }
      return Column(
        children: [a, const SizedBox(height: 16), b],
      );
    });
  }

  Widget _buildTextField(
      String label,
      TextEditingController controller,
      IconData icon,
      ThemeModel theme, {
        bool isPassword = false,
        bool isEmail = false,
        bool isPhone = false,
        bool isConfirm = false,
        bool obscure = false,
        VoidCallback? onToggle,
      }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: isEmail ? TextInputType.emailAddress : (isPhone ? TextInputType.phone : TextInputType.text),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return 'Yeh field khali nahi ho sakti';
        if (isEmail && !val.contains('@')) return 'Sahi email address likhein';
        if (isPhone && val.trim().length < 10) return 'Phone number kam az kam 10 digits ka ho';
        if (isPassword && val.length < 6) return 'Password kam az kam 6 characters ka ho';
        if (isConfirm && val != _passwordController.text) return 'Passwords match nahi kar rahe';
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: theme.tealHighlight, size: 18),
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: theme.textMuted, size: 18),
          onPressed: onToggle,
        )
            : null,
      ),
    );
  }
}