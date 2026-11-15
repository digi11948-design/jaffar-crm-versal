import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart'; // NAYA IMPORT
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/workspace_providers.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  bool _isCardView = true;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(activitiesProvider);

    // Scaffold hata diya hai, bas Center return kar rahe hain
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: async.when(
          loading: () => Center(child: CircularProgressIndicator(color: _tealHighlight)),
          error: (e, _) => errorBox(e, () => ref.invalidate(activitiesProvider)),
          data: (list) {
            return Column(
              children: [
                // Header & Toggle
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('JAFFAR SALES CRM / WORKSPACE',
                                style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: _tealHighlight)),
                            const SizedBox(height: 4),
                            Text('Activity History',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _textMain)),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: _glassBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _toggleBtn(Icons.view_list, !_isCardView, () => setState(() => _isCardView = false)),
                            _toggleBtn(Icons.grid_view, _isCardView, () => setState(() => _isCardView = true)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Content
                Expanded(
                  child: list.isEmpty
                      ? emptyCard(context, 'Your activity will appear here.')
                      : _isCardView ? _buildGrid(list) : _buildList(list),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _toggleBtn(IconData icon, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: active ? _tealHighlight.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? _tealHighlight : _textMuted),
      ),
    );
  }

  (IconData, Color) _getIconAndColor(String type) {
    if (type == 'lead_created') return (Icons.person_add_alt_1_outlined, _tealHighlight);
    if (type == 'meeting') return (Icons.event_outlined, _goldLight);
    if (type == 'follow_up') return (Icons.phone_callback_outlined, _goldLight);
    if (type == 'quotation') return (Icons.request_quote_outlined, _tealHighlight);
    if (type == 'deal') return (Icons.handshake_outlined, AppThemes.current.successColor);
    return (Icons.bolt_outlined, _tealHighlight);
  }

  // --- List View ---
  Widget _buildList(List<Map<String, dynamic>> list) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i]),
    );
  }

  Widget _listItem(Map<String, dynamic> a) {
    final type = a['activity_type']?.toString() ?? 'other';
    final desc = a['description']?.toString() ?? humanize(type);
    final lead = asMap(a['lead'])['business_name']?.toString();
    final (icon, color) = _getIconAndColor(type);

    return Container(
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(desc, style: TextStyle(fontWeight: FontWeight.w600, color: _textMain)),
        subtitle: lead != null ? Text(lead, style: TextStyle(color: _textMuted)) : null,
        trailing: Text(dmy(a['occurred_at']), style: TextStyle(fontSize: 12, color: _textMuted)),
      ),
    );
  }

  // --- Grid View ---
  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 140,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i]),
    );
  }

  Widget _cardItem(Map<String, dynamic> a) {
    final type = a['activity_type']?.toString() ?? 'other';
    final desc = a['description']?.toString() ?? humanize(type);
    final lead = asMap(a['lead'])['business_name']?.toString();
    final (icon, color) = _getIconAndColor(type);

    return Container(
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 18),
                ),
                Text(dmy(a['occurred_at']), style: TextStyle(fontSize: 11, color: _textMuted)),
              ],
            ),
            const SizedBox(height: 12),
            Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _textMain)),
            const Spacer(),
            if (lead != null)
              Row(
                children: [
                  Icon(Icons.business, size: 12, color: _textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: _textMuted)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}