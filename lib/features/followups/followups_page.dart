import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../providers/followup_providers.dart';
import '../../providers/lead_providers.dart';

class FollowUpsPage extends ConsumerStatefulWidget {
  const FollowUpsPage({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<FollowUpsPage> createState() => _FollowUpsPageState();
}

class _FollowUpsPageState extends ConsumerState<FollowUpsPage> {
  String _tab = 'all';
  bool _isCardView = true;

  SupabaseClient get _db => Supabase.instance.client;

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _bucket(Map<String, dynamic> f) {
    if (f['status'] == 'completed') return 'completed';
    if (f['status'] != 'pending') return 'other';
    final due = DateTime.tryParse(f['due_at'].toString())?.toLocal();
    if (due == null) return 'other';
    final now = DateTime.now();
    if (_sameDay(due, now)) return due.isBefore(now) ? 'overdue' : 'today';
    return due.isBefore(now) ? 'overdue' : 'upcoming';
  }

  Future<void> _complete(Map<String, dynamic> f) async {
    final notes = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete follow-up'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: notes,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'What was discussed? *'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Mark completed')),
        ],
      ),
    );
    if (ok != true) return;
    if (notes.text.trim().isEmpty) {
      _msg('Discussion notes are required', bad: true);
      return;
    }
    try {
      await _db.from('follow_ups').update({
        'status': 'completed',
        'outcome_notes': notes.text.trim(),
      }).eq('id', f['id']);
      ref.invalidate(followUpsProvider);
      _msg('Follow-up completed');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(followUpsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (all) {
              int count(String b) => all.where((f) => _bucket(f) == b).length;
              final list = all.where((f) => _tab == 'all' ? _bucket(f) != 'completed' && _bucket(f) != 'other' : _bucket(f) == _tab).toList();

              if (_tab == 'completed') {
                list.sort((a, b) => b['due_at'].toString().compareTo(a['due_at'].toString()));
              }

              Widget chip(String key, String label) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(key == 'all' ? label : '$label (${count(key)})'),
                  selected: _tab == key,
                  onSelected: (_) => setState(() => _tab = key),
                ),
              );

              return Column(
                children: [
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
                              Text('Follow-ups', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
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
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      chip('all', 'Open'),
                      chip('overdue', 'Overdue'),
                      chip('today', 'Today'),
                      chip('upcoming', 'Upcoming'),
                      chip('completed', 'Completed'),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: list.isEmpty
                        ? Center(child: Text('Nothing here', style: TextStyle(color: theme.hintColor)))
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

  Widget _buildList(List<Map<String, dynamic>> list) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i]),
    );
  }

  Widget _listItem(Map<String, dynamic> f) {
    final theme = Theme.of(context);
    final b = _bucket(f);
    final lead = asMap(f['lead']);
    final who = asMap(f['assignee'])['full_name'];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(
          b == 'completed' ? Icons.check_circle : (b == 'overdue' ? Icons.alarm : Icons.schedule),
          color: b == 'completed' ? AppColors.success : (b == 'overdue' ? AppColors.danger : AppColors.primary),
        ),
        title: Text(lead['business_name']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text([
          humanize(f['follow_up_type'].toString()),
          fmtDateTime(f['due_at']),
          if (widget.canAssign && who != null) who.toString(),
        ].join('  •  ')),
        trailing: b != 'completed'
            ? TextButton(
          onPressed: () => _complete(f),
          child: const Text('Complete'),
        )
            : null,
      ),
    );
  }

  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 150,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i]),
    );
  }

  Widget _cardItem(Map<String, dynamic> f) {
    final theme = Theme.of(context);
    final b = _bucket(f);
    final lead = asMap(f['lead']);
    final who = asMap(f['assignee'])['full_name'];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  b == 'completed' ? Icons.check_circle : (b == 'overdue' ? Icons.alarm : Icons.schedule),
                  color: b == 'completed' ? AppColors.success : (b == 'overdue' ? AppColors.danger : AppColors.primary),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(lead['business_name']?.toString() ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text([
              humanize(f['follow_up_type'].toString()),
              fmtDateTime(f['due_at']),
              if (widget.canAssign && who != null) who.toString(),
            ].join('  •  '), style: TextStyle(color: theme.hintColor, fontSize: 12)),
            if (f['notes'] != null || f['outcome_notes'] != null) ...[
              const SizedBox(height: 6),
              Text(f['outcome_notes']?.toString() ?? f['notes'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            if (b != 'completed') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 36)),
                  onPressed: () => _complete(f),
                  child: const Text('Complete'),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}