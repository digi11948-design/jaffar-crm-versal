import 'package:flutter/material.dart';

import '../helpers/format.dart';

/// Page title block, same look as the HTML demo's pageHead().
class PageHead extends StatelessWidget {
  const PageHead(this.title, this.desc, {super.key, this.action});
  final String title;
  final String desc;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('JAFFAR SALES CRM / WORKSPACE',
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                        color: theme.hintColor)),
                const SizedBox(height: 4),
                Text(title,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                Text(desc, style: TextStyle(color: theme.hintColor)),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 12), action!],
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.label, this.color, {super.key});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label,
        style: TextStyle(
            color: color, fontWeight: FontWeight.w700, fontSize: 12)),
  );
}

String money(dynamic v, [dynamic cur]) {
  final c = (cur ?? 'PKR').toString();
  return '${c == 'PKR' ? 'Rs.' : c} ${fmtNum(v)}';
}

/// "2026-11-09" or an ISO time -> "09-11-2026".
String dmy(dynamic v) {
  final d = DateTime.tryParse(v?.toString() ?? '')?.toLocal();
  if (d == null) return '—';
  return '${d.day.toString().padLeft(2, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.year}';
}

Widget emptyCard(BuildContext context, String text) => Card(
  child: Padding(
    padding: const EdgeInsets.all(28),
    child: Center(
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).hintColor))),
  ),
);

Widget errorBox(Object e, VoidCallback retry) => Center(
  child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
      const SizedBox(height: 8),
      Text(e.toString(), textAlign: TextAlign.center),
      const SizedBox(height: 12),
      FilledButton(onPressed: retry, child: const Text('Retry')),
    ]),
  ),
);