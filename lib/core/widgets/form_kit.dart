import 'package:flutter/material.dart';
import '../../config/app_theme.dart'; // <-- NAYA IMPORT

// 1. Services List
class ServiceChoice {
  final String label;
  final String? code;
  const ServiceChoice(this.label, this.code);
}

const List<ServiceChoice> kServiceChoices = [
  ServiceChoice('Website Development', 'web_dev'),
  ServiceChoice('Mobile App', 'mobile_app'),
  ServiceChoice('SEO', 'seo'),
  ServiceChoice('Social Media Marketing', 'smm'),
  ServiceChoice('Graphic Design', 'graphic_design'),
  ServiceChoice('Other', 'other'),
];

// 2. Combine Date and Time
DateTime combine(DateTime date, TimeOfDay time) {
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

// 3. FormShell
class FormShell extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool saving;
  final String? error;
  final String saveLabel;
  final double maxWidth;

  const FormShell({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.saving = false,
    this.error,
    this.saveLabel = 'Save',
    this.maxWidth = 800,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppThemes.current.bgColor, // <-- THEME COLOR
      appBar: AppBar(
        backgroundColor: AppThemes.current.glassBg, // <-- THEME COLOR
        iconTheme: IconThemeData(color: AppThemes.current.textMain), // <-- THEME COLOR
        title: Text(title, style: TextStyle(color: AppThemes.current.textMain)), // <-- THEME COLOR
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppThemes.current.dangerColorAccent.withValues(alpha: 0.1), // <-- THEME COLOR
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppThemes.current.dangerColorAccent), // <-- THEME COLOR
                  ),
                  child: Text(error!, style: TextStyle(color: AppThemes.current.dangerColorAccent)), // <-- THEME COLOR
                ),
              ...children,
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving ? null : onSave,
                style: FilledButton.styleFrom(
                  backgroundColor: AppThemes.current.tealHighlight, // <-- THEME COLOR
                  foregroundColor: AppThemes.current.bgColor, // <-- THEME COLOR
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: saving
                    ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppThemes.current.bgColor), // <-- THEME COLOR
                )
                    : Text(saveLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 4. Two Columns
Widget twoCols(Widget left, Widget right) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 16),
      Expanded(child: right),
    ],
  );
}

// 5. Labeled
Widget labeled(BuildContext context, String label, Widget child, {bool last = false}) {
  return Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppThemes.current.textMuted)), // <-- THEME COLOR
        const SizedBox(height: 6),
        child,
      ],
    ),
  );
}

// Helper function for consistent input decoration
InputDecoration _themeInputDecoration({String? hint, IconData? suffixIcon, IconData? prefixIcon, String? label}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(color: AppThemes.current.textMuted), // <-- THEME COLOR
    hintStyle: TextStyle(color: AppThemes.current.textMuted.withValues(alpha: 0.5)), // <-- THEME COLOR
    prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, color: AppThemes.current.textMuted), // <-- THEME COLOR
    suffixIcon: suffixIcon == null ? null : Icon(suffixIcon, color: AppThemes.current.textMuted), // <-- THEME COLOR
    filled: true,
    fillColor: AppThemes.current.bgColor.withValues(alpha: 0.5), // <-- THEME COLOR
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: AppThemes.current.borderColor), // <-- THEME COLOR
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: AppThemes.current.tealHighlight), // <-- THEME COLOR
    ),
  );
}

// 6. FText
class FText extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final int lines;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const FText({
    super.key,
    required this.controller,
    this.hint,
    this.lines = 1,
    this.keyboard,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: lines,
      keyboardType: keyboard,
      validator: validator,
      onChanged: onChanged,
      style: TextStyle(color: AppThemes.current.textMain), // <-- THEME COLOR
      decoration: _themeInputDecoration(hint: hint),
    );
  }
}

// 7. FDrop
class FDrop<T> extends StatelessWidget {
  final T? value;
  final Map<T, String> items;
  final void Function(T?)? onChanged;

  const FDrop({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      dropdownColor: AppThemes.current.glassBg, // <-- THEME COLOR
      style: TextStyle(color: AppThemes.current.textMain), // <-- THEME COLOR
      decoration: _themeInputDecoration(),
      icon: Icon(Icons.arrow_drop_down, color: AppThemes.current.textMuted), // <-- THEME COLOR
      items: items.entries
          .map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

// 8. DateBox
class DateBox extends StatelessWidget {
  final DateTime? value;
  final Function(DateTime?) onChanged;
  final bool allowPast;

  const DateBox({
    super.key,
    this.value,
    required this.onChanged,
    this.allowPast = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: allowPast ? DateTime(2000) : DateTime.now(),
          lastDate: DateTime(2100),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(
                  primary: AppThemes.current.tealHighlight,
                  onPrimary: AppThemes.current.bgColor,
                  onSurface: AppThemes.current.textMain,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: _themeInputDecoration(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value == null ? 'Select Date' : "${value!.day}/${value!.month}/${value!.year}",
                style: TextStyle(color: value == null ? AppThemes.current.textMuted : AppThemes.current.textMain)), // <-- THEME COLOR
            Icon(Icons.calendar_today, size: 18, color: AppThemes.current.textMuted), // <-- THEME COLOR
          ],
        ),
      ),
    );
  }
}

// 9. TimeBox
class TimeBox extends StatelessWidget {
  final TimeOfDay? value;
  final Function(TimeOfDay?) onChanged;

  const TimeBox({super.key, this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: value ?? TimeOfDay.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(
                  primary: AppThemes.current.tealHighlight,
                  onPrimary: AppThemes.current.bgColor,
                  onSurface: AppThemes.current.textMain,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: _themeInputDecoration(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value == null ? 'Select Time' : value!.format(context),
                style: TextStyle(color: value == null ? AppThemes.current.textMuted : AppThemes.current.textMain)), // <-- THEME COLOR
            Icon(Icons.access_time, size: 18, color: AppThemes.current.textMuted), // <-- THEME COLOR
          ],
        ),
      ),
    );
  }
}

// 10. LeadPicker
class LeadPicker extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final void Function(Map<String, dynamic>?) onPicked;
  final String? Function(String?)? validator;

  const LeadPicker({
    super.key,
    required this.controller,
    required this.hint,
    required this.onPicked,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: TextStyle(color: AppThemes.current.textMain), // <-- THEME COLOR
      decoration: _themeInputDecoration(hint: hint, suffixIcon: Icons.search),
    );
  }
}
