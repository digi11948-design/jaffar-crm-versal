import 'package:flutter/material.dart';

// Theme import (Path check kar lein)
import '../../app_theme.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  bool _isEditing = false;

  final _nameController = TextEditingController(text: 'Alfa Manager');
  final _emailController = TextEditingController(text: 'alfa@jaffarcrm.com');
  final _phoneController = TextEditingController(text: '+92 300 1234567');
  final _roleController = TextEditingController(text: 'Sales Manager');

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _roleController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('Profile updated successfully!'), backgroundColor: _tealHighlight),
    );
  }

  void _updatePassword() {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match!'), backgroundColor: Colors.redAccent),
      );
      return;
    }
    if (_newPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password cannot be empty!'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('Password updated successfully!'), backgroundColor: _tealHighlight),
    );
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildProfileLayout(),
            ],
          ),
        ),
      ),
    );
  }

  // --- HEADER ---
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _tealHighlight, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Manage your personal information and account settings.', style: TextStyle(color: _textMuted)),
            ],
          ),
          if (!_isEditing)
            ElevatedButton.icon(
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit Profile'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _tealHighlight,
                foregroundColor: _bgColor,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
        ],
      ),
    );
  }

  // --- MAIN LAYOUT ---
  Widget _buildProfileLayout() {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 700;

      Widget leftColumn = Column(
        children: [
          _buildProfileCard(),
          const SizedBox(height: 24),
          _buildSecurityCard(),
        ],
      );

      Widget rightColumn = Column(
        children: [
          _buildPersonalInfoCard(),
          const SizedBox(height: 24),
          _buildAccountSettingsCard(),
        ],
      );

      if (isWide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 1, child: leftColumn),
            const SizedBox(width: 24),
            Expanded(flex: 2, child: rightColumn),
          ],
        );
      } else {
        return Column(
          children: [
            leftColumn,
            const SizedBox(height: 24),
            rightColumn,
          ],
        );
      }
    });
  }

  // --- LEFT COLUMN: PROFILE CARD ---
  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: _tealHighlight,
            child: Text('A', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: _bgColor)),
          ),
          const SizedBox(height: 16),
          Text(_nameController.text, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 4),
          Text(_roleController.text, style: TextStyle(fontSize: 13, color: _tealHighlight, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Divider(color: _borderColor),
          const SizedBox(height: 16),
          _buildInfoRow(Icons.email, _emailController.text),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.phone, _phoneController.text),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.calendar_today, 'Joined: Jan 2024'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _textMuted),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(color: _textMain, fontSize: 13), overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  // --- LEFT COLUMN: SECURITY CARD (PASSWORD) ---
  Widget _buildSecurityCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Security', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 4),
          Text('Update your account password.', style: TextStyle(fontSize: 12, color: _textMuted)),
          const SizedBox(height: 16),

          _buildPasswordField('Current Password', _currentPasswordController),
          const SizedBox(height: 12),
          _buildPasswordField('New Password', _newPasswordController),
          const SizedBox(height: 12),
          _buildPasswordField('Confirm Password', _confirmPasswordController),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _updatePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: _tealHighlight,
                foregroundColor: _bgColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Update Password', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      obscureText: _obscurePassword,
      style: TextStyle(color: _textMain, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: _textMuted, fontSize: 13),
        filled: true,
        fillColor: _bgColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        suffixIcon: IconButton(
          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: _textMuted, size: 18),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _tealHighlight)),
      ),
    );
  }

  // --- RIGHT COLUMN: PERSONAL INFO CARD ---
  Widget _buildPersonalInfoCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Personal Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 4),
          Text('Update your basic details here.', style: TextStyle(fontSize: 12, color: _textMuted)),
          const SizedBox(height: 24),

          _isEditing
              ? Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildTextField('Full Name', _nameController)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField('Role', _roleController, enabled: false)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildTextField('Email Address', _emailController, enabled: false)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField('Phone Number', _phoneController)),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _isEditing = false),
                    child: Text('Cancel', style: TextStyle(color: _textMuted)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
                    child: const Text('Save Changes'),
                  ),
                ],
              )
            ],
          )
              : Column(
            children: [
              _buildReadOnlyField('Full Name', _nameController.text),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildReadOnlyField('Email Address', _emailController.text)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildReadOnlyField('Phone Number', _phoneController.text)),
                ],
              ),
              const SizedBox(height: 16),
              _buildReadOnlyField('Role', _roleController.text),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: _textMuted)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _bgColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _borderColor),
          ),
          child: Text(value, style: TextStyle(color: _textMain, fontSize: 14)),
        ),
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool enabled = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: _textMuted)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          style: TextStyle(color: enabled ? _textMain : _textMuted, fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: enabled ? _bgColor : _bgColor.withValues(alpha: 0.5),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor.withValues(alpha: 0.5))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _tealHighlight)),
          ),
        ),
      ],
    );
  }

  // --- RIGHT COLUMN: ACCOUNT SETTINGS CARD ---
  Widget _buildAccountSettingsCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Account Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain)),
          const SizedBox(height: 16),
          _buildSwitchTile('Email Notifications', 'Receive daily summaries and alerts.', true),
          Divider(color: _borderColor, height: 24),
          _buildSwitchTile('SMS Alerts', 'Get urgent notifications via SMS.', false),
          Divider(color: _borderColor, height: 24),
          _buildSwitchTile('Two-Factor Authentication', 'Add an extra layer of security.', false),
        ],
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool initialValue) {
    return StatefulBuilder(
      builder: (context, setState) {
        bool value = initialValue;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: _textMuted)),
              ],
            ),
            Switch(
              value: value,
              activeColor: _tealHighlight,
              activeTrackColor: _tealHighlight.withValues(alpha: 0.3),
              inactiveThumbColor: _textMuted,
              inactiveTrackColor: _bgColor,
              onChanged: (newValue) {
                setState(() => value = newValue);
              },
            )
          ],
        );
      },
    );
  }
}