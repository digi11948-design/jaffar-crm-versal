import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/helpers/nav_bus.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class MeetingsPage extends ConsumerStatefulWidget {
  const MeetingsPage({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends ConsumerState<MeetingsPage> {
  static const Map<String, String> _tabs = {
    'today': 'Today',
    'upcoming': 'Upcoming',
    'pending': 'Pending approval',
    'past': 'Needs outcome',
    'completed': 'Completed',
  };

  late String _tab;
  bool _isCardView = true;

  // meetings stream mein joins nahi hote, is liye naam leads/agents streams se
  // id ke zariye dhoondte hain (har build par dobara banta hai).
  Map<String, String> _leadNames = {};
  Map<String, String> _agentNames = {};

  SupabaseClient get _db => Supabase.instance.client;

  // Har build par current theme se hi colors lete hain.
  ThemeModel get theme => AppThemes.current;

  @override
  void initState() {
    super.initState();
    final f = NavBus.takeFilter('Meetings');
    _tab = (f != null && _tabs.containsKey(f)) ? f : 'upcoming';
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

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _bucket(Map<String, dynamic> m) {
    final s = m['status']?.toString() ?? 'scheduled';
    if (s == 'pending_approval') return 'pending';
    if (s == 'completed') return 'completed';
    if (s == 'scheduled' || s == 'rescheduled') {
      final startStr = m['scheduled_start']?.toString();
      if (startStr == null) return 'other';
      final d = DateTime.tryParse(startStr)?.toLocal();
      if (d == null) return 'other';
      if (_sameDay(d, DateTime.now())) return 'today';
      return d.isAfter(DateTime.now()) ? 'upcoming' : 'past';
    }
    return 'other';
  }

  String? _leadName(Map<String, dynamic> m) {
    final joined = asMap(m['lead'])['business_name']?.toString();
    if (joined != null && joined.isNotEmpty) return joined;
    final name = _leadNames[m['lead_id']?.toString()];
    return (name == null || name.isEmpty) ? null : name;
  }

  String? _agentName(Map<String, dynamic> m) {
    final joined = asMap(m['agent'])['full_name']?.toString();
    if (joined != null && joined.isNotEmpty) return joined;
    return _agentNames[m['agent_id']?.toString()];
  }

  List<Map<String, dynamic>> _sorted(List<Map<String, dynamic>> list) {
    final asc = _tab == 'today' || _tab == 'upcoming' || _tab == 'pending';
    list.sort((a, b) {
      final x = a['scheduled_start']?.toString() ?? '';
      final y = b['scheduled_start']?.toString() ?? '';
      return asc ? x.compareTo(y) : y.compareTo(x);
    });
    return list;
  }

  Color _bucketColor(String b) {
    switch (b) {
      case 'completed':
        return theme.successColor;
      case 'pending':
        return theme.goldLight;
      case 'past':
        return theme.dangerColor;
      default:
        return theme.primaryColor;
    }
  }

  // ---------------------------------------------------------------------------
  // ACTIONS (database)
  // ---------------------------------------------------------------------------
  Future<void> _decide(Map<String, dynamic> m, bool approve) async {
    try {
      await _db
          .from('meetings')
          .update({'status': approve ? 'scheduled' : 'rejected'}).eq('id', m['id']);
      ref.invalidate(meetingsStreamProvider);
      _msg(approve ? 'Meeting approved' : 'Meeting rejected');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  Future<void> _setStatus(Map<String, dynamic> m, String status, {String? notes}) async {
    try {
      final data = <String, dynamic>{'status': status};
      if (notes != null) {
        data['outcome_notes'] = notes;
      }
      await _db.from('meetings').update(data).eq('id', m['id']);
      ref.invalidate(meetingsStreamProvider);
      _msg('Meeting updated');
    } on PostgrestException catch (e) {
      _msg(e.message, bad: true);
    }
  }

  Future<void> _complete(Map<String, dynamic> m) async {
    final notes = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.glassBg,
        title: Text('Complete meeting', style: theme.textTheme.titleLarge),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: notes,
            maxLines: 3,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              labelText: 'Outcome notes',
              labelStyle: TextStyle(color: theme.textMuted),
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
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mark completed'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final text = notes.text.trim();
    await _setStatus(m, 'completed', notes: text.isEmpty ? null : text);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _msg('Link copied');
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);

    final meetingsAsync = ref.watch(meetingsStreamProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);
    final agentsAsync = ref.watch(agentsStreamProvider);

    _leadNames = {
      for (final l in (leadsAsync.valueOrNull ?? const []))
        l['id'].toString(): (l['business_name'] ?? '').toString(),
    };
    _agentNames = {
      for (final a in (agentsAsync.valueOrNull ?? const []))
        a['id'].toString(): (a['full_name'] ?? 'Unknown').toString(),
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: meetingsAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: theme.primaryColor)),
          error: (e, _) => _buildError(e),
          data: (all) {
            int count(String b) => all.where((m) => _bucket(m) == b).length;
            final list = _sorted(all.where((m) => _bucket(m) == _tab).toList());

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildStats(count('today'), count('upcoming'), count('pending'), count('completed')),
                const SizedBox(height: 24),
                _buildToolbar(count),
                const SizedBox(height: 16),
                AppPanel(
                  title: _tabs[_tab] ?? 'Meetings',
                  headerIcon: Icons.event,
                  headerGradient: theme.purpleGrad,
                  headerTrailing: Text(
                    '${list.length} meeting${list.length == 1 ? '' : 's'}',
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
          Text('Meetings', style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 6),
          Text(
            widget.canAssign
                ? 'Approve, track and complete your team\'s meetings.'
                : 'Your scheduled meetings and their outcomes.',
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(int today, int upcoming, int pending, int completed) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Today',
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
          trendText: 'Future meetings',
        ),
        AppKpiCard(
          title: 'Pending Approval',
          value: '$pending',
          icon: Icons.pending_actions,
          gradient: theme.orangeGrad,
          trendText: 'Needs authorization',
        ),
        AppKpiCard(
          title: 'Completed',
          value: '$completed',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'Outcome recorded',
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
                for (final e in _tabs.entries) _chip(e.key, e.value, count(e.key)),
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

  Widget _chip(String key, String label, int n) {
    final selected = _tab == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($n)'),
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
          'No meetings in "${_tabs[_tab]}".',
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
                onPressed: () => ref.invalidate(meetingsStreamProvider),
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

  Widget _linkRow(String link) {
    return Row(
      children: [
        Icon(Icons.link, size: 14, color: theme.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            link,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.primaryColor),
          ),
        ),
        InkWell(
          onTap: () => _copy(link),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Icon(Icons.copy, size: 14, color: theme.textMuted),
          ),
        ),
      ],
    );
  }

  /// Meeting ke type aur time ki ek line (list view ke liye).
  String _subtitle(Map<String, dynamic> m) {
    final lead = _leadName(m);
    final who = _agentName(m);
    return [
      humanize(m['meeting_type']?.toString() ?? ''),
      fmtDateTime(m['scheduled_start']),
      if (lead != null) lead,
      if (widget.canAssign && who != null) who,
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
            for (final m in list) SizedBox(width: cardWidth, child: _buildCardItem(m)),
          ],
        );
      },
    );
  }

  Widget _buildCardItem(Map<String, dynamic> m) {
    final b = _bucket(m);
    final lead = _leadName(m);
    final who = _agentName(m);
    final location = m['location']?.toString() ?? '';
    final link = m['meeting_link']?.toString() ?? '';
    final notes = m['outcome_notes']?.toString() ?? '';
    final type = humanize(m['meeting_type']?.toString() ?? '');

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (m['title'] ?? 'Meeting').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (m['is_special'] == true) ...[
                const SizedBox(width: 6),
                _pill('Special', theme.secondaryColor),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _pill(humanize((m['status'] ?? 'scheduled').toString()), _bucketColor(b)),
              if (type.isNotEmpty) _pill(type, theme.textMuted),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow(Icons.schedule, fmtDateTime(m['scheduled_start'])),
          if (lead != null) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.business_center_outlined, lead),
          ],
          if (widget.canAssign && who != null) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.person_outline, who),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 6),
            _infoRow(Icons.place_outlined, location),
          ],
          if (link.isNotEmpty) ...[
            const SizedBox(height: 6),
            _linkRow(link),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
            ),
          ],
          if (_hasActions(b)) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 4, children: _cardActions(m, b)),
          ],
        ],
      ),
    );
  }

  bool _hasActions(String b) =>
      b == 'pending' || b == 'today' || b == 'upcoming' || b == 'past';

  List<Widget> _cardActions(Map<String, dynamic> m, String b) {
    return [
      if (b == 'pending' && widget.canAssign) ...[
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 34), backgroundColor: theme.primaryColor),
          onPressed: () => _decide(m, true),
          child: const Text('Approve'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34)),
          onPressed: () => _decide(m, false),
          child: const Text('Reject'),
        ),
      ],
      if (b == 'pending' && !widget.canAssign)
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 34)),
          onPressed: () => _setStatus(m, 'cancelled'),
          child: const Text('Cancel request'),
        ),
      if (b == 'today' || b == 'upcoming' || b == 'past')
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 34), backgroundColor: theme.primaryColor),
          onPressed: () => _complete(m),
          child: const Text('Complete'),
        ),
    ];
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

  Widget _buildRowItem(Map<String, dynamic> m) {
    final b = _bucket(m);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (m['title'] ?? 'Meeting').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(m),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Wrap(
            spacing: 4,
            children: [
              if (b == 'pending' && widget.canAssign) ...[
                IconButton(
                  icon: Icon(Icons.check_circle, color: theme.successColor),
                  onPressed: () => _decide(m, true),
                  tooltip: 'Approve',
                ),
                IconButton(
                  icon: Icon(Icons.cancel, color: theme.dangerColor),
                  onPressed: () => _decide(m, false),
                  tooltip: 'Reject',
                ),
              ],
              if (b == 'pending' && !widget.canAssign)
                IconButton(
                  icon: Icon(Icons.cancel_outlined, color: theme.dangerColor),
                  onPressed: () => _setStatus(m, 'cancelled'),
                  tooltip: 'Cancel request',
                ),
              if (b == 'today' || b == 'upcoming' || b == 'past')
                IconButton(
                  icon: Icon(Icons.done_all, color: theme.primaryColor),
                  onPressed: () => _complete(m),
                  tooltip: 'Complete',
                ),
            ],
          ),
        ],
      ),
    );
  }
}