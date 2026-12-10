import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/theme_provider.dart';

class AddMeetingScreen extends ConsumerStatefulWidget {
  const AddMeetingScreen({super.key});

  @override
  ConsumerState<AddMeetingScreen> createState() => _AddMeetingScreenState();
}

class _AddMeetingScreenState extends ConsumerState<AddMeetingScreen> {
  final _formKey = GlobalKey<FormState>();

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
    final theme = AppThemes.current;
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Meeting Scheduled Successfully!',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
          backgroundColor: theme.successColor,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.bgColor,
      appBar: AppBar(title: const Text('Schedule New Meeting')),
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

                  AppPanel(
                    title: 'Meeting Details',
                    headerIcon: Icons.videocam,
                    headerGradient: theme.blueGrad,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTextField('Meeting Title', _titleController, Icons.title, 'e.g. Product Demo', theme),
                        const SizedBox(height: 16),
                        _pair(
                          _buildDropdown('Platform', _platforms, _selectedPlatform, (v) => setState(() => _selectedPlatform = v), theme, tt),
                          _buildDropdown('Assign Agent', _agents, _selectedAgent, (v) => setState(() => _selectedAgent = v), theme, tt),
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          'Notes / Agenda (Optional)',
                          _notesController,
                          Icons.notes,
                          'Enter meeting agenda...',
                          theme,
                          maxLines: 4,
                          required: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  AppPanel(
                    title: 'Client',
                    headerIcon: Icons.business,
                    headerGradient: theme.greenGrad,
                    child: _pair(
                      _buildTextField('Client Name', _clientController, Icons.business, 'e.g. Zenith Corp', theme),
                      _buildTextField('Phone Number', _phoneController, Icons.phone, 'e.g. 0301-1234567', theme, keyboardType: TextInputType.phone),
                    ),
                  ),
                  const SizedBox(height: 16),

                  AppPanel(
                    title: 'Schedule',
                    headerIcon: Icons.calendar_today,
                    headerGradient: theme.orangeGrad,
                    child: _pair(
                      _buildTextField('Date', _dateController, Icons.calendar_today, 'YYYY-MM-DD', theme),
                      _buildTextField('Time', _timeController, Icons.access_time, 'HH:MM AM/PM', theme),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 16),
                      FilledButton(
                        onPressed: _saveMeeting,
                        child: const Text('Schedule Meeting'),
                      ),
                    ],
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
          Text('Meeting Details', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            'Fill in the client details to schedule a meeting.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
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
      String hint,
      ThemeModel theme, {
        int maxLines = 1,
        TextInputType? keyboardType,
        bool required = true,
      }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      // Original behavior: sab fields (notes bhi) required thin.
      // Label mein "(Optional)" likha hai, is liye notes ab optional hai.
      validator: (value) => required && (value == null || value.isEmpty) ? 'This field is required' : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixIcon: Icon(icon, color: theme.tealHighlight, size: 18),
      ),
    );
  }

  Widget _buildDropdown(
      String label,
      List<String> items,
      String? value,
      Function(String?) onChanged,
      ThemeModel theme,
      TextTheme tt,
      ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      items: items
          .map((e) => DropdownMenuItem(
        value: e,
        child: Text(e, overflow: TextOverflow.ellipsis, style: tt.bodyMedium),
      ))
          .toList(),
      onChanged: onChanged,
      dropdownColor: theme.glassBg,
      decoration: InputDecoration(labelText: label),
      validator: (val) => val == null ? 'Please select' : null,
    );
  }
}