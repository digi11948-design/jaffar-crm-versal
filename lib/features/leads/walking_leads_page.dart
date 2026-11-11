import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../providers/lead_providers.dart';
import 'lead_detail_screen.dart';

class WalkingLeadsPage extends ConsumerStatefulWidget {
  const WalkingLeadsPage({super.key});

  @override
  ConsumerState<WalkingLeadsPage> createState() => _WalkingLeadsPageState();
}

class _WalkingLeadsPageState extends ConsumerState<WalkingLeadsPage> {
  final _search = TextEditingController();
  bool _isCardView = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(String id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
          builder: (_) => LeadDetailScreen(leadId: id, canAssign: false)),
    );
    ref.invalidate(leadsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(leadsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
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
                          Text('Walking Leads',
                              style: theme.textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          Text('Leads that visited the office in person.',
                              style: TextStyle(color: theme.hintColor)),
                        ],
                      ),
                    ),
                    // Toggle Button
                    Container(
                      decoration: BoxDecoration(
                        color: theme.dividerColor.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _toggleBtn(Icons.view_list, !_isCardView, () {
                            setState(() => _isCardView = false);
                          }),
                          _toggleBtn(Icons.grid_view, _isCardView, () {
                            setState(() => _isCardView = true);
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Search
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search walking leads by name or phone',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // List or Grid
              Expanded(
                child: async.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 48, color: AppColors.danger),
                          const SizedBox(height: 8),
                          Text(e.toString(), textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                              onPressed: () => ref.invalidate(leadsProvider),
                              child: const Text('Retry')),
                        ],
                      ),
                    ),
                  ),
                  data: (all) {
                    final walkingLeads = all
                        .where((l) => l['source'] == 'walking')
                        .toList();

                    final q = _search.text.trim().toLowerCase();
                    final list = walkingLeads.where((l) {
                      if (q.isEmpty) return true;
                      return [l['business_name'], l['contact_person'], l['phone'], l['lead_code']]
                          .any((v) =>
                          (v?.toString().toLowerCase() ?? '').contains(q));
                    }).toList();

                    if (list.isEmpty) {
                      return Center(
                        child: Text(
                            walkingLeads.isEmpty
                                ? 'No walking leads yet.'
                                : 'No lead matches your search.',
                            style: TextStyle(color: theme.hintColor)),
                      );
                    }

                    return _isCardView ? _buildGrid(list) : _buildList(list);
                  },
                ),
              ),
            ],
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

  // --- List View ---
  Widget _buildList(List<Map<String, dynamic>> list) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(leadsProvider),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _listItem(list[i]),
      ),
    );
  }

  Widget _listItem(Map<String, dynamic> l) {
    final owner = asMap(l['owner'])['full_name'];
    final status = l['status']?.toString() ?? 'new';
    final statusColor = status == 'won'
        ? AppColors.success
        : (status == 'lost' ? AppColors.danger : AppColors.primary);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _open(l['id'] as String),
        title: Text(l['business_name']?.toString() ?? '',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text([
            l['lead_code'],
            l['phone'],
            owner != null ? 'Owner: $owner' : 'Unassigned',
          ].where((e) => e != null).join('  •  ')),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(humanize(status),
              style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      ),
    );
  }

  // --- Grid View ---
  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(leadsProvider),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 350,
          mainAxisExtent: 140,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) => _cardItem(list[i]),
      ),
    );
  }

  Widget _cardItem(Map<String, dynamic> l) {
    final owner = asMap(l['owner'])['full_name'];
    final status = l['status']?.toString() ?? 'new';
    final statusColor = status == 'won'
        ? AppColors.success
        : (status == 'lost' ? AppColors.danger : AppColors.primary);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(l['id'] as String),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(l['business_name']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(humanize(status),
                        style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 10)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(l['lead_code']?.toString() ?? '',
                  style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(l['phone']?.toString() ?? 'No phone',
                        style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(owner?.toString() ?? 'Unassigned',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}