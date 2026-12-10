import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';
import 'add_lead_screen.dart';
import 'lead_detail_screen.dart';

class WalkingLeadsPage extends ConsumerStatefulWidget {
  const WalkingLeadsPage({super.key});

  @override
  ConsumerState<WalkingLeadsPage> createState() => _WalkingLeadsPageState();
}

class _WalkingLeadsPageState extends ConsumerState<WalkingLeadsPage> {
  final _searchController = TextEditingController();
  bool _isCardView = true;
  String _statusFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // HELPERS
  // ---------------------------------------------------------------------------

  /// 'walking', 'walk_in', 'walk-in', 'Walk In' sab ko walking lead maanta hai.
  static bool _isWalking(Map<String, dynamic> lead) {
    final s = (lead['source'] ?? '')
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_\-]+'), '');
    return s.contains('walk');
  }

  String _ownerName(Map<String, dynamic> lead, Map<String, String> agentNames) {
    final joined = asMap(lead['owner'])['full_name']?.toString();
    if (joined != null && joined.isNotEmpty) return joined;
    final id = lead['owner_id']?.toString();
    if (id == null || id.isEmpty) return 'Unassigned';
    return agentNames[id] ?? 'Team member';
  }

  Color _statusColor(ThemeModel theme, String status) {
    switch (status.toLowerCase()) {
      case 'won':
        return theme.successColor;
      case 'lost':
        return theme.dangerColor;
      default:
        return theme.tealHighlight;
    }
  }

  Future<void> _openLeadDetail(Map<String, dynamic> lead) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => LeadDetailScreen(leadId: lead['id'].toString(), canAssign: false),
      ),
    );
  }

  Future<void> _openAddLead() async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => const AddLeadScreen(canAssign: false)),
    );
    if (!mounted) return;
    if (result == true) {
      final theme = AppThemes.current;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: theme.glassBg,
          behavior: SnackBarBehavior.floating,
          content: Text('Lead added successfully!', style: theme.textTheme.bodyMedium),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;

    final leadsAsync = ref.watch(leadsStreamProvider);
    final agentsAsync = ref.watch(agentsStreamProvider);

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
                leadsAsync.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (error, _) => _buildError(theme, error),
                  data: (allLeads) {
                    final Map<String, String> agentNames = {
                      for (final a in (agentsAsync.valueOrNull ?? const []))
                        a['id'].toString(): (a['full_name'] ?? 'Unknown').toString(),
                    };

                    final walking = allLeads.where(_isWalking).toList();

                    // Stats
                    final int total = walking.length;
                    final int newCount = walking
                        .where((l) => (l['status'] ?? 'new').toString().toLowerCase() == 'new')
                        .length;
                    final int wonCount =
                        walking.where((l) => l['status']?.toString().toLowerCase() == 'won').length;
                    final int pendingCount = walking
                        .where((l) => l['approval_status']?.toString().toLowerCase() == 'pending')
                        .length;

                    // Filters
                    final statuses = <String>{
                      for (final l in walking) (l['status'] ?? 'new').toString(),
                    }.toList()
                      ..sort();
                    final String selectedStatus =
                    statuses.contains(_statusFilter) ? _statusFilter : 'all';
                    final query = _searchController.text.trim().toLowerCase();

                    final filtered = walking.where((lead) {
                      if (selectedStatus != 'all' &&
                          (lead['status'] ?? 'new').toString() != selectedStatus) {
                        return false;
                      }
                      if (query.isEmpty) return true;
                      return [
                        lead['business_name'],
                        lead['contact_person'],
                        lead['phone'],
                        lead['lead_code'],
                      ].any((v) => (v?.toString().toLowerCase() ?? '').contains(query));
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStats(theme, total, newCount, wonCount, pendingCount),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Walking Leads (${walking.length})',
                          headerIcon: Icons.directions_walk,
                          headerGradient: theme.greenGrad,
                          headerTrailing: _buildViewToggle(),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildSearch(theme),
                                const SizedBox(height: 12),
                                _buildFilterTabs(theme, walking, statuses, selectedStatus),
                                const SizedBox(height: 16),
                                if (filtered.isEmpty)
                                  _buildEmpty(theme, walking.isEmpty)
                                else if (_isCardView)
                                  _buildCards(theme, filtered, agentNames)
                                else
                                  _buildRows(theme, filtered, agentNames),
                              ],
                            ),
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

  // ---------------------------------------------------------------------------
  // HEADER (Dashboard hero banner)
  // ---------------------------------------------------------------------------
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Walking Leads',
                  style: tt.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Leads that visited the office in person.',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _openAddLead,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Lead'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: theme.blueGrad.colors.last,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI CARDS (tap = status filter)
  // ---------------------------------------------------------------------------
  Widget _buildStats(ThemeModel theme, int total, int newCount, int wonCount, int pendingCount) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Walking Leads',
          value: '$total',
          icon: Icons.directions_walk,
          gradient: theme.blueGrad,
          trendText: 'Office visits',
          onTap: () => setState(() => _statusFilter = 'all'),
        ),
        AppKpiCard(
          title: 'New',
          value: '$newCount',
          icon: Icons.fiber_new,
          gradient: theme.purpleGrad,
          trendText: 'Not contacted yet',
          onTap: () => setState(() => _statusFilter = 'new'),
        ),
        AppKpiCard(
          title: 'Won',
          value: '$wonCount',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'Converted to deals',
          onTap: () => setState(() => _statusFilter = 'won'),
        ),
        AppKpiCard(
          title: 'Pending Approval',
          value: '$pendingCount',
          icon: Icons.pending_actions,
          gradient: theme.orangeGrad,
          trendText: 'Waiting for manager',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // PANEL PARTS: view toggle, search, filter tabs
  // ---------------------------------------------------------------------------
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
        child: Icon(
          icon,
          size: 20,
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  Widget _buildSearch(ThemeModel theme) {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Search by name, phone or code...',
        prefixIcon: Icon(Icons.search, color: theme.textMuted),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
          icon: Icon(Icons.close, color: theme.textMuted, size: 18),
          onPressed: () {
            _searchController.clear();
            setState(() {});
          },
        ),
      ),
    );
  }

  Widget _buildFilterTabs(
      ThemeModel theme,
      List<Map<String, dynamic>> walking,
      List<String> statuses,
      String selectedStatus,
      ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(theme, 'All (${walking.length})', selectedStatus == 'all',
                () => setState(() => _statusFilter = 'all')),
        for (final s in statuses)
          _chip(
            theme,
            '${humanize(s)} (${walking.where((l) => (l['status'] ?? 'new').toString() == s).length})',
            selectedStatus == s,
                () => setState(() => _statusFilter = s),
          ),
      ],
    );
  }

  Widget _chip(ThemeModel theme, String label, bool active, VoidCallback onTap) {
    final tt = theme.textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? theme.tealHighlight : theme.surfaceSubtle,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? theme.tealHighlight : theme.borderColor),
        ),
        child: Text(
          label,
          style: tt.bodySmall?.copyWith(
            color: active ? Colors.white : theme.textMuted,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STATES
  // ---------------------------------------------------------------------------
  Widget _buildEmpty(ThemeModel theme, bool noLeadsAtAll) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          noLeadsAtAll ? 'No walking leads recorded yet.' : 'No walking lead matches your search.',
          style: theme.textTheme.bodyLarge?.copyWith(color: theme.textMuted),
        ),
      ),
    );
  }

  Widget _buildError(ThemeModel theme, Object error) {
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
                style: theme.textTheme.bodySmall?.copyWith(color: theme.dangerColor),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(leadsStreamProvider),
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
  Widget _pill(ThemeModel theme, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }

  /// Status pill + (agar ho) approval pill.
  List<Widget> _pills(ThemeModel theme, Map<String, dynamic> lead) {
    final status = (lead['status'] ?? 'new').toString();
    final approval = lead['approval_status']?.toString().toLowerCase();
    return [
      _pill(theme, humanize(status), _statusColor(theme, status)),
      if (approval == 'pending') _pill(theme, 'Pending approval', theme.goldLight),
      if (approval == 'rejected') _pill(theme, 'Rejected', theme.dangerColor),
    ];
  }

  Widget _itemShell(ThemeModel theme, Map<String, dynamic> lead, EdgeInsets padding, Widget child) {
    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: InkWell(
        onTap: () => _openLeadDetail(lead),
        child: Padding(padding: padding, child: child),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARD VIEW (Wrap - kisi fixed height ya Spacer ki zaroorat nahi)
  // ---------------------------------------------------------------------------
  Widget _buildCards(
      ThemeModel theme,
      List<Map<String, dynamic>> list,
      Map<String, String> agentNames,
      ) {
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
            for (final lead in list)
              SizedBox(width: cardWidth, child: _buildCardItem(theme, lead, agentNames)),
          ],
        );
      },
    );
  }

  Widget _buildCardItem(
      ThemeModel theme,
      Map<String, dynamic> lead,
      Map<String, String> agentNames,
      ) {
    final tt = theme.textTheme;
    final contact = lead['contact_person']?.toString() ?? '';

    return _itemShell(
      theme,
      lead,
      const EdgeInsets.all(16),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (lead['business_name'] ?? 'Unnamed Lead').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            (lead['lead_code'] ?? '').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.bodySmall,
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: _pills(theme, lead)),
          const SizedBox(height: 12),
          _infoRow(theme, Icons.phone_outlined, lead['phone']?.toString() ?? 'No phone'),
          if (contact.isNotEmpty) ...[
            const SizedBox(height: 6),
            _infoRow(theme, Icons.badge_outlined, contact),
          ],
          const SizedBox(height: 6),
          _infoRow(theme, Icons.person_outline, _ownerName(lead, agentNames)),
          const SizedBox(height: 6),
          _infoRow(theme, Icons.calendar_today_outlined, fmtDate(lead['created_at'])),
        ],
      ),
    );
  }

  Widget _infoRow(ThemeModel theme, IconData icon, String text) {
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

  // ---------------------------------------------------------------------------
  // LIST VIEW
  // ---------------------------------------------------------------------------
  Widget _buildRows(
      ThemeModel theme,
      List<Map<String, dynamic>> list,
      Map<String, String> agentNames,
      ) {
    return Column(
      children: [
        for (var i = 0; i < list.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildRowItem(theme, list[i], agentNames),
        ],
      ],
    );
  }

  Widget _buildRowItem(
      ThemeModel theme,
      Map<String, dynamic> lead,
      Map<String, String> agentNames,
      ) {
    final tt = theme.textTheme;
    final subtitle = [
      lead['lead_code'],
      lead['phone'],
      _ownerName(lead, agentNames),
    ].where((e) => e != null && e.toString().isNotEmpty).join('  •  ');

    return _itemShell(
      theme,
      lead,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (lead['business_name'] ?? 'Unnamed Lead').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 6,
              runSpacing: 6,
              children: _pills(theme, lead),
            ),
          ),
        ],
      ),
    );
  }
}