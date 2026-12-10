import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';
import 'lead_flow.dart';
import 'leads_page.dart';

class LeadDetailScreen extends ConsumerWidget {
  const LeadDetailScreen({
    super.key,
    required this.leadId,
    required this.canAssign
  });

  final String leadId;
  final bool canAssign;

  SupabaseClient get _db => Supabase.instance.client;

  // ---------------------------------------------------------------- dialogs

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final agents = await ref.read(agentsProvider.future);
    if (!context.mounted) return;
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    String? chosen;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: theme.glassBg,
          title: Text('Assign lead', style: tt.titleLarge),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: chosen,
                  isExpanded: true,
                  dropdownColor: theme.glassBg,
                  decoration: const InputDecoration(labelText: 'Sales Agent'),
                  items: [
                    for (final a in agents)
                      DropdownMenuItem(
                        value: a['id'] as String,
                        child: Text(a['full_name'].toString(), overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setS(() => chosen = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  decoration: const InputDecoration(labelText: 'Reason (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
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

  Future<void> _requestTransfer(BuildContext context, WidgetRef ref, String? owner) async {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.glassBg,
        title: Text('Request transfer', style: tt.titleLarge),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: reason,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Why should this lead move? *'),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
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

  Future<void> _editLead(BuildContext context, WidgetRef ref, Map<String, dynamic> lead) async {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final nameController = TextEditingController(text: lead['business_name']);
    final phoneController = TextEditingController(text: lead['phone']);
    final cityController = TextEditingController(text: lead['city']);
    final addressController = TextEditingController(text: lead['location']);
    final notesController = TextEditingController(text: lead['notes']);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.glassBg,
        title: Text('Edit Lead Details', style: tt.titleLarge),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(nameController, 'Business Name'),
              const SizedBox(height: 12),
              _buildTextField(phoneController, 'Phone'),
              const SizedBox(height: 12),
              _buildTextField(cityController, 'City'),
              const SizedBox(height: 12),
              _buildTextField(addressController, 'Address'),
              const SizedBox(height: 12),
              _buildTextField(notesController, 'Notes', maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _db.from('leads').update({
                  'business_name': nameController.text.trim(),
                  'phone': phoneController.text.trim(),
                  'city': cityController.text.trim(),
                  'location': addressController.text.trim(),
                  'notes': notesController.text.trim(),
                }).eq('id', leadId);

                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) flowMsg(ctx, 'Error updating: $e', bad: true);
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    if (ok == true) {
      refreshLeadData(ref);
      if (context.mounted) flowMsg(context, 'Lead details updated successfully!');
    }
  }

  Widget _buildTextField(TextEditingController controller, String label, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label),
    );
  }

  // ---------------------------------------------------------------- UI helpers

  Widget _buildHeader(
      ThemeModel theme,
      BuildContext context,
      WidgetRef ref,
      Map<String, dynamic> l,
      ) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: theme.blueGrad.colors.first.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l['business_name']?.toString() ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  l['lead_code']?.toString() ?? '',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          if (canAssign) ...[
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () => _editLead(context, ref, l),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: theme.blueGrad.colors.last,
              ),
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Edit'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _banner(
      ThemeModel theme, {
        required Color color,
        required IconData icon,
        required String title,
        String? body,
        List<Widget> actions = const [],
      }) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
              child: Text(title,
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
        ]),
        if (body != null && body.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(body, style: tt.bodyMedium?.copyWith(color: theme.textMuted)),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 8, children: actions),
        ],
      ]),
    );
  }

  /// Rounded item that stands out inside the glass panel.
  Widget _tile(ThemeModel theme, Widget child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: theme.surfaceSubtle,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.borderColor),
        ),
        child: child,
      ),
    );
  }

  Widget _emptyText(ThemeModel theme, String text) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Text(text, style: theme.textTheme.bodyLarge?.copyWith(color: theme.textMuted)),
      ),
    );
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final async = ref.watch(leadDetailProvider(leadId));

    return Scaffold(
      backgroundColor: theme.bgColor,
      appBar: AppBar(
        backgroundColor: theme.bgColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: theme.textMain),
        title: Text('Lead Details', style: tt.titleLarge),
        actions: [
          IconButton(
              icon: Icon(Icons.refresh, color: theme.textMain),
              onPressed: () => refreshLeadData(ref)),
        ],
      ),
      body: async.when(
        loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(e.toString(), style: tt.bodyLarge?.copyWith(color: theme.dangerColor)),
          ),
        ),
        data: (d) {
          final l = asMap(d['lead']);
          final owner = asMap(l['owner'])['full_name'];
          final status = l['status'].toString();
          final closed = status == 'won' || status == 'lost';
          final approval = l['approval_status']?.toString() ?? 'approved';
          final updates = asList(d['updates']).map(asMap).toList();
          final pendingList = updates.where((u) => u['status'] == 'pending').toList();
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
                    child: Text(label, style: tt.bodyMedium?.copyWith(color: theme.textMuted))),
                Expanded(
                    child: Text(
                        (v == null || v.toString().isEmpty) ? '-' : v.toString(),
                        style: tt.bodyMedium)),
              ],
            ),
          );

          // ---- stage panel
          final stagePanel = AppPanel(
            title: 'Stage',
            headerIcon: Icons.timeline,
            headerGradient: theme.blueGrad,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StageTimeline(
                    status: status,
                    pendingStatus: pu?['proposed_status']?.toString(),
                  ),
                  const SizedBox(height: 14),
                  Text('Current stage: ${humanize(status)}',
                      style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                  if (pu != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          '${humanize(pu['proposed_status'].toString())} (Unapproved)',
                          style: tt.bodyMedium?.copyWith(color: theme.goldLight, fontWeight: FontWeight.w700)),
                    ),
                  const SizedBox(height: 12),
                  if (closed)
                    Text(
                        'This lead is ${humanize(status)}. Closed leads are changed from the deal screen.',
                        style: tt.bodyMedium?.copyWith(color: theme.textMuted))
                  else if (canUpdate) ...[
                    FilledButton.icon(
                      onPressed: () => showUpdateDialog(
                        context,
                        ref,
                        leadId: leadId,
                        currentStatus: status,
                        isManager: canAssign,
                      ),
                      icon: const Icon(Icons.edit_note),
                      label: const Text('Update Stage'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                        'Won and Lost are set with a closing amount on the deal screen (coming soon).',
                        style: tt.bodySmall),
                  ] else if (approval != 'approved')
                    Text('Updates open after the lead is approved.',
                        style: tt.bodyMedium?.copyWith(color: theme.textMuted))
                  else if (pu != null)
                      Text(
                          'The last update is waiting for the Manager. You can send the next one after it is decided.',
                          style: tt.bodyMedium?.copyWith(color: theme.textMuted)),
                ],
              ),
            ),
          );

          // ---- pending update panel (Manager decides here too)
          final Widget? pendingPanel = pu == null
              ? null
              : AppPanel(
            title: 'Update waiting for approval',
            headerIcon: Icons.pending_actions_outlined,
            headerGradient: theme.orangeGrad,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${humanize(pu['proposed_status'].toString())} - by ${asMap(pu['by'])['full_name'] ?? 'Agent'}',
                    style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  UpdateLines(pu),
                  const SizedBox(height: 8),
                  Text(fmtDateTime(pu['created_at']),
                      style: tt.bodySmall),
                  if (canAssign) ...[
                    const SizedBox(height: 12),
                    Wrap(spacing: 10, runSpacing: 8, children: [
                      OutlinedButton(
                        onPressed: () => decideUpdate(context, ref, pu['id'].toString(), false),
                        child: const Text('Reject'),
                      ),
                      FilledButton(
                        onPressed: () => decideUpdate(context, ref, pu['id'].toString(), true),
                        child: const Text('Approve update'),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
          );

          // ---- owner panel
          final ownerPanel = AppPanel(
            title: 'Owner',
            headerIcon: Icons.assignment_ind_outlined,
            headerGradient: theme.purpleGrad,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.assignment_ind_outlined, color: theme.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(owner?.toString() ?? 'Unassigned',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700))),
                  if (canAssign && !closed)
                    FilledButton(
                      onPressed: () => _assign(context, ref),
                      child: Text(owner == null ? 'Assign' : 'Reassign'),
                    )
                  else if (!canAssign && !closed)
                    OutlinedButton(
                      onPressed: () => _requestTransfer(context, ref, l['owner_id'] as String?),
                      child: const Text('Request transfer'),
                    ),
                ],
              ),
            ),
          );

          // ---- details panel
          final detailsPanel = AppPanel(
            title: 'Details',
            headerIcon: Icons.info_outline,
            headerGradient: theme.greenGrad,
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
          );

          // ---- updates timeline panel
          final updatesPanel = AppPanel(
            title: 'Updates (${updates.length})',
            headerIcon: Icons.update,
            headerGradient: theme.blueGrad,
            child: updates.isEmpty
                ? _emptyText(theme, 'No updates yet')
                : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (final u in updates)
                  _tile(
                    theme,
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                              child: Text(humanize(u['proposed_status'].toString()),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8),
                            FlowBadge(humanize(u['status'].toString()), updateStatusColor(u['status'].toString())),
                          ]),
                          const SizedBox(height: 6),
                          UpdateLines(u),
                          const SizedBox(height: 6),
                          Text(
                              'By ${asMap(u['by'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['created_at'])}',
                              style: tt.bodySmall),
                          if (u['status'] != 'pending' && u['decided_at'] != null)
                            Text(
                                '${humanize(u['status'].toString())} by ${asMap(u['decider'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['decided_at'])}'
                                    '${(u['decision_note']?.toString().isNotEmpty ?? false) ? '\n${u['decision_note']}' : ''}',
                                style: tt.bodySmall),
                        ],
                      ),
                    ),
                  ),
              ]),
            ),
          );

          // ---- status history panel
          final statusPanel = AppPanel(
            title: 'Status history',
            headerIcon: Icons.history,
            headerGradient: theme.orangeGrad,
            child: sh.isEmpty
                ? _emptyText(theme, 'No history yet')
                : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (final h in sh)
                  _tile(
                    theme,
                    ListTile(
                      dense: true,
                      title: Text(
                          '${h['old_status'] == null ? 'Created as' : '${humanize(h['old_status'].toString())} →'} ${humanize(h['new_status'].toString())}',
                          style: tt.bodyMedium),
                      trailing: Text(fmtDateTime(h['created_at']), style: tt.bodySmall),
                    ),
                  ),
              ]),
            ),
          );

          // ---- ownership history panel
          final ownershipPanel = AppPanel(
            title: 'Ownership history',
            headerIcon: Icons.swap_horiz,
            headerGradient: theme.purpleGrad,
            child: oh.isEmpty
                ? _emptyText(theme, 'No history yet')
                : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                for (final h in oh)
                  _tile(
                    theme,
                    ListTile(
                      dense: true,
                      title: Text(
                          '${asMap(h['from'])['full_name'] ?? 'Nobody'} → ${asMap(h['to'])['full_name'] ?? 'Nobody'}',
                          style: tt.bodyMedium),
                      subtitle: h['reason'] == null
                          ? null
                          : Text(h['reason'].toString(), style: tt.bodySmall),
                      trailing: Text(fmtDateTime(h['created_at']), style: tt.bodySmall),
                    ),
                  ),
              ]),
            ),
          );

          // ---- column groups
          final leftPanels = <Widget>[
            stagePanel,
            if (pendingPanel != null) pendingPanel,
            ownerPanel,
            detailsPanel,
          ];
          final rightPanels = <Widget>[
            updatesPanel,
            statusPanel,
            ownershipPanel,
          ];

          Widget stack(List<Widget> items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 20),
                items[i],
              ],
            ],
          );

          final wide = MediaQuery.sizeOf(context).width >= 900;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(theme, context, ref, l),
                    const SizedBox(height: 16),

                    // ---- status pills + badges
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill(status),
                        ...leadBadges({
                          ...l,
                          'has_pending_update': pu != null,
                        }),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ---- lead approval banner
                    if (approval == 'pending') ...[
                      _banner(
                        theme,
                        color: theme.goldLight,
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
                            onPressed: () => decideLead(context, ref, leadId, false),
                            child: const Text('Reject'),
                          ),
                          FilledButton(
                            onPressed: () => decideLead(context, ref, leadId, true),
                            child: const Text('Approve lead'),
                          ),
                        ]
                            : const [],
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (approval == 'rejected') ...[
                      _banner(
                        theme,
                        color: theme.dangerColor,
                        icon: Icons.cancel_outlined,
                        title: 'This lead was rejected',
                        body: l['approval_note']?.toString(),
                      ),
                      const SizedBox(height: 20),
                    ],

                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: stack(leftPanels)),
                          const SizedBox(width: 20),
                          Expanded(child: stack(rightPanels)),
                        ],
                      )
                    else
                      stack([...leftPanels, ...rightPanels]),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(color: theme.textMuted),
      ),
    );
  }
}