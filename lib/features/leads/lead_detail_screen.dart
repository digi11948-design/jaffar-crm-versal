import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/kpi_card.dart';
import '../../providers/lead_providers.dart';
import 'lead_flow.dart';
import 'leads_page.dart';

class LeadDetailScreen extends ConsumerWidget {
  const LeadDetailScreen(
      {super.key, required this.leadId, required this.canAssign});
  final String leadId;

  /// true for Manager and Admin.
  final bool canAssign;

  SupabaseClient get _db => Supabase.instance.client;

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final agents = await ref.read(agentsProvider.future);
    if (!context.mounted) return;
    String? chosen;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Assign lead'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: chosen,
                  decoration: const InputDecoration(labelText: 'Sales Agent'),
                  items: [
                    for (final a in agents)
                      DropdownMenuItem(
                          value: a['id'] as String,
                          child: Text(a['full_name'].toString())),
                  ],
                  onChanged: (v) => setS(() => chosen = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  decoration:
                  const InputDecoration(labelText: 'Reason (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: chosen == null ? null : () => Navigator.pop(ctx, true),
                child: const Text('Assign')),
          ],
        ),
      ),
    );
    if (ok != true || chosen == null) return;
    try {
      await _db.rpc('reassign_lead', params: {
        'p_lead_id': leadId,
        'p_new_owner': chosen,
        'p_reason': reason.text.trim().isEmpty ? null : reason.text.trim(),
      });
      if (context.mounted) {
        refreshLeadData(ref);
        flowMsg(context, 'Lead assigned');
      }
    } on PostgrestException catch (e) {
      if (context.mounted) flowMsg(context, e.message, bad: true);
    }
  }

  Future<void> _requestTransfer(
      BuildContext context, WidgetRef ref, String? owner) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request transfer'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: reason,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Why should this lead move? *'),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send request')),
        ],
      ),
    );
    if (ok != true) return;
    if (reason.text.trim().isEmpty) {
      if (context.mounted) flowMsg(context, 'A reason is required', bad: true);
      return;
    }
    try {
      final uid = _db.auth.currentUser!.id;
      await _db.from('lead_transfer_requests').insert({
        'lead_id': leadId,
        'requested_by': uid,
        'from_owner': owner,
        'reason': reason.text.trim(),
      });
      if (context.mounted) {
        flowMsg(context, 'Transfer request sent to your Manager');
      }
    } on PostgrestException catch (e) {
      if (context.mounted) {
        flowMsg(
            context,
            e.code == '23505'
                ? 'A transfer request for this lead is already pending'
                : e.message,
            bad: e.code != '23505');
      }
    }
  }

  Widget _banner(BuildContext context,
      {required Color color,
        required IconData icon,
        required String title,
        String? body,
        List<Widget> actions = const []}) {
    return Card(
      color: color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          if (body != null && body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(body),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 8, children: actions),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(leadDetailProvider(leadId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lead'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => refreshLeadData(ref)),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (d) {
          final l = asMap(d['lead']);
          final owner = asMap(l['owner'])['full_name'];
          final status = l['status'].toString();
          final closed = status == 'won' || status == 'lost';
          final approval = l['approval_status']?.toString() ?? 'approved';
          final updates = asList(d['updates']).map(asMap).toList();
          final pendingList =
          updates.where((u) => u['status'] == 'pending').toList();
          final pu = pendingList.isEmpty ? null : pendingList.first;
          final sh = asList(d['status_history']);
          final oh = asList(d['owner_history']);
          final isMine = l['owner_id'] == _db.auth.currentUser?.id;
          final canUpdate = approval == 'approved' &&
              !closed &&
              pu == null &&
              (canAssign || isMine);

          Widget row(String label, dynamic v) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                    width: 130,
                    child: Text(label,
                        style: TextStyle(color: theme.hintColor))),
                Expanded(
                    child: Text((v == null || v.toString().isEmpty)
                        ? '-'
                        : v.toString())),
              ],
            ),
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(l['business_name']?.toString() ?? '',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(l['lead_code']?.toString() ?? '',
                          style: TextStyle(color: theme.hintColor)),
                      StatusPill(status),
                      ...leadBadges({
                        ...l,
                        'has_pending_update': pu != null,
                      }),
                    ],
                  ),

                  // ---- lead approval banner
                  if (approval == 'pending') ...[
                    const SizedBox(height: 16),
                    _banner(
                      context,
                      color: AppColors.orange,
                      icon: Icons.hourglass_top,
                      title: canAssign
                          ? 'New lead waiting for your approval'
                          : 'Unapproved: waiting for Manager approval',
                      body: canAssign
                          ? null
                          : 'You can add updates after the Manager approves this lead.',
                      actions: canAssign
                          ? [
                        OutlinedButton(
                          onPressed: () => decideLead(
                              context, ref, leadId, false),
                          child: const Text('Reject'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44)),
                          onPressed: () =>
                              decideLead(context, ref, leadId, true),
                          child: const Text('Approve lead'),
                        ),
                      ]
                          : const [],
                    ),
                  ],
                  if (approval == 'rejected') ...[
                    const SizedBox(height: 16),
                    _banner(
                      context,
                      color: AppColors.danger,
                      icon: Icons.cancel_outlined,
                      title: 'This lead was rejected',
                      body: l['approval_note']?.toString(),
                    ),
                  ],

                  // ---- stage + update
                  const SectionTitle('Stage'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StageTimeline(
                              status: status,
                              pendingStatus:
                              pu?['proposed_status']?.toString(),
                            ),
                            const SizedBox(height: 14),
                            Text('Current stage: ${humanize(status)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            if (pu != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                    '${humanize(pu['proposed_status'].toString())} (Unapproved)',
                                    style: const TextStyle(
                                        color: AppColors.orange,
                                        fontWeight: FontWeight.w700)),
                              ),
                            const SizedBox(height: 12),
                            if (closed)
                              Text(
                                  'This lead is ${humanize(status)}. Closed leads are changed from the deal screen.',
                                  style: TextStyle(color: theme.hintColor))
                            else if (canUpdate) ...[
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 44)),
                                onPressed: () => showUpdateDialog(
                                  context,
                                  ref,
                                  leadId: leadId,
                                  currentStatus: status,
                                  isManager: canAssign,
                                ),
                                icon: const Icon(Icons.edit_note),
                                label: const Text('Update'),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                  'Won and Lost are set with a closing amount on the deal screen (coming soon).',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: theme.hintColor)),
                            ] else if (approval != 'approved')
                              Text('Updates open after the lead is approved.',
                                  style: TextStyle(color: theme.hintColor))
                            else if (pu != null)
                                Text(
                                    'The last update is waiting for the Manager. You can send the next one after it is decided.',
                                    style: TextStyle(color: theme.hintColor)),
                          ]),
                    ),
                  ),

                  // ---- pending update (Manager decides here too)
                  if (pu != null) ...[
                    const SectionTitle('Update waiting for approval'),
                    _banner(
                      context,
                      color: AppColors.orange,
                      icon: Icons.pending_actions_outlined,
                      title:
                      '${humanize(pu['proposed_status'].toString())} - by ${asMap(pu['by'])['full_name'] ?? 'Agent'}',
                      actions: const [],
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UpdateLines(pu),
                              const SizedBox(height: 8),
                              Text(fmtDateTime(pu['created_at']),
                                  style: TextStyle(color: theme.hintColor)),
                              if (canAssign) ...[
                                const SizedBox(height: 12),
                                Wrap(spacing: 10, runSpacing: 8, children: [
                                  OutlinedButton(
                                    onPressed: () => decideUpdate(context,
                                        ref, pu['id'].toString(), false),
                                    child: const Text('Reject'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 44)),
                                    onPressed: () => decideUpdate(context,
                                        ref, pu['id'].toString(), true),
                                    child: const Text('Approve update'),
                                  ),
                                ]),
                              ],
                            ]),
                      ),
                    ),
                  ],

                  // ---- owner
                  const SectionTitle('Owner'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.assignment_ind_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(owner?.toString() ?? 'Unassigned',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                          if (canAssign && !closed)
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 44)),
                              onPressed: () => _assign(context, ref),
                              child: Text(owner == null ? 'Assign' : 'Reassign'),
                            )
                          else if (!canAssign && !closed)
                            OutlinedButton(
                              onPressed: () => _requestTransfer(
                                  context, ref, l['owner_id'] as String?),
                              child: const Text('Request transfer'),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // ---- details
                  const SectionTitle('Details'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        row('Contact person', l['contact_person']),
                        row('Phone', l['phone']),
                        row('WhatsApp', l['whatsapp']),
                        row('Email', l['email']),
                        row('City', l['city']),
                        row('Address', l['location']),
                        row('Category', l['category']),
                        row('Website', l['website']),
                        row('Source', humanize(l['source'].toString())),
                        row('Temperature', l['temperature']),
                        row('Priority', l['priority']),
                        row('Notes', l['notes']),
                        row('Created', fmtDateTime(l['created_at'])),
                      ]),
                    ),
                  ),

                  // ---- updates timeline
                  const SectionTitle('Updates'),
                  Card(
                    child: Column(children: [
                      if (updates.isEmpty)
                        const ListTile(title: Text('No updates yet')),
                      for (final u in updates)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(
                                      humanize(u['proposed_status'].toString()),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                                FlowBadge(
                                    humanize(u['status'].toString()),
                                    updateStatusColor(u['status'].toString())),
                              ]),
                              const SizedBox(height: 6),
                              UpdateLines(u),
                              const SizedBox(height: 6),
                              Text(
                                  'By ${asMap(u['by'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['created_at'])}',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: theme.hintColor)),
                              if (u['status'] != 'pending' &&
                                  u['decided_at'] != null)
                                Text(
                                    '${humanize(u['status'].toString())} by ${asMap(u['decider'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['decided_at'])}'
                                        '${(u['decision_note']?.toString().isNotEmpty ?? false) ? '\n${u['decision_note']}' : ''}',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(color: theme.hintColor)),
                            ],
                          ),
                        ),
                    ]),
                  ),

                  const SectionTitle('Status history'),
                  Card(
                    child: Column(children: [
                      if (sh.isEmpty)
                        const ListTile(title: Text('No history yet')),
                      for (final h in sh)
                        ListTile(
                          dense: true,
                          title: Text(
                              '${h['old_status'] == null ? 'Created as' : '${humanize(h['old_status'].toString())} →'} ${humanize(h['new_status'].toString())}'),
                          trailing: Text(fmtDateTime(h['created_at']),
                              style: TextStyle(color: theme.hintColor)),
                        ),
                    ]),
                  ),
                  const SectionTitle('Ownership history'),
                  Card(
                    child: Column(children: [
                      if (oh.isEmpty)
                        const ListTile(title: Text('No history yet')),
                      for (final h in oh)
                        ListTile(
                          dense: true,
                          title: Text(
                              '${asMap(h['from'])['full_name'] ?? 'Nobody'} → ${asMap(h['to'])['full_name'] ?? 'Nobody'}'),
                          subtitle: h['reason'] == null
                              ? null
                              : Text(h['reason'].toString()),
                          trailing: Text(fmtDateTime(h['created_at']),
                              style: TextStyle(color: theme.hintColor)),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}