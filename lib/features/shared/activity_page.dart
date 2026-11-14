import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/workspace_providers.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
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
                                  style: TextStyle(fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w700, color: theme.hintColor)),
                              const SizedBox(height: 4),
                              Text('Activity History',
                                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(10),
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
          color: active ? AppColors.primary.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? AppColors.primary : Colors.grey),
      ),
    );
  }

  (IconData, Color) _getIconAndColor(String type) {
    if (type == 'lead_created') return (Icons.person_add_alt_1_outlined, AppColors.cyan);
    if (type == 'meeting') return (Icons.event_outlined, AppColors.orange);
    if (type == 'follow_up') return (Icons.phone_callback_outlined, AppColors.gold);
    if (type == 'quotation') return (Icons.request_quote_outlined, AppColors.secondary);
    if (type == 'deal') return (Icons.handshake_outlined, AppColors.success);
    return (Icons.bolt_outlined, AppColors.primary);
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

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(desc, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: lead != null ? Text(lead) : null,
        trailing: Text(dmy(a['occurred_at']), style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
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
    final theme = Theme.of(context);
    final type = a['activity_type']?.toString() ?? 'other';
    final desc = a['description']?.toString() ?? humanize(type);
    final lead = asMap(a['lead'])['business_name']?.toString();
    final (icon, color) = _getIconAndColor(type);

    return Card(
      clipBehavior: Clip.antiAlias,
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
                Text(dmy(a['occurred_at']), style: TextStyle(fontSize: 11, color: theme.hintColor)),
              ],
            ),
            const SizedBox(height: 12),
            Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const Spacer(),
            if (lead != null)
              Row(
                children: [
                  const Icon(Icons.business, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: theme.hintColor)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}