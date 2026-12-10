import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../helpers/format.dart';

/// Page title block, same look as the HTML demo's pageHead().
class PageHead extends StatelessWidget {
  const PageHead(this.title, this.desc, {super.key, this.action});
  final String title;
  final String desc;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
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
                        color: theme.tealHighlight)),
                const SizedBox(height: 4),
                Text(title,
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800, color: theme.textMain)),
                Text(desc, style: TextStyle(color: theme.textMuted)),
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

Widget emptyCard(BuildContext context, String text) {
  final theme = AppThemes.current;
  return Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: theme.glassBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: theme.borderColor),
    ),
    child: Center(
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.textMuted))),
  );
}

Widget errorBox(Object e, VoidCallback retry) {
  final theme = AppThemes.current;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.error_outline, size: 48, color: theme.dangerColorAccent),
        const SizedBox(height: 8),
        Text(e.toString(), textAlign: TextAlign.center, style: TextStyle(color: theme.textMain)),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: theme.tealHighlight, foregroundColor: theme.bgColor),
          onPressed: retry,
          child: const Text('Retry'),
        ),
      ]),
    ),
  );
}
