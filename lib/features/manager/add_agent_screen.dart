import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart'; // Theme Import

class AddAgentScreen extends StatefulWidget {
  const AddAgentScreen({super.key});

  @override
  State<AddAgentScreen> createState() => _AddAgentScreenState();
}

class _AddAgentScreenState extends State<AddAgentScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _designationController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _canChangePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _designationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAgent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // 1. Sabse pehle Manager ka current session save karein
    final currentSession = Supabase.instance.client.auth.currentSession;

    try {
      final authRes = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {
          'full_name': _nameController.text.trim(),
          'designation': _designationController.text.trim(),
          'can_change_password': _canChangePassword,
        },
      );

      // Check karein ke email pehle se registered hai ya nahi
      if (authRes.user != null && authRes.user!.identities != null && authRes.user!.identities!.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('Yeh email pehle se registered hai!'), backgroundColor: AppThemes.current.dangerColorAccent),
          );
        }
        // Agar email pehle se hai, toh manager ka session wapas restore karein
        if (currentSession != null) {
          await Supabase.instance.client.auth.setSession(currentSession.refreshToken!);
        }
        return;
      }

      if (authRes.user != null) {
        // Profiles table mein entry karein
        await Supabase.instance.client.from('profiles').insert({
          'id': authRes.user!.id,
          'full_name': _nameController.text.trim(),
          'role': 'sales_agent',
          'designation': _designationController.text.trim(),
          'email': _emailController.text.trim(),
          'status': 'active',
          'created_at': DateTime.now().toIso8601String(),
        });

        // 2. Account ban jane ke baad Manager ka session WAPAS RESTORE karein
        if (currentSession != null) {
          await Supabase.instance.client.auth.setSession(currentSession.refreshToken!);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('Agent Account Successfully Created!'), backgroundColor: AppThemes.current.tealHighlight),
          );
          Navigator.pop(context, true); // Wapas my team page par bhej dein
        }
      }
    } on AuthApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.code == 'user_already_exists' ? 'Yeh email pehle se registered hai!' : 'Auth Error: ${e.message}'),
              backgroundColor: AppThemes.current.dangerColorAccent
          ),
        );
      }
      // Error aane par bhi session restore karein
      if (currentSession != null) {
        await Supabase.instance.client.auth.setSession(currentSession.refreshToken!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: AppThemes.current.dangerColorAccent),
        );
      }
      // Error aane par bhi session restore karein
      if (currentSession != null) {
        await Supabase.instance.client.auth.setSession(currentSession.refreshToken!);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemes.current.bgColor,
      appBar: AppBar(
        backgroundColor: AppThemes.current.bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: AppThemes.current.tealHighlight),
        title: Text('Add New Agent', style: TextStyle(color: AppThemes.current.textMain)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Agent Details', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppThemes.current.textMain)),
                  const SizedBox(height: 4),
                  Text('Create a new account for your sales agent.', style: TextStyle(color: AppThemes.current.textMuted)),
                  const SizedBox(height: 24),

                  // Account Type Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppThemes.current.tealHighlight.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppThemes.current.tealHighlight.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.verified_user, color: AppThemes.current.tealHighlight, size: 20),
                        const SizedBox(width: 8),
                        Text('Account Type: Sales Agent', style: TextStyle(color: AppThemes.current.tealHighlight, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildTextField('Full Name', _nameController, Icons.person),
                  const SizedBox(height: 16),
                  _buildTextField('Designation', _designationController, Icons.work),
                  const SizedBox(height: 16),
                  _buildTextField('Email Address', _emailController, Icons.email, isEmail: true),
                  const SizedBox(height: 16),
                  _buildTextField('Password', _passwordController, Icons.lock, isPassword: true),
                  const SizedBox(height: 16),

                  CheckboxListTile(
                    title: Text('Allow agent to change password on first login', style: TextStyle(color: AppThemes.current.textMuted, fontSize: 13)),
                    value: _canChangePassword,
                    onChanged: (val) => setState(() => _canChangePassword = val ?? true),
                    activeColor: AppThemes.current.tealHighlight,
                    checkColor: AppThemes.current.bgColor,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _createAgent,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppThemes.current.tealHighlight,
                        foregroundColor: AppThemes.current.bgColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isLoading
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: AppThemes.current.bgColor, strokeWidth: 2))
                          : const Text('Create Agent Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {bool isPassword = false, bool isEmail = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: AppThemes.current.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(color: AppThemes.current.textMain),
          keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
          validator: (val) {
            if (val == null || val.trim().isEmpty) return 'Yeh field khali nahi ho sakti';
            if (isEmail && !val.contains('@')) return 'Sahi email address likhein';
            if (isPassword && val.length < 6) return 'Password kam az kam 6 characters ka ho';
            return null;
          },
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppThemes.current.tealHighlight, size: 18),
            filled: true,
            fillColor: AppThemes.current.glassBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.tealHighlight)),
          ),
        ),
      ],
    );
  }
}