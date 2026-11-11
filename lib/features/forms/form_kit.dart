import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';

/// Popup form like the HTML ones: title and close button on top, fields in
/// the middle (scrolls), Cancel and Save at the bottom.
class FormShell extends StatelessWidget {
  const FormShell({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    required this.saving,
    this.error,
    this.maxWidth = 440,
    this.saveLabel = 'Save',
  });

  final String title;
  final List<Widget> children;
  final VoidCallback onSave;
  final bool saving;
  final String? error;
  final double maxWidth;
  final String saveLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: 560),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 6, 6),
            child: Row(children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: saving ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close, size: 20),
              ),
            ]),
          ),
          Divider(height: 1, color: theme.dividerColor),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
          if (error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(18, 4, 18, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
            ),
          Divider(height: 14, color: theme.dividerColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(
                onPressed: saving ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: saving ? null : onSave,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                child: saving
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white))
                    : Text(saveLabel),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Small label above a field (HTML style).
Widget labeled(BuildContext context, String label, Widget field,
    {bool last = false}) {
  final theme = Theme.of(context);
  return Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: theme.hintColor)),
      const SizedBox(height: 6),
      field,
    ]),
  );
}

/// Two fields side by side on wide screens, stacked on narrow ones.
Widget twoCols(Widget a, Widget b) => LayoutBuilder(builder: (context, c) {
  if (c.maxWidth < 340) return Column(children: [a, b]);
  return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(child: a),
    const SizedBox(width: 10),
    Expanded(child: b),
  ]);
});

/// Plain text box.
class FText extends StatelessWidget {
  const FText({
    super.key,
    required this.controller,
    this.hint,
    this.lines = 1,
    this.keyboard,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hint;
  final int lines;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    minLines: lines,
    maxLines: lines,
    keyboardType: keyboard,
    validator: validator,
    onChanged: onChanged,
    decoration: InputDecoration(isDense: true, hintText: hint),
  );
}

/// Dropdown with plain string options.
class FDrop<T> extends StatelessWidget {
  const FDrop({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: const InputDecoration(isDense: true),
    items: [
      for (final e in items.entries)
        DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
    ],
    onChanged: (v) {
      if (v != null) onChanged(v);
    },
  );
}

/// Tap box that opens the date picker.
class DateBox extends StatelessWidget {
  const DateBox({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint = 'dd/mm/yyyy',
    this.allowPast = true,
    this.errorText,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String hint;
  final bool allowPast;
  final String? errorText;

  static String fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: allowPast ? DateTime(now.year - 2) : DateTime(now.year, now.month, now.day),
          lastDate: DateTime(now.year + 5),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          isDense: true,
          errorText: errorText,
          suffixIcon: value == null
              ? const Icon(Icons.calendar_today_outlined, size: 18)
              : IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => onChanged(null),
          ),
        ),
        child: Text(value == null ? hint : fmt(value!),
            style: TextStyle(
                color: value == null ? theme.hintColor : null, fontSize: 14)),
      ),
    );
  }
}

/// Tap box that opens the time picker.
class TimeBox extends StatelessWidget {
  const TimeBox({super.key, required this.value, required this.onChanged, this.errorText});

  final TimeOfDay? value;
  final ValueChanged<TimeOfDay> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final picked = await showTimePicker(
            context: context,
            initialTime: value ?? const TimeOfDay(hour: 11, minute: 0));
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          isDense: true,
          errorText: errorText,
          suffixIcon: const Icon(Icons.access_time, size: 18),
        ),
        child: Text(value == null ? '--:--' : value!.format(context),
            style: TextStyle(
                color: value == null ? theme.hintColor : null, fontSize: 14)),
      ),
    );
  }
}

DateTime combine(DateTime d, TimeOfDay t) =>
    DateTime(d.year, d.month, d.day, t.hour, t.minute);

/// Type a client name and pick one of my leads (optional). If nothing is
/// picked the typed name is kept as plain text.
class LeadPicker extends StatefulWidget {
  const LeadPicker({
    super.key,
    required this.controller,
    required this.onPicked,
    this.hint,
    this.validator,
  });

  final TextEditingController controller;
  final ValueChanged<Map<String, dynamic>?> onPicked;
  final String? hint;
  final String? Function(String?)? validator;

  @override
  State<LeadPicker> createState() => _LeadPickerState();
}

class _LeadPickerState extends State<LeadPicker> {
  final _focus = FocusNode();
  List<Map<String, dynamic>> _leads = [];
  String? _pickedLabel;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client
          .from('leads')
          .select('id,business_name,contact_person,phone,email')
          .eq('is_deleted', false)
          .order('business_name')
          .limit(500);
      if (mounted) {
        setState(() => _leads = [
          for (final r in rows as List) Map<String, dynamic>.from(r as Map)
        ]);
      }
    } catch (_) {
      // The field still works as a plain text box.
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  String _label(Map<String, dynamic> l) {
    final b = (l['business_name'] ?? '').toString();
    final c = (l['contact_person'] ?? '').toString();
    return c.isEmpty || c == b ? b : '$b ($c)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(builder: (context, box) {
      return RawAutocomplete<Map<String, dynamic>>(
        textEditingController: widget.controller,
        focusNode: _focus,
        displayStringForOption: _label,
        optionsBuilder: (v) {
          final q = v.text.trim().toLowerCase();
          if (q.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
          return _leads.where((l) {
            final hay =
            '${l['business_name']} ${l['contact_person']} ${l['phone']}'
                .toLowerCase();
            return hay.contains(q);
          }).take(8);
        },
        onSelected: (l) {
          _pickedLabel = _label(l);
          widget.onPicked(l);
        },
        fieldViewBuilder: (context, c, f, onSubmit) => TextFormField(
          controller: c,
          focusNode: f,
          validator: widget.validator,
          onChanged: (t) {
            if (_pickedLabel != null && t != _pickedLabel) {
              _pickedLabel = null;
              widget.onPicked(null);
            }
          },
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            suffixIcon: _pickedLabel != null
                ? const Icon(Icons.link, size: 18, color: AppColors.mint)
                : const Icon(Icons.search, size: 18),
          ),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(10),
            color: theme.colorScheme.surface,
            child: ConstrainedBox(
              constraints:
              BoxConstraints(maxHeight: 240, maxWidth: box.maxWidth),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final o in options)
                    ListTile(
                      dense: true,
                      title: Text(_label(o)),
                      subtitle: Text((o['phone'] ?? '').toString()),
                      onTap: () => onSelected(o),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// Service categories used by the Add Lead and Create Quotation forms.
/// [code] is the service_categories.code in the database (null = custom).
class ServiceChoice {
  const ServiceChoice(this.label, this.code);
  final String label;
  final String? code;
}

const kServiceChoices = <ServiceChoice>[
  ServiceChoice('Social Media Marketing', 'meta_ads'),
  ServiceChoice('Web Development', 'website'),
  ServiceChoice('App / Software Development', 'mobile_apps'),
  ServiceChoice('Digital Marketing', 'digital_marketing'),
  ServiceChoice('SEO', 'seo'),
  ServiceChoice('AI Automation', 'ai'),
  ServiceChoice('Other', null),
];