import 'package:flutter/material.dart';

/// A field that looks like a dropdown but opens a searchable list.
/// If [allowManual] is true, the user can also type a value that is not in
/// the list.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    this.enabled = true,
    this.allowManual = false,
    this.manualLabel = 'Other (type manually)',
    this.hint,
  });

  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData? icon;
  final bool enabled;
  final bool allowManual;
  final String manualLabel;
  final String? hint;

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _PickerSheet(
        title: label,
        options: options,
        allowManual: allowManual,
        manualLabel: manualLabel,
        selected: value,
      ),
    );
    if (picked == null) return;
    if (picked == manualLabel && allowManual) {
      if (!context.mounted) return;
      final typed = await _askManual(context);
      if (typed != null && typed.isNotEmpty) onChanged(typed);
      return;
    }
    onChanged(picked);
  }

  Future<String?> _askManual(BuildContext context) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Type $label'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(labelText: label),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Use this')),
        ],
      ),
    );
    return ok == true ? c.text.trim() : null;
  }

  @override
  Widget build(BuildContext context) {
    final has = value != null && value!.isNotEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? () => _open(context) : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
          suffixIcon: const Icon(Icons.arrow_drop_down),
          enabled: enabled,
        ),
        child: Text(
          has ? value! : (hint ?? 'Select'),
          overflow: TextOverflow.ellipsis,
          style: has
              ? null
              : TextStyle(color: Theme.of(context).hintColor),
        ),
      ),
    );
  }
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.options,
    required this.allowManual,
    required this.manualLabel,
    required this.selected,
  });

  final String title;
  final List<String> options;
  final bool allowManual;
  final String manualLabel;
  final String? selected;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = widget.options
        .where((e) => q.isEmpty || e.toLowerCase().contains(q))
        .toList();
    final height = MediaQuery.of(context).size.height * 0.75;
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: height,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: 'Search ${widget.title.toLowerCase()}',
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          Expanded(
            child: ListView(children: [
              if (widget.allowManual)
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(widget.manualLabel),
                  onTap: () => Navigator.pop(context, widget.manualLabel),
                ),
              for (final o in list)
                ListTile(
                  title: Text(o),
                  trailing: o == widget.selected
                      ? const Icon(Icons.check, size: 18)
                      : null,
                  onTap: () => Navigator.pop(context, o),
                ),
              if (list.isEmpty && !widget.allowManual)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No match')),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
