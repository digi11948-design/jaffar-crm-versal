import 'package:flutter/material.dart';

import '../../config/app_theme.dart'; // Theme Import

class AddMeetingScreen extends StatefulWidget {
  const AddMeetingScreen({super.key});

  @override
  State<AddMeetingScreen> createState() => _AddMeetingScreenState();
}

class _AddMeetingScreenState extends State<AddMeetingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _titleController = TextEditingController();
  final _clientController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedPlatform;
  String? _selectedAgent;

  final List<String> _platforms = ['Zoom Meeting', 'Google Meet', 'Office Visit', 'Phone Call'];
  final List<String> _agents = ['Beta Agent', 'Delta Agent', 'Gamma Agent', 'Omega Agent'];

  @override
  void dispose() {
    _titleController.dispose();
    _clientController.dispose();
    _phoneController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveMeeting() {
    if (_formKey.currentState!.validate()) {
      // Yahan aap Supabase me save karne ka code likh sakte hain
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: const Text('Meeting Scheduled Successfully!'),
            backgroundColor: AppThemes.current.tealHighlight
        ),
      );
      Navigator.pop(context, true); // Wapas page par bhej dein
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemes.current.bgColor,
      appBar: AppBar(
        backgroundColor: AppThemes.current.bgColor,
        title: Text('Schedule New Meeting', style: TextStyle(color: AppThemes.current.textMain)),
        iconTheme: IconThemeData(color: AppThemes.current.tealHighlight),
        elevation: 0,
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
                  // Header
                  Text('Meeting Details', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppThemes.current.textMain)),
                  const SizedBox(height: 8),
                  Text('Fill in the client details to schedule a meeting.', style: TextStyle(color: AppThemes.current.textMuted)),
                  const SizedBox(height: 32),

                  // Form Fields
                  _buildTextField('Meeting Title', _titleController, Icons.title, 'e.g. Product Demo'),
                  const SizedBox(height: 16),
                  _buildTextField('Client Name', _clientController, Icons.business, 'e.g. Zenith Corp'),
                  const SizedBox(height: 16),
                  _buildTextField('Phone Number', _phoneController, Icons.phone, 'e.g. 0301-1234567', keyboardType: TextInputType.phone),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildTextField('Date', _dateController, Icons.calendar_today, 'YYYY-MM-DD')),
                      const SizedBox(width: 16),
                      Expanded(child: _buildTextField('Time', _timeController, Icons.access_time, 'HH:MM AM/PM')),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(child: _buildDropdown('Platform', _platforms, _selectedPlatform, (v) => setState(() => _selectedPlatform = v))),
                      const SizedBox(width: 16),
                      Expanded(child: _buildDropdown('Assign Agent', _agents, _selectedAgent, (v) => setState(() => _selectedAgent = v))),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildTextField('Notes / Agenda (Optional)', _notesController, Icons.notes, 'Enter meeting agenda...', maxLines: 4),
                  const SizedBox(height: 32),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Cancel', style: TextStyle(color: AppThemes.current.textMuted)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _saveMeeting,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemes.current.tealHighlight,
                          foregroundColor: AppThemes.current.bgColor,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Schedule Meeting', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, String hint, {int maxLines = 1, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: AppThemes.current.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: TextStyle(color: AppThemes.current.textMain),
          validator: (value) => value == null || value.isEmpty ? 'This field is required' : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppThemes.current.textMuted.withValues(alpha: 0.5), fontSize: 13),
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

  Widget _buildDropdown(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: AppThemes.current.textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: TextStyle(color: AppThemes.current.textMain, fontSize: 13)))).toList(),
          onChanged: onChanged,
          dropdownColor: AppThemes.current.glassBg,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppThemes.current.glassBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: AppThemes.current.tealHighlight)),
          ),
          validator: (val) => val == null ? 'Please select' : null,
        ),
      ],
    );
  }
}