import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/workspace_providers.dart';

// =====================================================================
// Helpers (data / status)
// =====================================================================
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

/// won / awaiting / lost / rejected
String _bucket(Map<String, dynamic> d) {
  if (d['outcome'] == 'lost') return 'lost';
  switch (d['verification_status']) {
    case 'verified':
      return 'won';
    case 'rejected':
      return 'rejected';
    default:
      return 'awaiting';
  }
}

(String, Color) _status(Map<String, dynamic> d) {
  final theme = AppThemes.current;
  switch (_bucket(d)) {
    case 'lost':
      return ('Lost', theme.dangerColor);
    case 'rejected':
      return ('Rejected', theme.dangerColor);
    case 'won':
      return ('Won', theme.successColor);
    default:
      return ('Won · awaiting Manager', theme.goldLight);
  }
}

/// 1500000 -> "Rs. 1.50M", 12300 -> "Rs. 12.3K", 800 -> "Rs. 800"
String _short(num n) {
  if (n >= 1000000) return 'Rs. ${(n / 1000000).toStringAsFixed(2)}M';
  if (n >= 1000) return 'Rs. ${(n / 1000).toStringAsFixed(1)}K';
  return 'Rs. ${n.toStringAsFixed(0)}';
}

// =====================================================================
// PAGE
// =====================================================================
class DealsPage extends ConsumerStatefulWidget {
  const DealsPage({super.key});

  @override
  ConsumerState<DealsPage> createState() => _DealsPageState();
}

class _DealsPageState extends ConsumerState<DealsPage> {
  bool _isCardView = true;
  String _filter = 'all';
  SupabaseClient get _db => Supabase.instance.client;

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t),
      backgroundColor: bad ? AppThemes.current.dangerColor : null,
    ));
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
    final theme = AppThemes.current;
    final tt = theme.textTheme;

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
          backgroundColor: theme.glassBg,
          title: Text('Add deal', style: tt.titleLarge),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DropdownButtonFormField<String>(
                  initialValue: leadId,
                  isExpanded: true,
                  dropdownColor: theme.glassBg,
                  decoration: const InputDecoration(labelText: 'Lead *'),
                  items: [
                    for (final l in leads)
                      DropdownMenuItem(
                        value: l['id'] as String,
                        child: Text(l['business_name'].toString(), overflow: TextOverflow.ellipsis),
                      ),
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
                    style: tt.bodyMedium,
                    decoration: const InputDecoration(labelText: 'Closing amount (PKR) *'),
                  )
                else
                  TextField(
                    controller: reason,
                    maxLines: 2,
                    onChanged: (_) => setS(() {}),
                    style: tt.bodyMedium,
                    decoration: const InputDecoration(labelText: 'Why was it lost? *'),
                  ),
                const SizedBox(height: 8),
                Text('The Manager verifies every deal before it is final.', style: tt.bodySmall),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: (leadId == null ||
                  (outcome == 'won' && (num.tryParse(amount.text.trim()) ?? 0) <= 0) ||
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
        if (outcome == 'won') 'p_closing_amount': num.parse(amount.text.trim()),
        if (outcome == 'lost') 'p_lost_reason': reason.text.trim(),
      });
    }, outcome == 'won' ? 'Deal marked as Won' : 'Deal marked as Lost');
  }

  // -------------------------------------------------------- record payment
  Future<void> _addPayment(Map<String, dynamic> d) async {
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final amount = TextEditingController();
    final ref0 = TextEditingController();
    String method = 'bank_transfer';
    String type = 'advance';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: theme.glassBg,
          title: Text('Record payment', style: tt.titleLarge),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setS(() {}),
                  style: tt.bodyMedium,
                  decoration: const InputDecoration(labelText: 'Amount *'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  dropdownColor: theme.glassBg,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: [
                    for (final t in const ['advance', 'installment', 'final', 'other'])
                      DropdownMenuItem(value: t, child: Text(humanize(t))),
                  ],
                  onChanged: (v) => setS(() => type = v ?? type),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: method,
                  dropdownColor: theme.glassBg,
                  decoration: const InputDecoration(labelText: 'Method'),
                  items: [
                    for (final t in const ['cash', 'bank_transfer', 'cheque', 'online', 'card', 'other'])
                      DropdownMenuItem(value: t, child: Text(humanize(t))),
                  ],
                  onChanged: (v) => setS(() => method = v ?? method),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ref0,
                  style: tt.bodyMedium,
                  decoration: const InputDecoration(labelText: 'Reference no (optional)'),
                ),
                const SizedBox(height: 8),
                Text('The Manager verifies the payment before it counts.', style: tt.bodySmall),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: (num.tryParse(amount.text.trim()) ?? 0) <= 0 ? null : () => Navigator.pop(ctx, true),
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
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final scope = TextEditingController();
    final notes = TextEditingController();
    DateTime? deadline;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: theme.glassBg,
          title: Text('Project handover', style: tt.titleLarge),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                  controller: scope,
                  maxLines: 3,
                  onChanged: (_) => setS(() {}),
                  style: tt.bodyMedium,
                  decoration: const InputDecoration(labelText: 'Scope: what was sold? *'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: Icon(Icons.event, color: theme.tealHighlight),
                  label: Text(
                    deadline == null ? 'Deadline (optional)' : dmy(deadline!.toIso8601String()),
                    style: TextStyle(color: theme.tealHighlight),
                  ),
                  style: OutlinedButton.styleFrom(side: BorderSide(color: theme.borderColor)),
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
                  style: tt.bodyMedium,
                  decoration: const InputDecoration(labelText: 'Special instructions (optional)'),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: scope.text.trim().isEmpty ? null : () => Navigator.pop(ctx, true),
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
      if (deadline != null) 'deadline': deadline!.toIso8601String().substring(0, 10),
      if (notes.text.trim().isNotEmpty) 'special_instructions': notes.text.trim(),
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
        final theme = AppThemes.current;
        final tt = theme.textTheme;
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
            Expanded(child: Text(k, style: tt.bodySmall)),
            Text(v, style: tt.bodyMedium?.copyWith(fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          ]),
        );

        void close(VoidCallback f) {
          Navigator.pop(ctx);
          f();
        }

        return Dialog(
          backgroundColor: theme.glassBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: theme.borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Gradient header
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
                  decoration: BoxDecoration(gradient: won ? theme.greenGrad : theme.orangeGrad),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d['deal_code']?.toString() ?? '',
                              style: tt.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                          Text(
                            asMap(d['lead'])['business_name']?.toString() ?? '-',
                            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Pill(label, color),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ]),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (won) ...[
                          kv('Deal value', money(total, cur), bold: true),
                          kv('Received (verified)', money(rec, cur)),
                          if (pend > 0) kv('Waiting for verification', money(pend, cur)),
                          kv('Remaining', money(total - rec - pend, cur)),
                        ] else
                          kv('Reason', d['lost_reason']?.toString() ?? '-'),
                        if (d['verification_note'] != null && d['verification_note'].toString().isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.goldLight.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: theme.goldLight.withValues(alpha: 0.3)),
                            ),
                            child: Text('Manager note: ${d['verification_note']}', style: tt.bodyMedium),
                          ),
                        if (won) ...[
                          Divider(color: theme.borderColor, height: 26),
                          Text('Payments', style: tt.titleSmall),
                          if (pays.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text('No payment recorded yet', style: tt.bodySmall),
                            ),
                          for (final p in pays)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(children: [
                                Expanded(
                                  child: Text(
                                    '${money(p['amount'], cur)}  •  ${humanize(p['payment_type'].toString())}  •  ${dmy(p['paid_on'])}',
                                    style: tt.bodyMedium,
                                  ),
                                ),
                                Pill(
                                  humanize(p['status'].toString()),
                                  p['status'] == 'verified'
                                      ? theme.successColor
                                      : p['status'] == 'rejected'
                                      ? theme.dangerColor
                                      : theme.goldLight,
                                ),
                              ]),
                            ),
                          Divider(color: theme.borderColor, height: 26),
                          Text('Project handover', style: tt.titleSmall),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              ho == null
                                  ? 'Not submitted yet'
                                  : humanize(ho['status'].toString()) +
                                  (ho['verification_note'] != null ? ' — ${ho['verification_note']}' : ''),
                              style: tt.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            FilledButton(
                              style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                              onPressed: () => close(() => _addPayment(d)),
                              child: const Text('Record payment'),
                            ),
                            if (ho == null || ho['status'] == 'rejected')
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(side: BorderSide(color: theme.tealHighlight)),
                                onPressed: () => close(() => _handover(d, ho == null ? null : ho['id'] as String)),
                                child: Text(
                                  ho == null ? 'Submit handover' : 'Resubmit handover',
                                  style: TextStyle(color: theme.tealHighlight),
                                ),
                              ),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------- build
  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final async = ref.watch(dealsProvider);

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
                    padding: const EdgeInsets.all(60),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (e, _) => errorBox(e, () => ref.invalidate(dealsProvider)),
                  data: (all) {
                    final filtered = _filter == 'all' ? all : all.where((d) => _bucket(d) == _filter).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatsGrid(all, theme),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Deals (${filtered.length})',
                          headerIcon: Icons.handshake_outlined,
                          headerGradient: theme.purpleGrad,
                          headerTrailing: _buildViewToggle(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildFilterTabs(all, theme),
                              const SizedBox(height: 16),
                              if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Center(
                                    child: Text(
                                      all.isEmpty
                                          ? 'No deals yet. When a lead is won or lost, tap "Add Deal".'
                                          : 'No deals in this filter.',
                                      textAlign: TextAlign.center,
                                      style: tt.bodyLarge?.copyWith(color: theme.textMuted),
                                    ),
                                  ),
                                )
                              else if (_isCardView)
                                _buildGrid(filtered, theme)
                              else
                                _buildList(filtered, theme),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HEADER (gradient banner + Add Deal)
  // ---------------------------------------------------------------------
  Widget _buildHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: theme.blueGrad.colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Deals', style: tt.headlineMedium?.copyWith(color: Colors.white)),
                const SizedBox(height: 2),
                Text(
                  'Track won and lost deals, payments and project handovers.',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _addDeal,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Deal'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: theme.blueGrad.colors.last,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(List<Map<String, dynamic>> all, ThemeModel theme) {
    final wonDeals = all.where((d) => _bucket(d) == 'won').toList();
    final num wonValue = wonDeals.fold<num>(0, (s, d) => s + toNum(d['closing_amount']));
    final num receivedTotal = wonDeals.fold<num>(0, (s, d) => s + _received(d));
    final int awaiting = all.where((d) => _bucket(d) == 'awaiting').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(title: 'Total Deals', value: '${all.length}', icon: Icons.handshake_outlined, gradient: theme.blueGrad),
        AppKpiCard(title: 'Won Value', value: _short(wonValue), icon: Icons.emoji_events_outlined, gradient: theme.greenGrad),
        AppKpiCard(title: 'Received', value: _short(receivedTotal), icon: Icons.account_balance_wallet_outlined, gradient: theme.purpleGrad),
        AppKpiCard(title: 'Awaiting Verification', value: '$awaiting', icon: Icons.hourglass_top, gradient: theme.orangeGrad),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // FILTER TABS + VIEW TOGGLE
  // ---------------------------------------------------------------------
  Widget _buildFilterTabs(List<Map<String, dynamic>> all, ThemeModel theme) {
    final tt = theme.textTheme;
    final tabs = <(String, String)>[
      ('all', 'All'),
      ('won', 'Won'),
      ('awaiting', 'Awaiting'),
      ('lost', 'Lost'),
      ('rejected', 'Rejected'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tabs.map((t) {
        final isActive = _filter == t.$1;
        final count = t.$1 == 'all' ? all.length : all.where((d) => _bucket(d) == t.$1).length;
        return InkWell(
          onTap: () => setState(() => _filter = t.$1),
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isActive ? theme.tealHighlight : theme.surfaceSubtle,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isActive ? theme.tealHighlight : theme.borderColor),
            ),
            child: Text(
              '${t.$2} ($count)',
              style: tt.bodyMedium?.copyWith(
                color: isActive ? Colors.white : theme.textMuted,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleBtn(Icons.view_list, !_isCardView, () => setState(() => _isCardView = false)),
          _toggleBtn(Icons.grid_view, _isCardView, () => setState(() => _isCardView = true)),
        ],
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
          color: active ? Colors.white.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? Colors.white : Colors.white.withValues(alpha: 0.6)),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // LIST VIEW
  // ---------------------------------------------------------------------
  Widget _buildList(List<Map<String, dynamic>> list, ThemeModel theme) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _listItem(list[i], theme),
    );
  }

  Widget _listItem(Map<String, dynamic> d, ThemeModel theme) {
    final tt = theme.textTheme;
    final (label, color) = _status(d);
    final won = d['outcome'] == 'won';

    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: ListTile(
        onTap: () => _open(d),
        title: Text(
          '${d['deal_code'] ?? ''}  •  ${asMap(d['lead'])['business_name'] ?? '-'}',
          style: tt.titleSmall,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            won
                ? '${money(d['closing_amount'], d['currency'])}  •  Received ${money(_received(d), d['currency'])}'
                : d['lost_reason']?.toString() ?? '',
            style: tt.bodySmall,
          ),
        ),
        trailing: Pill(label, color),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // GRID VIEW
  // ---------------------------------------------------------------------
  Widget _buildGrid(List<Map<String, dynamic>> list, ThemeModel theme) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 160,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i], theme),
    );
  }

  Widget _cardItem(Map<String, dynamic> d, ThemeModel theme) {
    final tt = theme.textTheme;
    final (label, color) = _status(d);
    final won = d['outcome'] == 'won';
    final total = toNum(d['closing_amount']);
    final rec = _received(d);
    final remaining = total - rec - _pendingPay(d);

    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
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
                    child: Text(
                      d['deal_code']?.toString() ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Pill(label, color),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                asMap(d['lead'])['business_name']?.toString() ?? '-',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (won) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: Text('Value: ${money(total, d['currency'])}', style: tt.bodySmall, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    Flexible(child: Text('Rec: ${money(rec, d['currency'])}', style: tt.bodySmall, overflow: TextOverflow.ellipsis)),
                  ],
                ),
                const Spacer(),
                Text(
                  'Remaining: ${money(remaining, d['currency'])}',
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: theme.tealHighlight),
                ),
              ] else
                Text(
                  d['lost_reason']?.toString() ?? '',
                  style: tt.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
    );
  }
}