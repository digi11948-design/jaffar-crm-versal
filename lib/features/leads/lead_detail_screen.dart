import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart'; // Dynamic Themes
import '../../core/helpers/format.dart';
import '../../core/widgets/kpi_card.dart'; // StatusPill aur SectionTitle yahan se aa rahe hain
import '../../providers/lead_providers.dart';
import 'lead_flow.dart';
import 'leads_page.dart'; // Yahan se bhi custom widgets aa sakte hain

class LeadDetailScreen extends ConsumerWidget {
  const LeadDetailScreen({
    super.key,
    required this.leadId,
    required this.canAssign
  });

  final String leadId;

  /// true for Manager and Admin.
  final bool canAssign;

  SupabaseClient get _db => Supabase.instance.client;

  // --- DYNAMIC COLORS ---
  Color get _bgColor => AppThemes.current.bgColor;
  Color get _glassBg => AppThemes.current.glassBg;
  Color get _tealHighlight => AppThemes.current.tealHighlight;
  Color get _textMain => AppThemes.current.textMain;
  Color get _textMuted => AppThemes.current.textMuted;
  Color get _borderColor => AppThemes.current.borderColor;

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final agents = await ref.read(agentsProvider.future);
    if (!context.mounted) return;
    String? chosen;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: _bgColor,
          title: Text('Assign lead', style: TextStyle(color: _textMain)),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: chosen,
                  dropdownColor: _glassBg,
                  style: TextStyle(color: _textMain),
                  decoration: InputDecoration(
                    labelText: 'Sales Agent',
                    labelStyle: TextStyle(color: _textMuted),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _borderColor)),
                  ),
                  items: [
                    for (final a in agents)
                      DropdownMenuItem(
                          value: a['id'] as String,
                          child: Text(a['full_name'].toString(), style: TextStyle(color: _textMain))),
                  ],
                  onChanged: (v) => setS(() => chosen = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  style: TextStyle(color: _textMain),
                  decoration: InputDecoration(
                    labelText: 'Reason (optional)',
                    labelStyle: TextStyle(color: _textMuted),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _borderColor)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: _textMuted))),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: _tealHighlight),
                onPressed: chosen == null ? null : () => Navigator.pop(ctx, true),
                child: Text('Assign', style: TextStyle(color: _bgColor))),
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
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bgColor,
        title: Text('Request transfer', style: TextStyle(color: _textMain)),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: reason,
            maxLines: 3,
            style: TextStyle(color: _textMain),
            decoration: InputDecoration(
                labelText: 'Why should this lead move? *',
                labelStyle: TextStyle(color: _textMuted),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: _borderColor))),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: _textMuted))),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: _tealHighlight),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Send request', style: TextStyle(color: _bgColor))),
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

  // --- NAYA: Edit Lead Function (Manager ke liye) ---
  Future<void> _editLead(BuildContext context, WidgetRef ref, Map<String, dynamic> lead) async {
    final nameController = TextEditingController(text: lead['business_name']);
    final phoneController = TextEditingController(text: lead['phone']);
    final cityController = TextEditingController(text: lead['city']);
    final addressController = TextEditingController(text: lead['location']);
    final notesController = TextEditingController(text: lead['notes']);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _glassBg,
        title: Text('Edit Lead Details', style: TextStyle(color: _textMain)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(nameController, 'Business Name', _textMain, _textMuted, _borderColor),
              const SizedBox(height: 12),
              _buildTextField(phoneController, 'Phone', _textMain, _textMuted, _borderColor),
              const SizedBox(height: 12),
              _buildTextField(cityController, 'City', _textMain, _textMuted, _borderColor),
              const SizedBox(height: 12),
              _buildTextField(addressController, 'Address', _textMain, _textMuted, _borderColor),
              const SizedBox(height: 12),
              _buildTextField(notesController, 'Notes', _textMain, _textMuted, _borderColor, maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: _textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight),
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
            child: Text('Save Changes', style: TextStyle(color: _bgColor)),
          ),
        ],
      ),
    );

    if (ok == true) {
      refreshLeadData(ref);
      if (context.mounted) flowMsg(context, 'Lead details updated successfully!');
    }
  }

  Widget _buildTextField(TextEditingController controller, String label, Color textColor, Color hintColor, Color borderColor, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: textColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: hintColor),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: borderColor)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: _tealHighlight)),
      ),
    );
  }

  Widget _banner(BuildContext context,
      {required Color color,
        required IconData icon,
        required String title,
        String? body,
        List<Widget> actions = const []}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
              child: Text(title,
                  style: TextStyle(color: _textMain, fontWeight: FontWeight.w800))),
        ]),
        if (body != null && body.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(body, style: TextStyle(color: _textMuted)),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 8, children: actions),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(leadDetailProvider(leadId));

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _glassBg,
        iconTheme: IconThemeData(color: _textMain),
        title: Text('Lead Details', style: TextStyle(color: _textMain, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
              icon: Icon(Icons.refresh, color: _textMain),
              onPressed: () => refreshLeadData(ref)),
        ],
      ),
      body: async.when(
        loading: () => Center(child: CircularProgressIndicator(color: _tealHighlight)),
        error: (e, _) => Center(child: Text(e.toString(), style: TextStyle(color: _textMain))),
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
                    child: Text(label, style: TextStyle(color: _textMuted))),
                Expanded(
                    child: Text(
                        (v == null || v.toString().isEmpty) ? '-' : v.toString(),
                        style: TextStyle(color: _textMain))),
              ],
            ),
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l['business_name']?.toString() ?? '',
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _textMain)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 10,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(l['lead_code']?.toString() ?? '', style: TextStyle(color: _textMuted)),
                                StatusPill(status),
                                ...leadBadges({
                                  ...l,
                                  'has_pending_update': pu != null,
                                }),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // NAYA: Edit Button (Sirf Manager dekh sake)
                      if (canAssign)
                        IconButton(
                          onPressed: () => _editLead(context, ref, l),
                          icon: Icon(Icons.edit, color: _tealHighlight),
                          tooltip: 'Edit Lead Details',
                          style: IconButton.styleFrom(
                            backgroundColor: _tealHighlight.withValues(alpha: 0.1),
                            padding: const EdgeInsets.all(12),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ---- lead approval banner
                  if (approval == 'pending') ...[
                    _banner(
                      context,
                      color: AppThemes.current.goldLight,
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
                          child: Text('Reject', style: TextStyle(color: _textMain)),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: _tealHighlight),
                          onPressed: () => decideLead(context, ref, leadId, true),
                          child: Text('Approve lead', style: TextStyle(color: _bgColor)),
                        ),
                      ]
                          : const [],
                    ),
                  ],
                  if (approval == 'rejected') ...[
                    _banner(
                      context,
                      color: AppThemes.current.dangerColorAccent,
                      icon: Icons.cancel_outlined,
                      title: 'This lead was rejected',
                      body: l['approval_note']?.toString(),
                    ),
                  ],

                  // ---- stage + update
                  const SectionTitle('Stage'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StageTimeline(
                          status: status,
                          pendingStatus: pu?['proposed_status']?.toString(),
                        ),
                        const SizedBox(height: 14),
                        Text('Current stage: ${humanize(status)}',
                            style: TextStyle(fontWeight: FontWeight.w700, color: _textMain)),
                        if (pu != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                                '${humanize(pu['proposed_status'].toString())} (Unapproved)',
                                style: TextStyle(color: AppThemes.current.goldLight, fontWeight: FontWeight.w700)),
                          ),
                        const SizedBox(height: 12),
                        if (closed)
                          Text(
                              'This lead is ${humanize(status)}. Closed leads are changed from the deal screen.',
                              style: TextStyle(color: _textMuted))
                        else if (canUpdate) ...[
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                backgroundColor: _tealHighlight),
                            onPressed: () => showUpdateDialog(
                              context,
                              ref,
                              leadId: leadId,
                              currentStatus: status,
                              isManager: canAssign,
                            ),
                            icon: Icon(Icons.edit_note, color: _bgColor),
                            label: Text('Update Stage', style: TextStyle(color: _bgColor)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                              'Won and Lost are set with a closing amount on the deal screen (coming soon).',
                              style: TextStyle(fontSize: 12, color: _textMuted)),
                        ] else if (approval != 'approved')
                          Text('Updates open after the lead is approved.', style: TextStyle(color: _textMuted))
                        else if (pu != null)
                            Text(
                                'The last update is waiting for the Manager. You can send the next one after it is decided.',
                                style: TextStyle(color: _textMuted)),
                      ],
                    ),
                  ),

                  // ---- pending update (Manager decides here too)
                  if (pu != null) ...[
                    const SectionTitle('Update waiting for approval'),
                    _banner(
                      context,
                      color: AppThemes.current.goldLight,
                      icon: Icons.pending_actions_outlined,
                      title: '${humanize(pu['proposed_status'].toString())} - by ${asMap(pu['by'])['full_name'] ?? 'Agent'}',
                      actions: const [],
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _glassBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UpdateLines(pu),
                          const SizedBox(height: 8),
                          Text(fmtDateTime(pu['created_at']), style: TextStyle(color: _textMuted)),
                          if (canAssign) ...[
                            const SizedBox(height: 12),
                            Wrap(spacing: 10, runSpacing: 8, children: [
                              OutlinedButton(
                                onPressed: () => decideUpdate(context, ref, pu['id'].toString(), false),
                                child: Text('Reject', style: TextStyle(color: _textMain)),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: _tealHighlight),
                                onPressed: () => decideUpdate(context, ref, pu['id'].toString(), true),
                                child: Text('Approve update', style: TextStyle(color: _bgColor)),
                              ),
                            ]),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // ---- owner
                  const SectionTitle('Owner'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.assignment_ind_outlined, color: _textMuted),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(owner?.toString() ?? 'Unassigned',
                                style: TextStyle(fontWeight: FontWeight.w700, color: _textMain))),
                        if (canAssign && !closed)
                          FilledButton(
                            style: FilledButton.styleFrom(minimumSize: const Size(0, 44), backgroundColor: _tealHighlight),
                            onPressed: () => _assign(context, ref),
                            child: Text(owner == null ? 'Assign' : 'Reassign', style: TextStyle(color: _bgColor)),
                          )
                        else if (!canAssign && !closed)
                          OutlinedButton(
                            onPressed: () => _requestTransfer(context, ref, l['owner_id'] as String?),
                            child: Text('Request transfer', style: TextStyle(color: _textMain)),
                          ),
                      ],
                    ),
                  ),

                  // ---- details
                  const SectionTitle('Details'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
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

                  // ---- updates timeline
                  const SectionTitle('Updates'),
                  Container(
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(children: [
                      if (updates.isEmpty)
                        ListTile(title: Text('No updates yet', style: TextStyle(color: _textMuted))),
                      for (final u in updates)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text(humanize(u['proposed_status'].toString()),
                                      style: TextStyle(fontWeight: FontWeight.w700, color: _textMain)),
                                ),
                                FlowBadge(humanize(u['status'].toString()), updateStatusColor(u['status'].toString())),
                              ]),
                              const SizedBox(height: 6),
                              UpdateLines(u),
                              const SizedBox(height: 6),
                              Text(
                                  'By ${asMap(u['by'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['created_at'])}',
                                  style: TextStyle(fontSize: 12, color: _textMuted)),
                              if (u['status'] != 'pending' && u['decided_at'] != null)
                                Text(
                                    '${humanize(u['status'].toString())} by ${asMap(u['decider'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['decided_at'])}'
                                        '${(u['decision_note']?.toString().isNotEmpty ?? false) ? '\n${u['decision_note']}' : ''}',
                                    style: TextStyle(fontSize: 12, color: _textMuted)),
                            ],
                          ),
                        ),
                    ]),
                  ),

                  const SectionTitle('Status history'),
                  Container(
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(children: [
                      if (sh.isEmpty)
                        ListTile(title: Text('No history yet', style: TextStyle(color: _textMuted))),
                      for (final h in sh)
                        ListTile(
                          dense: true,
                          title: Text(
                              '${h['old_status'] == null ? 'Created as' : '${humanize(h['old_status'].toString())} →'} ${humanize(h['new_status'].toString())}',
                              style: TextStyle(color: _textMain)),
                          trailing: Text(fmtDateTime(h['created_at']), style: TextStyle(color: _textMuted)),
                        ),
                    ]),
                  ),
                  const SectionTitle('Ownership history'),
                  Container(
                    decoration: BoxDecoration(
                      color: _glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(children: [
                      if (oh.isEmpty)
                        ListTile(title: Text('No history yet', style: TextStyle(color: _textMuted))),
                      for (final h in oh)
                        ListTile(
                          dense: true,
                          title: Text(
                              '${asMap(h['from'])['full_name'] ?? 'Nobody'} → ${asMap(h['to'])['full_name'] ?? 'Nobody'}',
                              style: TextStyle(color: _textMain)),
                          subtitle: h['reason'] == null
                              ? null
                              : Text(h['reason'].toString(), style: TextStyle(color: _textMuted)),
                          trailing: Text(fmtDateTime(h['created_at']), style: TextStyle(color: _textMuted)),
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