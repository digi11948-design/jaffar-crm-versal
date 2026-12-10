import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/followup_providers.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';
import '../leads/lead_detail_screen.dart';

class FollowUpsPage extends ConsumerStatefulWidget {
  const FollowUpsPage({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<FollowUpsPage> createState() => _FollowUpsPageState();
}

class _FollowUpsPageState extends ConsumerState<FollowUpsPage> {
  static const Map<String, String> _tabs = {
    'all': 'Open',
    'overdue': 'Overdue',
    'today': 'Today',
    'upcoming': 'Upcoming',
    'completed': 'Completed',
  };

  static const Map<String, String> _bucketLabels = {
    'overdue': 'Overdue',
    'today': 'Due today',
    'upcoming': 'Upcoming',
    'completed': 'Completed',
  };

  String _tab = 'all';
  bool _isCardView = true;

  SupabaseClient get _db => Supabase.instance.client;

  // Har build par current theme se hi colors lete hain.
  ThemeModel get theme => AppThemes.current;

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

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _bucket(Map<String, dynamic> f) {
    if (f['status'] == 'completed') return 'completed';
    if (f['status'] != 'pending') return 'other';
    final dueStr = f['due_at']?.toString();
    if (dueStr == null) return 'other';
    final due = DateTime.tryParse(dueStr)?.toLocal();
    if (due == null) return 'other';
    final now = DateTime.now();
    if (_sameDay(due, now)) return due.isBefore(now) ? 'overdue' : 'today';
    return due.isBefore(now) ? 'overdue' : 'upcoming';
  }

  Color _bucketColor(String b) {
    switch (b) {
      case 'completed':
        return theme.successColor;
      case 'overdue':
        return theme.dangerColor;
      case 'today':
        return theme.goldLight;
      default:
        return theme.primaryColor;
    }
  }

  IconData _bucketIcon(String b) {
    switch (b) {
      case 'completed':
        return Icons.check_circle;
      case 'overdue':
        return Icons.alarm;
      default:
        return Icons.schedule;
    }
  }

  bool _inTab(String b) {
    if (_tab == 'all') return b != 'completed' && b != 'other';
    return b == _tab;
  }

  List<Map<String, dynamic>> _sorted(List<Map<String, dynamic>> list) {
    final desc = _tab == 'completed';
    list.sort((a, b) {
      final x = a['due_at']?.toString() ?? '';
      final y = b['due_at']?.toString() ?? '';
      return desc ? y.compareTo(x) : x.compareTo(y);
    });
    return list;
  }

  Future<void> _openLead(Map<String, dynamic> f) async {
    final id = asMap(f['lead'])['id'];
    if (id == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => LeadDetailScreen(leadId: id.toString(), canAssign: widget.canAssign),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // COMPLETE (notes zaroori hain - galat input par dialog band nahi hota)
  // ---------------------------------------------------------------------------
  Future<void> _complete(Map<String, dynamic> f) async {
    final notes = TextEditingController();
    String? error;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: theme.glassBg,
          title: Text('Complete follow-up', style: theme.textTheme.titleLarge),
          content: SizedBox(
            width: 400,
            child: TextField(
              controller: notes,
              maxLines: 4,
              autofocus: true,
              style: theme.textTheme.bodyMedium,
              onChanged: (_) {
                if (error != null) setLocal(() => error = null);
              },
              decoration: InputDecoration(
                labelText: 'What was discussed? *',
                labelStyle: TextStyle(color: theme.textMuted),
                errorText: error,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: theme.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: theme.primaryColor),
              onPressed: () {
                if (notes.text.trim().isEmpty) {
                  setLocal(() => error = 'Discussion notes are required');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Mark completed'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    try {
      await _db.from('follow_ups').update({
        'status': 'completed',
        'outcome_notes': notes.text.trim(),
      }).eq('id', f['id']);
      ref.invalidate(followUpsProvider);
      _msg('Follow-up completed');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);
    // Realtime: follow_ups badlen to yeh Future provider khud refresh ho jata hai.
    ref.watch(liveSyncProvider);

    final followAsync = ref.watch(followUpsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: followAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: theme.primaryColor)),
          error: (e, _) => _buildError(e),
          data: (all) {
            int count(String b) => all.where((f) => _bucket(f) == b).length;
            final list = _sorted(all.where((f) => _inTab(_bucket(f))).toList());

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildStats(count('overdue'), count('today'), count('upcoming'), count('completed')),
                const SizedBox(height: 24),
                _buildToolbar(count),
                const SizedBox(height: 16),
                AppPanel(
                  title: _tabs[_tab] ?? 'Follow-ups',
                  headerIcon: Icons.alarm,
                  headerGradient: _tab == 'overdue' ? theme.orangeGrad : theme.blueGrad,
                  headerTrailing: Text(
                    '${list.length} follow-up${list.length == 1 ? '' : 's'}',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                  child: list.isEmpty
                      ? _buildEmpty()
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
          Text('Follow-ups', style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            widget.canAssign
                ? 'Track and close follow-ups across your team.'
                : 'Your pending and completed follow-ups with leads.',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(int overdue, int today, int upcoming, int completed) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Overdue',
          value: '$overdue',
          icon: Icons.alarm,
          gradient: theme.orangeGrad,
          trendText: 'Needs attention now',
        ),
        AppKpiCard(
          title: 'Due Today',
          value: '$today',
          icon: Icons.today,
          gradient: theme.blueGrad,
          trendText: 'Scheduled for today',
        ),
        AppKpiCard(
          title: 'Upcoming',
          value: '$upcoming',
          icon: Icons.upcoming,
          gradient: theme.purpleGrad,
          trendText: 'Future follow-ups',
        ),
        AppKpiCard(
          title: 'Completed',
          value: '$completed',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'Notes recorded',
        ),
      ],
    );
  }

  Widget _buildToolbar(int Function(String) count) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final e in _tabs.entries)
                  _chip(e.key, e.key == 'all' ? e.value : '${e.value} (${count(e.key)})'),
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
    final selected = _tab == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _tab = key),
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
  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          'No follow-ups in "${_tabs[_tab]}".',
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
                onPressed: () => ref.invalidate(followUpsProvider),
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
  // SMALL WIDGETS
  // ---------------------------------------------------------------------------
  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 10),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: theme.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.textMain),
          ),
        ),
      ],
    );
  }

  String _leadName(Map<String, dynamic> f) =>
      (asMap(f['lead'])['business_name'] ?? '-').toString();

  String? _assignee(Map<String, dynamic> f) {
    if (!widget.canAssign) return null;
    final n = asMap(f['assignee'])['full_name']?.toString();
    return (n == null || n.isEmpty) ? null : n;
  }

  String _subtitle(Map<String, dynamic> f) {
    final who = _assignee(f);
    return [
      humanize(f['follow_up_type']?.toString() ?? ''),
      fmtDateTime(f['due_at']),
      if (who != null) who,
    ].where((e) => e.isNotEmpty).join('  •  ');
  }

  // ---------------------------------------------------------------------------
  // CARD VIEW (Wrap - koi fixed height ya Spacer nahi)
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
            for (final f in list) SizedBox(width: cardWidth, child: _buildCardItem(f)),
          ],
        );
      },
    );
  }

  Widget _buildCardItem(Map<String, dynamic> f) {
    final b = _bucket(f);
    final color = _bucketColor(b);
    final lead = asMap(f['lead']);
    final who = _assignee(f);
    final type = humanize(f['follow_up_type']?.toString() ?? '');
    final notes = f['notes']?.toString() ?? '';
    final outcome = f['outcome_notes']?.toString() ?? '';

    return AppCard(
      onTap: lead['id'] == null ? null : () => _openLead(f),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_bucketIcon(b), color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _leadName(f),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if ((lead['lead_code'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              lead['lead_code'].toString(),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (_bucketLabels.containsKey(b)) _pill(_bucketLabels[b]!, color),
              if (type.isNotEmpty) _pill(type, theme.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow(Icons.schedule, fmtDateTime(f['due_at'])),
          if (who != null) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.person_outline, who),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMain),
            ),
          ],
          if (outcome.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Outcome: $outcome',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
            ),
          ],
          if (b != 'completed') ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  backgroundColor: theme.primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _complete(f),
                child: const Text('Complete'),
              ),
            ),
          ],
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

  Widget _buildRowItem(Map<String, dynamic> f) {
    final b = _bucket(f);
    final color = _bucketColor(b);
    final hasLead = asMap(f['lead'])['id'] != null;

    return AppCard(
      onTap: hasLead ? () => _openLead(f) : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(_bucketIcon(b), color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _leadName(f),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(f),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (b != 'completed')
            IconButton(
              icon: Icon(Icons.done_all, color: theme.primaryColor),
              tooltip: 'Complete',
              onPressed: () => _complete(f),
            )
          else
            _pill('Completed', theme.successColor),
        ],
      ),
    );
  }
}