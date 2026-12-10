import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../providers/theme_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();

  bool _isLoading = true;
  bool _saving = false;
  String? _errorMessage;
  String? _email;
  String? _role;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    try {
      final db = Supabase.instance.client;
      final uid = db.auth.currentUser!.id;

      final p = await db
          .from('profiles')
          .select('full_name, phone, city, email, role, avatar_url')
          .eq('id', uid)
          .maybeSingle();

      if (mounted) {
        setState(() {
          if (p != null) {
            _name.text = p['full_name'] ?? '';
            _phone.text = p['phone'] ?? '';
            _city.text = p['city'] ?? '';
            _email = p['email'];
            _role = p['role'];
            _avatarUrl = p['avatar_url'];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final db = Supabase.instance.client;
      final uid = db.auth.currentUser!.id;
      await db.from('profiles').update({
        'full_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
      }).eq('id', uid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile updated successfully'),
            backgroundColor: AppThemes.current.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppThemes.current.dangerColor),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _cap(String? s) {
    if (s == null || s.isEmpty) return 'Agent';
    final t = s.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }

  // ---------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: theme.bgColor,
        body: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: theme.bgColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 50, color: theme.dangerColor),
                const SizedBox(height: 12),
                Text('Could not load profile', style: tt.titleLarge),
                const SizedBox(height: 8),
                Text(_errorMessage!, textAlign: TextAlign.center, style: tt.bodyMedium?.copyWith(color: theme.textMuted)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    _loadProfile();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(theme),
                const SizedBox(height: 24),
                AppPanel(
                  title: 'Personal Information',
                  headerIcon: Icons.person_outline,
                  headerGradient: theme.purpleGrad,
                  child: _buildForm(theme),
                ),
                const SizedBox(height: 24),
                AppPanel(
                  title: 'Account',
                  headerIcon: Icons.lock_outline,
                  headerGradient: theme.greenGrad,
                  child: _buildAccount(theme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HEADER (gradient banner with avatar)
  // ---------------------------------------------------------------------
  Widget _buildHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    final hasAvatar = _avatarUrl != null && _avatarUrl!.isNotEmpty;
    final displayName = _name.text.trim().isNotEmpty ? _name.text.trim() : 'My Profile';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: theme.blueGrad.colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                backgroundImage: hasAvatar ? NetworkImage(_avatarUrl!) : null,
                child: !hasAvatar
                    ? Text(
                  _name.text.isNotEmpty ? _name.text[0].toUpperCase() : 'U',
                  style: tt.headlineMedium?.copyWith(color: Colors.white),
                )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.camera_alt, size: 14, color: theme.blueGrad.colors.last),
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_cap(_role), style: tt.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Manage your personal information and account preferences.',
                  style: tt.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Photo upload functionality coming soon!')),
                    );
                  },
                  icon: const Icon(Icons.upload, size: 16),
                  label: const Text('Upload Photo'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // PERSONAL INFORMATION FORM
  // ---------------------------------------------------------------------
  Widget _buildForm(ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          enableInteractiveSelection: true,
          onChanged: (_) => setState(() {}), // banner mein naam/initial live update
          style: tt.bodyLarge,
          decoration: const InputDecoration(labelText: 'Full Name'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _phone,
          enableInteractiveSelection: true,
          keyboardType: TextInputType.phone,
          style: tt.bodyLarge,
          decoration: const InputDecoration(labelText: 'Phone Number'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _city,
          enableInteractiveSelection: true,
          style: tt.bodyLarge,
          decoration: const InputDecoration(labelText: 'City'),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : const Text('Save Changes'),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // ACCOUNT (read-only)
  // ---------------------------------------------------------------------
  Widget _buildAccount(ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Email Address (Admin managed)'),
          child: Text(_email ?? 'No email', style: tt.bodyLarge?.copyWith(color: theme.textMuted)),
        ),
        const SizedBox(height: 16),
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Role'),
          child: Text(_cap(_role), style: tt.bodyLarge?.copyWith(color: theme.textMuted)),
        ),
      ],
    );
  }
}