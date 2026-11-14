import 'package:flutter/material.dart';

// --- Cyber Dark Colors ---
const _bgColor = Color(0xFF090D16);
const _glassBg = Color(0xCC0F172A);
const _tealHighlight = Color(0xFF14B8A6);
const _goldLight = Color(0xFFF2C14E);
const _textMain = Color(0xFFE2E8F0);
const _textMuted = Color(0xFF94A3B8);
const _borderColor = Color(0x3314B8A6);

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
        const SnackBar(content: Text('Meeting Scheduled Successfully!'), backgroundColor: _tealHighlight),
      );
      Navigator.pop(context, true); // Wapas page par bhej dein
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        title: const Text('Schedule New Meeting', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: _tealHighlight),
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
                  const Text('Meeting Details', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  const Text('Fill in the client details to schedule a meeting.', style: TextStyle(color: _textMuted)),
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
                        child: const Text('Cancel', style: TextStyle(color: _textMuted)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _saveMeeting,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _tealHighlight,
                          foregroundColor: _bgColor,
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
        Text(label, style: const TextStyle(fontSize: 13, color: _textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white),
          validator: (value) => value == null || value.isEmpty ? 'This field is required' : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: _textMuted.withValues(alpha: 0.5), fontSize: 13),
            prefixIcon: Icon(icon, color: _tealHighlight, size: 18),
            filled: true,
            fillColor: _glassBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _tealHighlight)),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, List<String> items, String? value, Function(String?) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: _textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(color: Colors.white, fontSize: 13)))).toList(),
          onChanged: onChanged,
          dropdownColor: _glassBg,
          decoration: InputDecoration(
            filled: true,
            fillColor: _glassBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _tealHighlight)),
          ),
          validator: (val) => val == null ? 'Please select' : null,
        ),
      ],
    );
  }
}