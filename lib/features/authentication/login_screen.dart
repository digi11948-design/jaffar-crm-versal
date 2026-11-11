import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../providers/auth_providers.dart';

// --- Cybernetic Ring Colors ---
const _darkBg = Color(0xFF08090E);
const _neonCyan = Color(0xFF00F0FF);
const _cyberPurple = Color(0xFF7000FF);
const _textLight = Color(0xFFE2E8F0);
const _mutedText = Color(0xFF64748B);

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

  // Animation Controllers
  late AnimationController _torusController;
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    // 3D Torus Ring Rotation
    _torusController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
    // Floating Orbs Animation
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

    return Scaffold(
      backgroundColor: _darkBg,
      body: Stack(
        children: [
          // 1. Deep Background Gradients & Ambient Orbs
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF05060A), Color(0xFF0A0C14)],
                ),
              ),
            ),
          ),

          // Purple Glow Orb (Top Left)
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
                    gradient: RadialGradient(colors: [_cyberPurple.withValues(alpha: 0.25), Colors.transparent], stops: const [0.0, 0.7]),
                  ),
                ),
              ),
            ),
          ),

          // Gold/Cyan Glow Orb (Bottom Right)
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
                    gradient: RadialGradient(colors: [_neonCyan.withValues(alpha: 0.15), Colors.transparent], stops: const [0.0, 0.7]),
                  ),
                ),
              ),
            ),
          ),

          // 2. Animated 3D Cybernetic Torus Ring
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
                          border: Border.all(
                            color: _neonCyan.withValues(alpha: 0.1),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(color: _neonCyan.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 5),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 3. Main Content Layout
          SafeArea(
            child: Row(
              children: [
                // Left Side (Text & Stats)
                if (isWide)
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 60, right: 40),
                      child: _buildLeftSide(),
                    ),
                  ),

                // Right Side (Cyber Card)
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(30),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: _buildCyberLoginCard(),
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

  // --- Left Side (Hero & Stats) ---
  Widget _buildLeftSide() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Node Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF081524).withValues(alpha: 0.6),
            border: Border.all(color: _neonCyan.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, color: Color(0xFFFFB800), size: 16),
              const SizedBox(width: 8),
              Text('JAFFAR CRM 4.0 :: ENTERPRISE NODE',
                  style: TextStyle(color: _neonCyan.withValues(alpha: 0.8), fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.0)),
            ],
          ),
        ),
        const SizedBox(height: 30),

        // Hero Text
        const Text('Next-Gen', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, letterSpacing: -1.5)),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Color(0xFFE0F7FA), _neonCyan, _cyberPurple],
          ).createShader(bounds),
          child: const Text('Automation', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, letterSpacing: -1.5)),
        ),
        const Text('Engine', style: TextStyle(fontSize: 52, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1, letterSpacing: -1.5)),

        const SizedBox(height: 20),
        const Text(
          'Power your global organization with AI-assisted lead management, instant pipeline intelligence, and encrypted 3D cloud synchronization.',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 40),

        // Stat Counters
        Row(
          children: [
            _cyberStatBox('99.9%', 'UPTIME SLA', _neonCyan),
            const SizedBox(width: 16),
            _cyberStatBox('10k+', 'ACTIVE TEAMS', const Color(0xFFFFB800)),
            const SizedBox(width: 16),
            _cyberStatBox('4.9★', 'USER SCORE', _cyberPurple),
          ],
        ),
        const SizedBox(height: 40),

        // Live Metric Box
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFF0A0B14).withValues(alpha: 0.85),
            border: Border.all(color: _neonCyan.withValues(alpha: 0.3)),
            boxShadow: [BoxShadow(color: _neonCyan.withValues(alpha: 0.05), blurRadius: 20)],
          ),
          child: Row(
            children: [
              Container(
                width: 45, height: 45,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _neonCyan.withValues(alpha: 0.2),
                ),
                child: const Icon(Icons.hub_outlined, color: _neonCyan, size: 24),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Quantum Pipeline Active', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Synchronized with Jaffar Cloud', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: const Color(0xFF022C22).withValues(alpha: 0.8),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                ),
                child: const Text('ONLINE', style: TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cyberStatBox(String value, String label, Color accentColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF0A0B14).withValues(alpha: 0.85),
          border: Border.all(color: accentColor.withValues(alpha: 0.3)),
          // Left border accent
          boxShadow: [BoxShadow(color: accentColor.withValues(alpha: 0.05), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(color: _mutedText, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
          ],
        ),
      ),
    );
  }

  // --- Right Side (Cyber Login Card) ---
  Widget _buildCyberLoginCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFF0A0B14).withValues(alpha: 0.85),
        border: Border.all(color: const Color(0xFFFFB800).withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(color: const Color(0xFFFFB800).withValues(alpha: 0.15), blurRadius: 35),
          BoxShadow(color: const Color(0xFF000000).withValues(alpha: 0.6), blurRadius: 25, offset: const Offset(0, 15)),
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
                // Header with Logo
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cyber Portal', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                        SizedBox(height: 4),
                        Text('AUTHENTICATE CREDENTIALS', style: TextStyle(color: Color(0xFF00F0FF), fontSize: 10, fontWeight: FontWeight.w700, fontFamily: 'monospace', letterSpacing: 1.2)),
                      ],
                    ),
                    Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [_neonCyan, _cyberPurple]),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: const Color(0xFF05060A),
                        ),
                        child: const Center(child: Text('J', style: TextStyle(color: Color(0xFFFFB800), fontSize: 24, fontWeight: FontWeight.w900))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                const Divider(color: Color(0x3300F0FF), height: 1),
                const SizedBox(height: 30),

                // Email Input
                _buildCyberFieldLabel('SYSTEM ID / EMAIL'),
                const SizedBox(height: 8),
                _buildCyberField(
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

                // Password Input
                _buildCyberFieldLabel('SECURITY KEY'),
                const SizedBox(height: 8),
                _buildCyberField(
                  controller: _password,
                  focusNode: _passwordFocus,
                  hint: '••••••••••••',
                  icon: Icons.key_outlined,
                  obscure: _hide,
                  action: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                  suffix: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _mutedText, size: 20),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                const SizedBox(height: 30),

                // Error Message
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Submit Button (Cyber Neon)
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
                    ).copyWith(
                      // Gradient inside button
                      backgroundColor: WidgetStateProperty.all(Colors.transparent),
                    ),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [_neonCyan, _cyberPurple]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: _neonCyan.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        child: _loading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                            : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 22),
                            SizedBox(width: 8),
                            Text('INITIALIZE SESSION', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
                const Divider(color: Color(0x3300F0FF), height: 1),
                const SizedBox(height: 20),

                // Footer text
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Need access credentials?', style: TextStyle(color: _mutedText, fontSize: 12)),
                    TextButton(
                      onPressed: () => setState(() => _error = 'Contact administrator at admin@jaffar.com'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: const Text('Request Access', style: TextStyle(color: _neonCyan, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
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

  Widget _buildCyberFieldLabel(String text) {
    return Text(text, style: const TextStyle(color: Color(0xFF00F0FF), fontSize: 11, fontWeight: FontWeight.w700, fontFamily: 'monospace', letterSpacing: 1.0));
  }

  Widget _buildCyberField({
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
        color: const Color(0xFF080A14).withValues(alpha: 0.9),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: _neonCyan.withValues(alpha: 0.05), blurRadius: 10)],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(icon, color: _neonCyan, size: 20),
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
              style: const TextStyle(color: Colors.white, fontSize: 15, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: _mutedText.withValues(alpha: 0.7), fontSize: 14, fontFamily: 'monospace'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (suffix != null) suffix,
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}