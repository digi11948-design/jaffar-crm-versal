import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/quotation_providers.dart';
import '../../providers/theme_provider.dart';

const Map<String, String> _labels = {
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

  RealtimeChannel? _channel;
  Timer? _debounce;

  SupabaseClient get _db => Supabase.instance.client;

  // Har build par current theme se hi colors lete hain.
  ThemeModel get theme => AppThemes.current;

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

    // Realtime: quotations table badle to list khud refresh ho.
    _channel = _db.channel('quotations-live')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'quotations',
        callback: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), () {
            if (mounted) ref.invalidate(quotationsProvider);
          });
        },
      )
      ..subscribe();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    final ch = _channel;
    if (ch != null) _db.removeChannel(ch);
    _search.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------
  void _msg(String t, {bool bad = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bad ? theme.dangerColor : theme.glassBg,
        content: Text(t, style: theme.textTheme.bodyMedium?.copyWith(color: bad ? Colors.white : null)),
      ),
    );
  }

  Color _tone(String s) {
    switch (s) {
      case 'approved':
      case 'accepted':
        return theme.successColor;
      case 'rejected':
      case 'expired':
        return theme.dangerColor;
      case 'pending_approval':
      case 'negotiation':
      case 'sent':
        return theme.goldLight;
      case 'viewed':
        return theme.primaryColor;
      default:
        return theme.textMuted;
    }
  }

  String _client(Map<String, dynamic> q) => (asMap(q['lead'])['business_name'] ??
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

  String _status(Map<String, dynamic> q) => (q['status'] ?? 'draft').toString();

  bool _isPkr(Map<String, dynamic> q) {
    final c = q['currency']?.toString();
    return c == null || c.isEmpty || c == 'PKR';
  }

  Widget _pill(String status) {
    final c = _tone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Text(
        _labels[status] ?? humanize(status),
        style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIONS (database)
  // ---------------------------------------------------------------------------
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

  Future<void> _setStatus(String id, String status, String ok) => _run(() async {
    await _db.from('quotations').update({'status': status}).eq('id', id);
  }, ok);

  Future<void> _decide(String id, bool approve) async {
    String? note;
    if (!approve) {
      final c = TextEditingController();
      String? error;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            backgroundColor: theme.glassBg,
            title: Text('Return for changes', style: theme.textTheme.titleLarge),
            content: SizedBox(
              width: 380,
              child: TextField(
                controller: c,
                maxLines: 3,
                autofocus: true,
                style: theme.textTheme.bodyMedium,
                onChanged: (_) {
                  if (error != null) setLocal(() => error = null);
                },
                decoration: InputDecoration(
                  labelText: 'What must the Agent change? *',
                  labelStyle: TextStyle(color: theme.textMuted),
                  errorText: error,
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.borderColor)),
                  focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.primaryColor)),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel', style: TextStyle(color: theme.textMuted)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (c.text.trim().isEmpty) {
                    setLocal(() => error = 'Write what must be changed');
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: const Text('Return'),
              ),
            ],
          ),
        ),
      );
      if (go != true) return;
      note = c.text.trim();
    }
    await _run(() async {
      await _db.rpc('decide_quotation', params: {'p_id': id, 'p_approve': approve, 'p_note': note});
    }, approve ? 'Quotation approved' : 'Returned to the Agent');
  }

  // ---------------------------------------------------------------------------
  // DETAIL DIALOG
  // ---------------------------------------------------------------------------
  Future<void> _open(Map<String, dynamic> q) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final status = _status(q);
        final items = asList(q['quotation_items']).map((e) => asMap(e)).toList()
          ..sort((a, b) => toNum(a['sort_order']).compareTo(toNum(b['sort_order'])));
        final cur = q['currency'];
        final id = q['id'].toString();

        Widget kv(String k, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(child: Text(k, style: TextStyle(color: theme.textMuted))),
              Text(
                v,
                style: TextStyle(
                  color: theme.textMain,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        );

        Widget action(String label, VoidCallback f, {bool filled = false, Color? color}) {
          void go() {
            Navigator.pop(ctx);
            f();
          }

          return filled
              ? FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              backgroundColor: color ?? theme.primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: go,
            child: Text(label),
          )
              : OutlinedButton(
            onPressed: go,
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.primaryColor,
              side: BorderSide(color: theme.borderColor),
            ),
            child: Text(label),
          );
        }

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
              filled: true,
            ));
          }
          if (status == 'approved') {
            actions.add(action('Mark as sent', () => _setStatus(id, 'sent', 'Marked as sent'), filled: true));
          }
          if (status == 'sent' || status == 'viewed' || status == 'negotiation') {
            if (status == 'sent') {
              actions.add(action('Client viewed', () => _setStatus(id, 'viewed', 'Marked as viewed')));
            }
            if (status != 'negotiation') {
              actions.add(action('Negotiation', () => _setStatus(id, 'negotiation', 'Marked as negotiation')));
            }
            actions.add(action(
              'Accepted',
                  () => _setStatus(id, 'accepted', 'Marked as accepted'),
              filled: true,
              color: theme.successColor,
            ));
            actions.add(action('Rejected', () => _setStatus(id, 'rejected', 'Marked as rejected')));
            actions.add(action('Expired', () => _setStatus(id, 'expired', 'Marked as expired')));
          }
        }

        final reviewNote = q['review_note']?.toString() ?? '';
        final agentName = asMap(q['agent'])['full_name'];

        return Dialog(
          backgroundColor: theme.glassBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (q['quotation_code'] ?? '').toString(),
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      _pill(status),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close, color: theme.textMuted),
                      ),
                    ],
                  ),
                  Text(
                    (q['title'] ?? '').toString(),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_client(q)}  •  ${_category(q)}  •  Revision ${q['revision_no'] ?? 1}',
                    style: TextStyle(color: theme.textMuted),
                  ),
                  if (widget.canDecide && agentName != null)
                    Text('Agent: $agentName', style: TextStyle(color: theme.textMuted)),
                  if (reviewNote.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.goldLight.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Manager note: $reviewNote', style: TextStyle(color: theme.goldLight)),
                    ),
                  Divider(height: 28, color: theme.borderColor),
                  if (items.isEmpty) Text('No items', style: TextStyle(color: theme.textMuted)),
                  for (final i in items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${i['description']}  ×${fmtNum(i['quantity'])}',
                              style: TextStyle(color: theme.textMain),
                            ),
                          ),
                          Text(
                            money(i['line_total'], cur),
                            style: TextStyle(color: theme.textMain, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  Divider(height: 28, color: theme.borderColor),
                  kv('Subtotal', money(q['subtotal'], cur)),
                  if (toNum(q['discount_amount']) > 0) kv('Discount', '- ${money(q['discount_amount'], cur)}'),
                  if (toNum(q['tax_amount']) > 0) kv('Tax (${q['tax_rate']}%)', money(q['tax_amount'], cur)),
                  kv('Total', money(q['total'], cur), bold: true),
                  const SizedBox(height: 10),
                  kv('Valid until', dmy(q['valid_until'])),
                  if ((q['payment_terms'] ?? '').toString().isNotEmpty)
                    kv('Payment terms', q['payment_terms'].toString()),
                  if ((q['notes'] ?? '').toString().isNotEmpty) kv('Notes', q['notes'].toString()),
                  if (status == 'pending_approval' && !widget.canDecide)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text('Waiting for Manager approval.', style: TextStyle(color: theme.textMuted)),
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

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);
    final async = ref.watch(quotationsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: async.when(
          loading: () => Center(child: CircularProgressIndicator(color: theme.primaryColor)),
          error: (e, _) => _buildError(e),
          data: (all) {
            final set = _chips.firstWhere((c) => c.$1 == _filter, orElse: () => _chips[0]).$3;
            final query = _search.text.trim().toLowerCase();

            final list = all.where((x) {
              if (set.isNotEmpty && !set.contains(x['status'])) return false;
              if (query.isEmpty) return true;
              return [x['quotation_code'], x['title'], _client(x), _category(x)]
                  .any((v) => (v?.toString().toLowerCase() ?? '').contains(query));
            }).toList();

            int count(Set<String> s) =>
                s.isEmpty ? all.length : all.where((x) => s.contains(x['status'])).length;

            // KPI
            final pending = all.where((x) => x['status'] == 'pending_approval').length;
            final accepted = all.where((x) => x['status'] == 'accepted').length;
            const openStatuses = {'approved', 'sent', 'viewed', 'negotiation'};
            final openValue = all
                .where((x) => openStatuses.contains(x['status']) && _isPkr(x))
                .fold<double>(0, (s, x) => s + toNum(x['total']).toDouble());

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildStats(all.length, pending, accepted, openValue),
                const SizedBox(height: 24),
                _buildSearch(),
                const SizedBox(height: 12),
                _buildToolbar(count),
                const SizedBox(height: 16),
                AppPanel(
                  title: 'Quotations',
                  headerIcon: Icons.request_quote,
                  headerGradient: theme.orangeGrad,
                  headerTrailing: Text(
                    '${list.length} of ${all.length}',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                  child: list.isEmpty
                      ? _buildEmpty(all.isEmpty)
                      : (_isCardView ? _buildCards(list) : _buildRows(list)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER / KPI / TOOLBAR
  // ---------------------------------------------------------------------------
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: theme.primaryColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quotations', style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            widget.canDecide
                ? 'Review, approve or return quotations from your team.'
                : 'Create, submit and track your quotations.',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(int total, int pending, int accepted, double openValue) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Quotations',
          value: '$total',
          icon: Icons.request_quote,
          gradient: theme.blueGrad,
          trendText: 'All statuses',
        ),
        AppKpiCard(
          title: 'Pending Approval',
          value: '$pending',
          icon: Icons.pending_actions,
          gradient: theme.orangeGrad,
          trendText: 'Waiting for manager',
        ),
        AppKpiCard(
          title: 'Accepted',
          value: '$accepted',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'Client said yes',
        ),
        AppKpiCard(
          title: 'Open Pipeline',
          value: fmtPkrShort(openValue),
          icon: Icons.trending_up,
          gradient: theme.purpleGrad,
          trendText: 'Approved to negotiation (PKR)',
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: 'Search quote number, client or category',
        hintStyle: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
        prefixIcon: Icon(Icons.search, color: theme.textMuted),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
          icon: Icon(Icons.close, color: theme.textMuted, size: 18),
          onPressed: () {
            _search.clear();
            setState(() {});
          },
        ),
        filled: true,
        fillColor: theme.glassBg,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.primaryColor),
        ),
      ),
    );
  }

  Widget _buildToolbar(int Function(Set<String>) count) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in _chips) _chip(c.$1, '${c.$2} (${count(c.$3)})'),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: theme.glassBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.borderColor),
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
    );
  }

  Widget _chip(String key, String label) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = key),
        selectedColor: theme.primaryColor.withValues(alpha: 0.2),
        backgroundColor: theme.glassBg,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? theme.primaryColor : theme.textMuted,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: selected ? theme.primaryColor : theme.borderColor),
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
          color: active ? theme.primaryColor.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: active ? theme.primaryColor : theme.textMuted),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STATES
  // ---------------------------------------------------------------------------
  Widget _buildEmpty(bool noQuotesAtAll) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          noQuotesAtAll ? 'No quotations yet.' : 'No quotation matches your filter.',
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted),
        ),
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: theme.dangerColor),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(quotationsProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARD VIEW (Wrap - koi fixed height nahi)
  // ---------------------------------------------------------------------------
  Widget _buildCards(List<Map<String, dynamic>> list) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = 14;
        final double w = constraints.maxWidth;
        final int cols = w >= 900 ? 3 : (w >= 560 ? 2 : 1);
        final double cardWidth = (w - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final q in list) SizedBox(width: cardWidth, child: _buildCardItem(q)),
          ],
        );
      },
    );
  }

  Widget _buildCardItem(Map<String, dynamic> q) {
    final status = _status(q);
    final title = (q['title'] ?? '').toString();
    final agent = widget.canDecide ? asMap(q['agent'])['full_name']?.toString() : null;

    return AppCard(
      onTap: () => _open(q),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (q['quotation_code'] ?? '').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              _pill(status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _client(q),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  money(q['total'], q['currency']),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.goldLight,
                  ),
                ),
              ),
              Text(
                'Valid ${dmy(q['valid_until'])}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [_category(q), if (agent != null) agent].join('  •  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LIST VIEW
  // ---------------------------------------------------------------------------
  Widget _buildRows(List<Map<String, dynamic>> list) {
    return Column(
      children: [
        for (var i = 0; i < list.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildRowItem(list[i]),
        ],
      ],
    );
  }

  Widget _buildRowItem(Map<String, dynamic> q) {
    return AppCard(
      onTap: () => _open(q),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${q['quotation_code'] ?? ''}  •  ${_client(q)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_category(q)}  •  ${money(q['total'], q['currency'])}  •  Valid ${dmy(q['valid_until'])}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _pill(_status(q)),
        ],
      ),
    );
  }
}