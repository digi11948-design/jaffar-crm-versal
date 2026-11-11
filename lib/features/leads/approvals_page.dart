import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/kpi_card.dart';
import '../../providers/lead_providers.dart';
import 'lead_detail_screen.dart';
import 'lead_flow.dart';

/// Manager / Admin inbox: new leads and lead updates waiting for approval.
class ApprovalsPage extends ConsumerWidget {
  const ApprovalsPage({super.key});

  void _open(BuildContext context, String leadId) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
          builder: (_) => LeadDetailScreen(leadId: leadId, canAssign: true)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pendingApprovalsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline,
                  size: 48, color: AppColors.danger),
              const SizedBox(height: 8),
              Text(e.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: () => ref.invalidate(pendingApprovalsProvider),
                  child: const Text('Retry')),
            ]),
          ),
        ),
        data: (d) {
          final leads = d['leads'] ?? const <Map<String, dynamic>>[];
          final updates = d['updates'] ?? const <Map<String, dynamic>>[];

          if (leads.isEmpty && updates.isEmpty) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.task_alt,
                    size: 56, color: AppColors.success),
                const SizedBox(height: 12),
                Text('Nothing is waiting for approval.',
                    style: TextStyle(color: theme.hintColor)),
              ]),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: RefreshIndicator(
                onRefresh: () async => ref.invalidate(pendingApprovalsProvider),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                  children: [
                    SectionTitle('New leads (${leads.length})'),
                    if (leads.isEmpty)
                      Text('No new leads waiting.',
                          style: TextStyle(color: theme.hintColor)),
                    for (final l in leads)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () => _open(context, l['id'].toString()),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l['business_name']?.toString() ?? '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        l['lead_code'],
                                        l['phone'],
                                        'Agent: ${asMap(l['owner'])['full_name'] ?? '-'}',
                                        fmtDateTime(l['created_at']),
                                      ].where((e) => e != null).join('  •  '),
                                      style: TextStyle(color: theme.hintColor),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(spacing: 10, runSpacing: 8, children: [
                                OutlinedButton(
                                  onPressed: () => decideLead(
                                      context, ref, l['id'].toString(), false),
                                  child: const Text('Reject'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 44)),
                                  onPressed: () => decideLead(
                                      context, ref, l['id'].toString(), true),
                                  child: const Text('Approve'),
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    SectionTitle('Lead updates (${updates.length})'),
                    if (updates.isEmpty)
                      Text('No updates waiting.',
                          style: TextStyle(color: theme.hintColor)),
                    for (final u in updates)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () => _open(
                                    context, asMap(u['lead'])['id'].toString()),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        asMap(u['lead'])['business_name']
                                            ?.toString() ??
                                            '',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${humanize(asMap(u['lead'])['status'].toString())} → ${humanize(u['proposed_status'].toString())}',
                                      style: const TextStyle(
                                          color: AppColors.orange,
                                          fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 6),
                                    UpdateLines(u),
                                    const SizedBox(height: 6),
                                    Text(
                                        'By ${asMap(u['by'])['full_name'] ?? '-'}  •  ${fmtDateTime(u['created_at'])}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: theme.hintColor)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(spacing: 10, runSpacing: 8, children: [
                                OutlinedButton(
                                  onPressed: () => decideUpdate(
                                      context, ref, u['id'].toString(), false),
                                  child: const Text('Reject'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 44)),
                                  onPressed: () => decideUpdate(
                                      context, ref, u['id'].toString(), true),
                                  child: const Text('Approve'),
                                ),
                              ]),
                            ],
                          ),
                        ),
                      ),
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