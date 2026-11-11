import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../providers/quotation_providers.dart';

const _labels = {
  'draft': 'Draft',
  'pending_approval': 'Pending Approval',
  'approved': 'Approved',
  'sent': 'Sent',
  'viewed': 'Viewed',
  'negotiation': 'Negotiation',
  'accepted': 'Accepted',
  'rejected': 'Rejected',
  'expired': 'Expired',
};

Color _tone(String s) {
  switch (s) {
    case 'approved':
    case 'accepted':
      return AppColors.success;
    case 'rejected':
    case 'expired':
      return AppColors.danger;
    case 'pending_approval':
    case 'negotiation':
    case 'sent':
      return AppColors.orange;
    case 'viewed':
      return AppColors.cyan;
    default:
      return AppColors.lightMuted;
  }
}

String _money(dynamic v, [dynamic cur]) {
  final c = (cur ?? 'PKR').toString();
  return '${c == 'PKR' ? 'Rs.' : c} ${fmtNum(v)}';
}

String _date(dynamic v) {
  final p = (v?.toString() ?? '').split('-');
  if (p.length != 3) return '—';
  return '${p[2].substring(0, 2)}-${p[1]}-${p[0]}';
}

String _client(Map<String, dynamic> q) =>
    (asMap(q['lead'])['business_name'] ??
        asMap(q['client'])['business_name'] ??
        '-')
        .toString();

String _category(Map<String, dynamic> q) {
  final codes = <String>{};
  for (final i in asList(q['quotation_items'])) {
    final c = asMap(i)['service_code'];
    if (c != null) codes.add(humanize(c.toString()));
  }
  if (codes.isEmpty) return 'Custom';
  return codes.length == 1 ? codes.first : '${codes.first} +${codes.length - 1}';
}

class _Pill extends StatelessWidget {
  const _Pill(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final c = _tone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(_labels[status] ?? humanize(status),
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class QuotationsPage extends ConsumerStatefulWidget {
  const QuotationsPage({super.key, this.canDecide = false});
  final bool canDecide;

  @override
  ConsumerState<QuotationsPage> createState() => _QuotationsPageState();
}

class _QuotationsPageState extends ConsumerState<QuotationsPage> {
  late String _filter;
  final _search = TextEditingController();
  bool _isCardView = true;

  SupabaseClient get _db => Supabase.instance.client;

  static const _chips = <(String, String, Set<String>)>[
    ('all', 'All', {}),
    ('draft', 'Draft', {'draft'}),
    ('pending', 'Pending Approval', {'pending_approval'}),
    ('approved', 'Approved', {'approved'}),
    ('sent', 'Sent', {'sent', 'viewed'}),
    ('negotiation', 'Negotiation', {'negotiation'}),
    ('accepted', 'Accepted', {'accepted'}),
    ('closed', 'Rejected / Expired', {'rejected', 'expired'}),
  ];

  @override
  void initState() {
    super.initState();
    _filter = NavBus.takeFilter('Quotations') ?? 'all';
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t), backgroundColor: bad ? AppColors.danger : null));
  }

  Future<bool> _run(Future<void> Function() f, String ok) async {
    try {
      await f();
      ref.invalidate(quotationsProvider);
      _msg(ok);
      return true;
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    } catch (e) {
      _msg(e.toString(), bad: true);
    }
    return false;
  }

  Future<void> _setStatus(String id, String status, String ok) =>
      _run(() async {
        await _db.from('quotations').update({'status': status}).eq('id', id);
      }, ok);

  Future<void> _decide(String id, bool approve) async {
    String? note;
    if (!approve) {
      final c = TextEditingController();
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Return for changes'),
          content: SizedBox(
            width: 380,
            child: TextField(
                controller: c,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'What must the Agent change? *')),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Return')),
          ],
        ),
      );
      if (go != true) return;
      note = c.text.trim();
      if (note.isEmpty) {
        _msg('Write what must be changed', bad: true);
        return;
      }
    }
    await _run(() async {
      await _db.rpc('decide_quotation',
          params: {'p_id': id, 'p_approve': approve, 'p_note': note});
    }, approve ? 'Quotation approved' : 'Returned to the Agent');
  }

  Future<void> _open(Map<String, dynamic> q) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final status = q['status'].toString();
        final items = asList(q['quotation_items'])
            .map((e) => asMap(e))
            .toList()
          ..sort((a, b) =>
              toNum(a['sort_order']).compareTo(toNum(b['sort_order'])));
        final theme = Theme.of(ctx);
        final cur = q['currency'];

        Widget kv(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(
                child: Text(k, style: TextStyle(color: theme.hintColor))),
            Text(v,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          ]),
        );

        Widget action(String label, VoidCallback f,
            {bool filled = false, Color? color}) =>
            filled
                ? FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    backgroundColor: color),
                onPressed: () {
                  Navigator.pop(ctx);
                  f();
                },
                child: Text(label))
                : OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  f();
                },
                child: Text(label));

        final id = q['id'] as String;
        final actions = <Widget>[];
        if (widget.canDecide) {
          if (status == 'pending_approval') {
            actions.add(action('Approve', () => _decide(id, true), filled: true));
            actions.add(action('Return for changes', () => _decide(id, false)));
          }
        } else {
          if (status == 'draft') {
            actions.add(action(
                'Submit for approval',
                    () => _run(() async {
                  await _db.rpc('submit_quotation', params: {'p_id': id});
                }, 'Sent to Manager for approval'),
                filled: true));
          }
          if (status == 'approved') {
            actions.add(action('Mark as sent',
                    () => _setStatus(id, 'sent', 'Marked as sent'),
                filled: true));
          }
          if (status == 'sent' ||
              status == 'viewed' ||
              status == 'negotiation') {
            if (status == 'sent') {
              actions.add(action('Client viewed',
                      () => _setStatus(id, 'viewed', 'Marked as viewed')));
            }
            if (status != 'negotiation') {
              actions.add(action('Negotiation',
                      () => _setStatus(id, 'negotiation', 'Marked as negotiation')));
            }
            actions.add(action('Accepted',
                    () => _setStatus(id, 'accepted', 'Marked as accepted'),
                filled: true, color: AppColors.success));
            actions.add(action('Rejected',
                    () => _setStatus(id, 'rejected', 'Marked as rejected')));
            actions.add(action('Expired',
                    () => _setStatus(id, 'expired', 'Marked as expired')));
          }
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
                        child: Text(q['quotation_code']?.toString() ?? '',
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800))),
                    _Pill(status),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close)),
                  ]),
                  Text(q['title'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                      '${_client(q)}  •  ${_category(q)}  •  Revision ${q['revision_no']}',
                      style: TextStyle(color: theme.hintColor)),
                  if (widget.canDecide && asMap(q['agent'])['full_name'] != null)
                    Text('Agent: ${asMap(q['agent'])['full_name']}',
                        style: TextStyle(color: theme.hintColor)),
                  if (q['review_note'] != null &&
                      q['review_note'].toString().isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.orange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Manager note: ${q['review_note']}'),
                    ),
                  const Divider(height: 28),
                  if (items.isEmpty)
                    Text('No items', style: TextStyle(color: theme.hintColor)),
                  for (final i in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Expanded(
                            child: Text(
                                '${i['description']}  ×${fmtNum(i['quantity'])}')),
                        Text(_money(i['line_total'], cur),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  const Divider(height: 28),
                  kv('Subtotal', _money(q['subtotal'], cur)),
                  if (toNum(q['discount_amount']) > 0)
                    kv('Discount', '- ${_money(q['discount_amount'], cur)}'),
                  if (toNum(q['tax_amount']) > 0)
                    kv('Tax (${q['tax_rate']}%)', _money(q['tax_amount'], cur)),
                  kv('Total', _money(q['total'], cur), bold: true),
                  const SizedBox(height: 10),
                  kv('Valid until', _date(q['valid_until'])),
                  if (q['payment_terms'] != null &&
                      q['payment_terms'].toString().isNotEmpty)
                    kv('Payment terms', q['payment_terms'].toString()),
                  if (q['notes'] != null && q['notes'].toString().isNotEmpty)
                    kv('Notes', q['notes'].toString()),
                  if (status == 'pending_approval' && !widget.canDecide)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text('Waiting for Manager approval.',
                          style: TextStyle(color: theme.hintColor)),
                    ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Wrap(spacing: 8, runSpacing: 8, children: actions),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quotationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.danger),
              const SizedBox(height: 8),
              Text(e.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: () => ref.invalidate(quotationsProvider),
                  child: const Text('Retry')),
            ]),
          ),
        ),
        data: (all) {
          final set =
              _chips.firstWhere((c) => c.$1 == _filter, orElse: () => _chips[0]).$3;
          final q = _search.text.trim().toLowerCase();
          final list = all.where((x) {
            if (set.isNotEmpty && !set.contains(x['status'])) return false;
            if (q.isEmpty) return true;
            return [x['quotation_code'], x['title'], _client(x), _category(x)]
                .any((v) => (v?.toString().toLowerCase() ?? '').contains(q));
          }).toList();

          int count(Set<String> s) =>
              s.isEmpty ? all.length : all.where((x) => s.contains(x['status'])).length;

          return Center(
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
                              Text('Quotations', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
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
                  // Search & Chips
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                          hintText: 'Search quote number, client or category',
                          prefixIcon: Icon(Icons.search)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      for (final c in _chips)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${c.$2} (${count(c.$3)})'),
                            selected: _filter == c.$1,
                            onSelected: (_) => setState(() => _filter = c.$1),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  // Content
                  Expanded(
                    child: list.isEmpty
                        ? Center(
                      child: Text(
                          all.isEmpty
                              ? 'No quotations yet. Use the + button to create one.'
                              : 'No quotation matches your filter.',
                          style: TextStyle(color: theme.hintColor)),
                    )
                        : _isCardView ? _buildGrid(list) : _buildList(list),
                  ),
                ],
              ),
            ),
          );
        },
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

  Widget _listItem(Map<String, dynamic> q) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => _open(q),
        title: Text('${q['quotation_code'] ?? ''}  •  ${_client(q)}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
              '${_category(q)}  •  ${_money(q['total'], q['currency'])}  •  Valid ${_date(q['valid_until'])}'),
        ),
        trailing: _Pill(q['status'].toString()),
      ),
    );
  }

  Widget _buildGrid(List<Map<String, dynamic>> list) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisExtent: 140,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i]),
    );
  }

  Widget _cardItem(Map<String, dynamic> q) {
    final status = q['status'].toString();
    final cur = q['currency'];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(q),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(q['quotation_code']?.toString() ?? '',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                  _Pill(status),
                ],
              ),
              const SizedBox(height: 4),
              Text(_client(q), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_money(q['total'], cur), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Valid ${_date(q['valid_until'])}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}