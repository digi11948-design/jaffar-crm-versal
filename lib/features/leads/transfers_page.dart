import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../providers/followup_providers.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class TransfersPage extends ConsumerWidget {
  const TransfersPage({super.key});

  void _msg(BuildContext c, String t, {bool bad = false}) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppThemes.current.dangerColor : null));
  }

  Future<void> _decide(BuildContext context, WidgetRef ref,
      Map<String, dynamic> r, bool approve) async {
    final theme = AppThemes.current;
    final tt = theme.textTheme;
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
          backgroundColor: theme.glassBg,
          title: Text(approve ? 'Approve transfer' : 'Reject transfer', style: tt.titleLarge),
          content: SizedBox(
            width: 400,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (approve) ...[
                DropdownButtonFormField<String>(
                  initialValue: newOwner,
                  isExpanded: true,
                  dropdownColor: theme.glassBg,
                  decoration:
                  const InputDecoration(labelText: 'New Sales Agent *'),
                  items: [
                    for (final a in agents)
                      DropdownMenuItem(
                          value: a['id'] as String,
                          child: Text(a['full_name'].toString(), overflow: TextOverflow.ellipsis)),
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

  // ---------------------------------------------------------------- UI helpers

  Widget _buildHeader(ThemeModel theme) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Transfer Requests', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            'Review and decide lead transfer requests from your agents',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  Widget _buildKpis(ThemeModel theme, List<dynamic> list) {
    final agents = <String>{};
    final leads = <String>{};
    for (final r in list) {
      final m = asMap(r);
      agents.add((asMap(m['requester'])['full_name'] ?? '-').toString());
      leads.add((asMap(m['lead'])['lead_code'] ?? m['id'] ?? '').toString());
    }
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Pending Requests',
          value: '${list.length}',
          icon: Icons.swap_horiz,
          gradient: theme.orangeGrad,
          trendIcon: null,
        ),
        AppKpiCard(
          title: 'Requesting Agents',
          value: '${agents.length}',
          icon: Icons.people_outline,
          gradient: theme.purpleGrad,
          trendIcon: null,
        ),
        AppKpiCard(
          title: 'Leads Involved',
          value: '${leads.length}',
          icon: Icons.business_center_outlined,
          gradient: theme.blueGrad,
          trendIcon: null,
        ),
      ],
    );
  }

  Widget _requestTile(
      BuildContext context,
      WidgetRef ref,
      ThemeModel theme,
      Map<String, dynamic> r,
      ) {
    final tt = theme.textTheme;
    final lead = asMap(r['lead']);
    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${lead['lead_code'] ?? ''}  •  ${lead['business_name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Requested by ${asMap(r['requester'])['full_name'] ?? '-'}  •  ${fmtDateTime(r['created_at'])}',
              style: tt.bodySmall,
            ),
            const SizedBox(height: 8),
            Text('Reason: ${r['reason']}', style: tt.bodyMedium),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(
                onPressed: () => _decide(context, ref, r, true),
                child: const Text('Approve'),
              ),
              OutlinedButton(
                onPressed: () => _decide(context, ref, r, false),
                style: OutlinedButton.styleFrom(foregroundColor: theme.dangerColor),
                child: const Text('Reject'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
      BuildContext context,
      WidgetRef ref,
      ThemeModel theme,
      List<dynamic> list,
      ) {
    final tt = theme.textTheme;
    return AppPanel(
      title: 'Pending Transfers (${list.length})',
      headerIcon: Icons.swap_horiz,
      headerGradient: theme.purpleGrad,
      child: list.isEmpty
          ? Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            'No pending transfer requests',
            style: tt.bodyLarge?.copyWith(color: theme.textMuted),
          ),
        ),
      )
          : ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _requestTile(context, ref, theme, asMap(list[i])),
      ),
    );
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final async = ref.watch(transferRequestsProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(theme),
                const SizedBox(height: 24),
                async.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        e.toString(),
                        style: tt.bodyLarge?.copyWith(color: theme.dangerColor),
                      ),
                    ),
                  ),
                  data: (list) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildKpis(theme, list),
                      const SizedBox(height: 24),
                      _buildList(context, ref, theme, list),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}