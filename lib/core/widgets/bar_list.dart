import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../helpers/format.dart';

/// A simple list of labels with a number and a proportional bar.
class BarList extends StatelessWidget {
  const BarList({
    super.key,
    required this.entries,
    this.color,
    this.emptyText = 'Nothing here yet',
  });

  final List<MapEntry<String, num>> entries;
  final Color? color;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    final barColor = color ?? theme.tealHighlight;

    if (entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.borderColor),
        ),
        child: Text(emptyText, style: TextStyle(color: theme.textMuted)),
      );
    }
    final max = entries.fold<num>(0, (m, e) => e.value > m ? e.value : m);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
      ),
      child: Column(
        children: [
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(humanize(e.key), style: TextStyle(color: theme.textMain))),
                      Text(fmtNum(e.value),
                          style: TextStyle(fontWeight: FontWeight.w800, color: theme.textMain)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: max <= 0 ? 0 : (e.value / max).toDouble(),
                      color: barColor,
                      backgroundColor: theme.borderColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
