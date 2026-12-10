import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../providers/auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with TickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _hide = true;
  bool _loading = false;
  String? _error;

  late AnimationController _torusController;
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _torusController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
    _floatController = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    _torusController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() { _loading = true; _error = null; });

    try {
      await ref.read(authRepositoryProvider).signIn(_email.text, _password.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = _friendly(e));
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not sign in. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) return 'Wrong email or password.';
    if (m.contains('not confirmed')) return 'Email is not confirmed yet. Ask Admin.';
    return e.message;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 950;

    final theme = AppThemes.current;
    final bgColor = theme.bgColor;
    final primaryColor = theme.tealHighlight;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [bgColor, theme.surfaceSubtle],
                ),
              ),
            ),
          ),
          Positioned(
            top: -100, left: -100,
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) => Transform.translate(
                offset: Offset(30 * _floatController.value, 20 * _floatController.value),
                child: Container(
                  width: 500, height: 500,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      theme.goldLight.withValues(alpha: 0.15),
                      Colors.transparent
                    ], stops: const [0.0, 0.7]),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100, right: -100,
            child: AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) => Transform.translate(
                offset: Offset(-20 * _floatController.value, -30 * _floatController.value),
                child: Container(
                  width: 450, height: 450,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      primaryColor.withValues(alpha: 0.15),
                      Colors.transparent
                    ], stops: const [0.0, 0.7]),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _torusController,
                builder: (context, child) {
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateX(_torusController.value * math.pi)
                      ..rotateY(_torusController.value * math.pi * 2)
                      ..rotateZ(_torusController.value * math.pi * 0.5),
                    child: Center(
                      child: Container(
                        width: 350, height: 350,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: primaryColor.withValues(alpha: 0.1), width: 1.5),
                          boxShadow: [BoxShadow(color: primaryColor.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 5)],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                if (isWide)
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 60, right: 40),
                      child: _buildLeftSide(theme),
                    ),
                  ),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(30),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: _buildCyberLoginCard(theme),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftSide(ThemeModel theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: theme.tealHighlight.withValues(alpha: 0.1),
            border: Border.all(color: theme.tealHighlight.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, color: theme.goldLight, size: 16),
              const SizedBox(width: 8),
              Text('JAFFAR CRM :: ENTERPRISE NODE',
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.tealHighlight, letterSpacing: 1.0)),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Text('Next-Gen', style: theme.textTheme.displayLarge?.copyWith(fontSize: 52, height: 1.1)),
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(colors: [theme.tealHighlight, theme.goldLight]).createShader(bounds),
          child: Text('Automation', style: theme.textTheme.displayLarge?.copyWith(fontSize: 52, height: 1.1)),
        ),
        Text('Engine', style: theme.textTheme.displayLarge?.copyWith(fontSize: 52, height: 1.1)),
        const SizedBox(height: 20),
        Text('Power your global organization with AI-assisted lead management, instant pipeline intelligence, and encrypted cloud synchronization.', style: theme.textTheme.bodyLarge),
        const SizedBox(height: 40),
        Row(
          children: [
            _cyberStatBox(theme, '99.9%', 'UPTIME SLA', theme.tealHighlight),
            const SizedBox(width: 16),
            _cyberStatBox(theme, '10k+', 'ACTIVE TEAMS', theme.goldLight),
            const SizedBox(width: 16),
            _cyberStatBox(theme, '4.9★', 'USER SCORE', theme.tealHighlight),
          ],
        ),
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: theme.glassBg,
            border: Border.all(color: theme.borderColor),
            boxShadow: [BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.05), blurRadius: 20)],
          ),
          child: Row(
            children: [
              Container(
                width: 45, height: 45,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: theme.tealHighlight.withValues(alpha: 0.2)),
                child: Icon(Icons.hub_outlined, color: theme.tealHighlight, size: 24),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Quantum Pipeline Active', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text('Synchronized with Jaffar Cloud', style: theme.textTheme.bodySmall),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: theme.successColor.withValues(alpha: 0.1),
                  border: Border.all(color: theme.successColor.withValues(alpha: 0.4)),
                ),
                child: Text('ONLINE', style: theme.textTheme.labelSmall?.copyWith(color: theme.successColor, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cyberStatBox(ThemeModel theme, String value, String label, Color accentColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: theme.glassBg,
          border: Border.all(color: theme.borderColor),
          boxShadow: [BoxShadow(color: accentColor.withValues(alpha: 0.05), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(label, style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }

  Widget _buildCyberLoginCard(ThemeModel theme) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: theme.glassBg,
        border: Border.all(color: theme.borderColor),
        boxShadow: [
          BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.1), blurRadius: 35),
          BoxShadow(color: Colors.black.withValues(alpha: theme.isDark ? 0.3 : 0.05), blurRadius: 25, offset: const Offset(0, 15)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cyber Portal', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 4),
                        Text('AUTHENTICATE CREDENTIALS', style: theme.textTheme.labelSmall?.copyWith(color: theme.tealHighlight, letterSpacing: 1.2)),
                      ],
                    ),
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(colors: [theme.tealHighlight, theme.goldLight]),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: theme.bgColor),
                        child: Center(child: Text('J', style: theme.textTheme.titleLarge?.copyWith(color: theme.goldLight, fontWeight: FontWeight.w900))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Divider(color: theme.borderColor, height: 1),
                const SizedBox(height: 30),
                _buildCyberFieldLabel(theme, 'SYSTEM ID / EMAIL'),
                const SizedBox(height: 8),
                _buildCyberField(
                  theme: theme,
                  controller: _email,
                  hint: 'admin@jaffarcrm.com',
                  icon: Icons.person_outline,
                  type: TextInputType.emailAddress,
                  action: TextInputAction.next,
                  onSubmitted: (_) => _passwordFocus.requestFocus(),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return 'Enter your email';
                    if (!t.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                _buildCyberFieldLabel(theme, 'SECURITY KEY'),
                const SizedBox(height: 8),
                _buildCyberField(
                  theme: theme,
                  controller: _password,
                  focusNode: _passwordFocus,
                  hint: '••••••••••••',
                  icon: Icons.key_outlined,
                  obscure: _hide,
                  action: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                  suffix: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: theme.textMuted, size: 20),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                const SizedBox(height: 30),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.dangerColorAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.dangerColorAccent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: theme.dangerColorAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.dangerColorAccent))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                      backgroundColor: Colors.transparent,
                    ).copyWith(backgroundColor: WidgetStateProperty.all(Colors.transparent)),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [theme.tealHighlight, theme.tealHighlight.withValues(alpha: 0.8)]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        child: _loading
                            ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: theme.textMain, strokeWidth: 3))
                            : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 22),
                            const SizedBox(width: 8),
                            Text('INITIALIZE SESSION', style: theme.textTheme.titleMedium?.copyWith(color: Colors.white, letterSpacing: 1.2)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Divider(color: theme.borderColor, height: 1),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Need access credentials?', style: theme.textTheme.bodySmall),
                    TextButton(
                      onPressed: () => setState(() => _error = 'Contact administrator at admin@jaffar.com'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: Text('Request Access', style: theme.textTheme.bodySmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCyberFieldLabel(ThemeModel theme, String text) {
    return Text(text, style: theme.textTheme.labelSmall?.copyWith(color: theme.tealHighlight, letterSpacing: 1.0));
  }

  Widget _buildCyberField({
    required ThemeModel theme,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType? type,
    TextInputAction? action,
    ValueChanged<String>? onSubmitted,
    String? Function(String?)? validator,
    Widget? suffix,
    FocusNode? focusNode,
  }) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: theme.surfaceSubtle,
        border: Border.all(color: theme.borderColor),
        boxShadow: [BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(icon, color: theme.tealHighlight, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: controller,
              focusNode: focusNode,
              obscureText: obscure,
              keyboardType: type,
              textInputAction: action,
              onFieldSubmitted: onSubmitted,
              validator: validator,
              style: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted.withValues(alpha: 0.7)),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          ?suffix,
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}