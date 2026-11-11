import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../helpers/format.dart';

/// A simple list of labels with a number and a proportional bar.
class BarList extends StatelessWidget {
  const BarList({
    super.key,
    required this.entries,
    this.color = AppColors.primary,
    this.emptyText = 'Nothing here yet',
  });

  final List<MapEntry<String, num>> entries;
  final Color color;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (entries.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(emptyText, style: TextStyle(color: theme.hintColor)),
        ),
      );
    }
    final max = entries.fold<num>(0, (m, e) => e.value > m ? e.value : m);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        Expanded(child: Text(humanize(e.key))),
                        Text(fmtNum(e.value),
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: max <= 0 ? 0 : (e.value / max).toDouble(),
                        color: color,
                        backgroundColor: theme.dividerColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}