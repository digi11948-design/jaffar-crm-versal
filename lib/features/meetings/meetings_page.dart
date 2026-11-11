import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../providers/lead_providers.dart';
import '../../providers/meeting_providers.dart';

class MeetingsPage extends ConsumerStatefulWidget {
  const MeetingsPage({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends ConsumerState<MeetingsPage> {
  late String _tab;
  bool _isCardView = true;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _tab = NavBus.takeFilter('Meetings') ?? 'upcoming';
  }

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _bucket(Map<String, dynamic> m) {
    final s = m['status'].toString();
    if (s == 'pending_approval') return 'pending';
    if (s == 'completed') return 'completed';
    if (s == 'scheduled' || s == 'rescheduled') {
      final d = DateTime.tryParse(m['scheduled_start'].toString())?.toLocal();
      if (d == null) return 'other';
      if (_sameDay(d, DateTime.now())) return 'today';
      return d.isAfter(DateTime.now()) ? 'upcoming' : 'past';
    }
    return 'other';
  }

  Future<void> _decide(Map<String, dynamic> m, bool approve) async {
    try {
      await _db
          .from('meetings')
          .update({'status': approve ? 'scheduled' : 'rejected'}).eq('id', m['id']);
      ref.invalidate(meetingsProvider);
      _msg(approve ? 'Meeting approved' : 'Meeting rejected');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  Future<void> _setStatus(Map<String, dynamic> m, String status, {String? notes}) async {
    try {
      await _db.from('meetings').update({
        'status': status,
        if (notes != null) 'outcome_notes': notes,
      }).eq('id', m['id']);
      ref.invalidate(meetingsProvider);
      _msg('Meeting updated');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  Future<void> _complete(Map<String, dynamic> m) async {
    final notes = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Complete meeting'),
        content: SizedBox(
          width: 400,
          child: TextField(
              controller: notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Outcome notes')),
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
    await _setStatus(m, 'completed', notes: notes.text.trim().isEmpty ? null : notes.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(meetingsProvider);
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
              int count(String b) => all.where((m) => _bucket(m) == b).length;
              final list = all.where((m) => _bucket(m) == _tab).toList();

              if (_tab == 'completed' || _tab == 'past') {
                list.sort((a, b) => b['scheduled_start'].toString().compareTo(a['scheduled_start'].toString()));
              }

              Widget chip(String key, String label) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('$label (${count(key)})'),
                  selected: _tab == key,
                  onSelected: (_) => setState(() => _tab = key),
                ),
              );

              return Column(children: [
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
                            Text('Meetings', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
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

                // Tabs
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(children: [
                    chip('today', 'Today'),
                    chip('upcoming', 'Upcoming'),
                    chip('pending', 'Pending approval'),
                    chip('past', 'Needs outcome'),
                    chip('completed', 'Completed'),
                  ]),
                ),
                const SizedBox(height: 12),

                // Content
                Expanded(
                  child: list.isEmpty
                      ? Center(child: Text('Nothing here', style: TextStyle(color: theme.hintColor)))
                      : _isCardView
                      ? _buildGrid(list)
                      : _buildList(list),
                ),
              ]);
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

  Widget _listItem(Map<String, dynamic> m) {
    final theme = Theme.of(context);
    final b = _bucket(m);
    final lead = asMap(m['lead'])['business_name'];
    final who = asMap(m['agent'])['full_name'];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(m['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text([
            humanize(m['meeting_type'].toString()),
            fmtDateTime(m['scheduled_start']),
            if (lead != null) lead.toString(),
            if (widget.canAssign && who != null) who.toString(),
          ].join('  •  ')),
        ),
        trailing: Wrap(spacing: 4, children: [
          if (b == 'pending' && widget.canAssign)
            IconButton(
                icon: const Icon(Icons.check_circle, color: AppColors.success),
                onPressed: () => _decide(m, true)),
          if (b == 'pending' && widget.canAssign)
            IconButton(
                icon: const Icon(Icons.cancel, color: AppColors.danger),
                onPressed: () => _decide(m, false)),
          if (b == 'today' || b == 'upcoming' || b == 'past')
            IconButton(
                icon: const Icon(Icons.done_all, color: AppColors.primary),
                onPressed: () => _complete(m)),
        ]),
      ),
    );
  }

  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 170,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i]),
    );
  }

  Widget _cardItem(Map<String, dynamic> m) {
    final theme = Theme.of(context);
    final b = _bucket(m);
    final lead = asMap(m['lead'])['business_name'];
    final who = asMap(m['agent'])['full_name'];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(m['title'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              if (m['is_special'] == true)
                const Chip(label: Text('Special', style: TextStyle(fontSize: 10))),
            ]),
            const SizedBox(height: 4),
            Text([
              humanize(m['meeting_type'].toString()),
              fmtDateTime(m['scheduled_start']),
              if (lead != null) lead.toString(),
              if (widget.canAssign && who != null) who.toString(),
            ].join('  •  '), style: TextStyle(color: theme.hintColor, fontSize: 12)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              if (b == 'pending' && widget.canAssign) ...[
                FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 36)),
                    onPressed: () => _decide(m, true),
                    child: const Text('Approve')),
                OutlinedButton(
                    onPressed: () => _decide(m, false), child: const Text('Reject')),
              ],
              if (b == 'pending' && !widget.canAssign)
                OutlinedButton(
                    onPressed: () => _setStatus(m, 'cancelled'),
                    child: const Text('Cancel request')),
              if (b == 'today' || b == 'upcoming' || b == 'past')
                FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 36)),
                    onPressed: () => _complete(m),
                    child: const Text('Complete')),
            ]),
          ],
        ),
      ),
    );
  }
}