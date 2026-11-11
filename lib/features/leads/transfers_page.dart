import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../providers/followup_providers.dart';
import '../../providers/lead_providers.dart';

class TransfersPage extends ConsumerWidget {
  const TransfersPage({super.key});

  void _msg(BuildContext c, String t, {bool bad = false}) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  Future<void> _decide(BuildContext context, WidgetRef ref,
      Map<String, dynamic> r, bool approve) async {
    String? newOwner = r['suggested_owner'] as String?;
    final note = TextEditingController();
    final agents = approve ? await ref.read(agentsProvider.future) : const [];
    if (!context.mounted) return;
    if (newOwner != null && !agents.any((a) => a['id'] == newOwner)) {
      newOwner = null;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(approve ? 'Approve transfer' : 'Reject transfer'),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (approve) ...[
                DropdownButtonFormField<String>(
                  initialValue: newOwner,
                  decoration:
                  const InputDecoration(labelText: 'New Sales Agent *'),
                  items: [
                    for (final a in agents)
                      DropdownMenuItem(
                          value: a['id'] as String,
                          child: Text(a['full_name'].toString())),
                  ],
                  onChanged: (v) => setS(() => newOwner = v),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: (approve && newOwner == null)
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: Text(approve ? 'Approve' : 'Reject')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await Supabase.instance.client.rpc('decide_lead_transfer', params: {
        'p_id': r['id'],
        'p_approve': approve,
        'p_new_owner': approve ? newOwner : null,
        'p_note': note.text.trim().isEmpty ? null : note.text.trim(),
      });
      ref.invalidate(transferRequestsProvider);
      ref.invalidate(leadsProvider);
      if (context.mounted) {
        _msg(context, approve ? 'Transfer approved' : 'Transfer rejected');
      }
    } on PostgrestException catch (e) {
      if (context.mounted) _msg(context, e.message, bad: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(transferRequestsProvider);
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(e.toString())),
          data: (list) => list.isEmpty
              ? Center(
              child: Text('No pending transfer requests',
                  style: TextStyle(color: theme.hintColor)))
              : ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final r = list[i];
              final lead = asMap(r['lead']);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          '${lead['lead_code'] ?? ''}  •  ${lead['business_name'] ?? ''}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                          'Requested by ${asMap(r['requester'])['full_name'] ?? '-'}  •  ${fmtDateTime(r['created_at'])}',
                          style: TextStyle(color: theme.hintColor)),
                      const SizedBox(height: 8),
                      Text('Reason: ${r['reason']}'),
                      const SizedBox(height: 12),
                      Row(children: [
                        FilledButton(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44)),
                            onPressed: () =>
                                _decide(context, ref, r, true),
                            child: const Text('Approve')),
                        const SizedBox(width: 8),
                        OutlinedButton(
                            onPressed: () =>
                                _decide(context, ref, r, false),
                            child: const Text('Reject')),
                      ]),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}