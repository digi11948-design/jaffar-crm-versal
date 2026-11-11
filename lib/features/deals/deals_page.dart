import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/lead_providers.dart';
import '../../providers/workspace_providers.dart';

List<Map<String, dynamic>> _list(dynamic v) {
  if (v is List) return v.map((e) => asMap(e)).toList();
  if (v is Map) return [asMap(v)];
  return [];
}

num _received(Map<String, dynamic> d) => _list(d['payments'])
    .where((p) => p['status'] == 'verified')
    .fold<num>(0, (s, p) => s + toNum(p['amount']));

num _pendingPay(Map<String, dynamic> d) => _list(d['payments'])
    .where((p) => p['status'] == 'pending')
    .fold<num>(0, (s, p) => s + toNum(p['amount']));

(String, Color) _status(Map<String, dynamic> d) {
  if (d['outcome'] == 'lost') return ('Lost', AppColors.danger);
  switch (d['verification_status']) {
    case 'verified':
      return ('Won', AppColors.success);
    case 'rejected':
      return ('Rejected', AppColors.danger);
    default:
      return ('Won · awaiting Manager', AppColors.orange);
  }
}

class DealsPage extends ConsumerStatefulWidget {
  const DealsPage({super.key});

  @override
  ConsumerState<DealsPage> createState() => _DealsPageState();
}

class _DealsPageState extends ConsumerState<DealsPage> {
  bool _isCardView = true;
  SupabaseClient get _db => Supabase.instance.client;

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  Future<void> _run(Future<void> Function() f, String ok) async {
    try {
      await f();
      ref.invalidate(dealsProvider);
      ref.invalidate(leadsProvider);
      _msg(ok);
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    } catch (e) {
      _msg(e.toString(), bad: true);
    }
  }

  // ------------------------------------------------------------ add deal
  Future<void> _addDeal() async {
    final leads = (await ref.read(leadsProvider.future))
        .where((l) => l['status'] != 'won' && l['status'] != 'lost')
        .toList();
    if (!mounted) return;
    if (leads.isEmpty) {
      _msg('No open lead to close', bad: true);
      return;
    }
    String? leadId;
    String outcome = 'won';
    final amount = TextEditingController();
    final reason = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add deal'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(
                  initialValue: leadId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Lead *'),
                  items: [
                    for (final l in leads)
                      DropdownMenuItem(
                          value: l['id'] as String,
                          child: Text(l['business_name'].toString(),
                              overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setS(() => leadId = v),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'won', label: Text('Won')),
                    ButtonSegment(value: 'lost', label: Text('Lost')),
                  ],
                  selected: {outcome},
                  onSelectionChanged: (s) => setS(() => outcome = s.first),
                ),
                const SizedBox(height: 12),
                if (outcome == 'won')
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setS(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Closing amount (PKR) *'),
                  )
                else
                  TextField(
                    controller: reason,
                    maxLines: 2,
                    onChanged: (_) => setS(() {}),
                    decoration:
                    const InputDecoration(labelText: 'Why was it lost? *'),
                  ),
                const SizedBox(height: 8),
                Text('The Manager verifies every deal before it is final.',
                    style: TextStyle(
                        fontSize: 12, color: Theme.of(ctx).hintColor)),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: (leadId == null ||
                  (outcome == 'won' &&
                      (num.tryParse(amount.text.trim()) ?? 0) <= 0) ||
                  (outcome == 'lost' && reason.text.trim().isEmpty))
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || leadId == null) return;
    await _run(() async {
      await _db.rpc('mark_deal', params: {
        'p_lead_id': leadId,
        'p_outcome': outcome,
        if (outcome == 'won')
          'p_closing_amount': num.parse(amount.text.trim()),
        if (outcome == 'lost') 'p_lost_reason': reason.text.trim(),
      });
    }, outcome == 'won' ? 'Deal marked as Won' : 'Deal marked as Lost');
  }

  // -------------------------------------------------------- record payment
  Future<void> _addPayment(Map<String, dynamic> d) async {
    final amount = TextEditingController();
    final ref0 = TextEditingController();
    String method = 'bank_transfer';
    String type = 'advance';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Record payment'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(labelText: 'Amount *'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [
                    for (final t in const [
                      'advance', 'installment', 'final', 'other'
                    ])
                      DropdownMenuItem(value: t, child: Text(humanize(t))),
                  ],
                  onChanged: (v) => setS(() => type = v ?? type),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: [
                    for (final t in const [
                      'cash', 'bank_transfer', 'cheque', 'online', 'card', 'other'
                    ])
                      DropdownMenuItem(value: t, child: Text(humanize(t))),
                  ],
                  onChanged: (v) => setS(() => method = v ?? method),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ref0,
                  decoration:
                  const InputDecoration(labelText: 'Reference no (optional)'),
                ),
                const SizedBox(height: 8),
                Text('The Manager verifies the payment before it counts.',
                    style: TextStyle(
                        fontSize: 12, color: Theme.of(ctx).hintColor)),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: (num.tryParse(amount.text.trim()) ?? 0) <= 0
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await _db.from('payments').insert({
        'deal_id': d['id'],
        'amount': num.parse(amount.text.trim()),
        'payment_type': type,
        'method': method,
        if (ref0.text.trim().isNotEmpty) 'reference_no': ref0.text.trim(),
      });
    }, 'Payment sent to Manager for verification');
  }

  // ------------------------------------------------------------- handover
  Future<void> _handover(Map<String, dynamic> d, String? existingId) async {
    final scope = TextEditingController();
    final notes = TextEditingController();
    DateTime? deadline;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Project handover'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: scope,
                  maxLines: 3,
                  onChanged: (_) => setS(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Scope: what was sold? *'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(deadline == null
                      ? 'Deadline (optional)'
                      : dmy(deadline!.toIso8601String())),
                  onPressed: () async {
                    final x = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 14)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (x != null) setS(() => deadline = x);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Special instructions (optional)'),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: scope.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final body = {
      'scope_summary': scope.text.trim(),
      'status': 'submitted',
      if (deadline != null)
        'deadline': deadline!.toIso8601String().substring(0, 10),
      if (notes.text.trim().isNotEmpty)
        'special_instructions': notes.text.trim(),
    };
    await _run(() async {
      if (existingId != null) {
        await _db.from('project_handovers').update(body).eq('id', existingId);
      } else {
        await _db.from('project_handovers').insert({'deal_id': d['id'], ...body});
      }
    }, 'Handover sent to Manager');
  }

  // -------------------------------------------------------------- detail
  void _open(Map<String, dynamic> d) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final (label, color) = _status(d);
        final cur = d['currency'];
        final pays = _list(d['payments']);
        final hos = _list(d['project_handovers']);
        final ho = hos.isEmpty ? null : hos.first;
        final won = d['outcome'] == 'won';
        final total = toNum(d['closing_amount']);
        final rec = _received(d);
        final pend = _pendingPay(d);

        Widget kv(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(k, style: TextStyle(color: theme.hintColor))),
            Text(v,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          ]),
        );

        void close(VoidCallback f) {
          Navigator.pop(ctx);
          f();
        }

        return Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(d['deal_code']?.toString() ?? '',
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800))),
                    Pill(label, color),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close)),
                  ]),
                  Text(asMap(d['lead'])['business_name']?.toString() ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const Divider(height: 26),
                  if (won) ...[
                    kv('Deal value', money(total, cur), bold: true),
                    kv('Received (verified)', money(rec, cur)),
                    if (pend > 0)
                      kv('Waiting for verification', money(pend, cur)),
                    kv('Remaining', money(total - rec - pend, cur)),
                  ] else
                    kv('Reason', d['lost_reason']?.toString() ?? '-'),
                  if (d['verification_note'] != null &&
                      d['verification_note'].toString().isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Manager note: ${d['verification_note']}'),
                    ),
                  if (won) ...[
                    const Divider(height: 26),
                    Text('Payments',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    if (pays.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text('No payment recorded yet',
                            style: TextStyle(color: theme.hintColor)),
                      ),
                    for (final p in pays)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  '${money(p['amount'], cur)}  •  ${humanize(p['payment_type'].toString())}  •  ${dmy(p['paid_on'])}')),
                          Pill(
                              humanize(p['status'].toString()),
                              p['status'] == 'verified'
                                  ? AppColors.success
                                  : p['status'] == 'rejected'
                                  ? AppColors.danger
                                  : AppColors.orange),
                        ]),
                      ),
                    const Divider(height: 26),
                    Text('Project handover',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                          ho == null
                              ? 'Not submitted yet'
                              : humanize(ho['status'].toString()) +
                              (ho['verification_note'] != null
                                  ? ' — ${ho['verification_note']}'
                                  : ''),
                          style: TextStyle(color: theme.hintColor)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 42)),
                          onPressed: () => close(() => _addPayment(d)),
                          child: const Text('Record payment')),
                      if (ho == null || ho['status'] == 'rejected')
                        OutlinedButton(
                            onPressed: () => close(() =>
                                _handover(d, ho == null ? null : ho['id'] as String)),
                            child: Text(ho == null
                                ? 'Submit handover'
                                : 'Resubmit handover')),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    final async = ref.watch(dealsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => errorBox(e, () => ref.invalidate(dealsProvider)),
        data: (all) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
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
                            Text('Deals', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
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
                // Action Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 44)),
                        onPressed: _addDeal,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Deal'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Content
                Expanded(
                  child: all.isEmpty
                      ? emptyCard(context,
                      'No deals yet. When a lead is won or lost, tap "Add Deal".')
                      : _isCardView ? _buildGrid(all) : _buildList(all),
                ),
              ],
            ),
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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i]),
    );
  }

  Widget _listItem(Map<String, dynamic> d) {
    final (label, color) = _status(d);
    final won = d['outcome'] == 'won';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _open(d),
        title: Text(
            '${d['deal_code'] ?? ''}  •  ${asMap(d['lead'])['business_name'] ?? '-'}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(won
              ? '${money(d['closing_amount'], d['currency'])}  •  Received ${money(_received(d), d['currency'])}'
              : d['lost_reason']?.toString() ?? ''),
        ),
        trailing: Pill(label, color),
      ),
    );
  }

  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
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

  Widget _cardItem(Map<String, dynamic> d) {
    final (label, color) = _status(d);
    final won = d['outcome'] == 'won';
    final total = toNum(d['closing_amount']);
    final rec = _received(d);
    final remaining = total - rec - _pendingPay(d);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(d),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(d['deal_code']?.toString() ?? '',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                  Pill(label, color),
                ],
              ),
              const SizedBox(height: 4),
              Text(asMap(d['lead'])['business_name']?.toString() ?? '-',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              if (won) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Value: ${money(total, d['currency'])}', style: const TextStyle(fontSize: 12)),
                    Text('Rec: ${money(rec, d['currency'])}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const Spacer(),
                Text('Remaining: ${money(remaining, d['currency'])}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ] else
                Text(d['lost_reason']?.toString() ?? '', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor), maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}