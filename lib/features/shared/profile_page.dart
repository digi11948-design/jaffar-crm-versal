import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';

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
          const SnackBar(content: Text('Profile updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Agent Branding Colors
    final primaryTeal = isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 50, color: AppColors.danger),
              const SizedBox(height: 12),
              const Text('Could not load profile', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center),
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
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header
            Text(
              'JAFFAR SALES CRM / WORKSPACE',
              style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: theme.hintColor),
            ),
            const SizedBox(height: 4),
            Text(
              'My Profile',
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'Manage your personal information and account preferences.',
              style: TextStyle(color: theme.hintColor),
            ),
            const SizedBox(height: 30),

            // Avatar & Upload Image Section (Bina bara banner ke)
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: primaryTeal.withValues(alpha: 0.15),
                        backgroundImage: _avatarUrl != null && _avatarUrl!.isNotEmpty
                            ? NetworkImage(_avatarUrl!)
                            : null,
                        child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                            ? Text(
                          _name.text.isNotEmpty ? _name.text[0].toUpperCase() : 'U',
                          style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: primaryTeal),
                        )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: primaryTeal,
                          child: Icon(Icons.camera_alt, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () {
                      // Yahan photo upload ka logic aayega (abhi ke liye snackbar)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Photo upload functionality coming soon!')),
                      );
                    },
                    icon: const Icon(Icons.upload, size: 16),
                    label: const Text('Upload Photo'),
                    style: TextButton.styleFrom(foregroundColor: primaryTeal),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Form Fields Card
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Personal Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                    const SizedBox(height: 24),

                    TextField(
                      controller: _name,
                      enableInteractiveSelection: true, // Copy fix
                      decoration: const InputDecoration(labelText: 'Full Name'),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _phone,
                      enableInteractiveSelection: true, // Copy fix
                      decoration: const InputDecoration(labelText: 'Phone Number'),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: _city,
                      enableInteractiveSelection: true, // Copy fix
                      decoration: const InputDecoration(labelText: 'City'),
                    ),
                    const SizedBox(height: 16),

                    // Email (Read-only for Agent)
                    TextField(
                      controller: TextEditingController(text: _email ?? ''),
                      enabled: false,
                      decoration: const InputDecoration(labelText: 'Email Address (Admin managed)'),
                    ),
                    const SizedBox(height: 24),

                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: primaryTeal),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}