import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../core/widgets/page_kit.dart';
import '../../providers/theme_provider.dart';
import '../../providers/workspace_providers.dart';

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  bool _isCardView = true;
  String _filter = 'all';

  String _typeOf(Map<String, dynamic> a) => a['activity_type']?.toString() ?? 'other';

  bool _isToday(dynamic iso) {
    final d = DateTime.tryParse(iso?.toString() ?? '')?.toLocal();
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  (IconData, Color) _getIconAndColor(String type, ThemeModel theme) {
    if (type == 'lead_created') return (Icons.person_add_alt_1_outlined, theme.tealHighlight);
    if (type == 'meeting') return (Icons.event_outlined, theme.goldLight);
    if (type == 'follow_up') return (Icons.phone_callback_outlined, theme.goldLight);
    if (type == 'quotation') return (Icons.request_quote_outlined, theme.tealHighlight);
    if (type == 'deal') return (Icons.handshake_outlined, theme.successColor);
    return (Icons.bolt_outlined, theme.tealHighlight);
  }

  // ---------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final async = ref.watch(activitiesProvider);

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
                  error: (e, _) => errorBox(e, () => ref.invalidate(activitiesProvider)),
                  data: (list) {
                    final filtered = _filter == 'all' ? list : list.where((a) => _typeOf(a) == _filter).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatsGrid(list, theme),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Timeline (${filtered.length})',
                          headerIcon: Icons.history,
                          headerGradient: theme.purpleGrad,
                          headerTrailing: _buildViewToggle(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildFilterTabs(list, theme),
                              const SizedBox(height: 16),
                              if (filtered.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Center(
                                    child: Text(
                                      list.isEmpty ? 'Your activity will appear here.' : 'No activity in this filter.',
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
  // HEADER (gradient banner)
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity History', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(
            'Everything you did on leads, meetings, quotations and deals.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(List<Map<String, dynamic>> list, ThemeModel theme) {
    final int today = list.where((a) => _isToday(a['occurred_at'])).length;
    final int leads = list.where((a) => _typeOf(a) == 'lead_created').length;
    final int meetFollow = list.where((a) => _typeOf(a) == 'meeting' || _typeOf(a) == 'follow_up').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(title: 'Total Activities', value: '${list.length}', icon: Icons.history, gradient: theme.blueGrad),
        AppKpiCard(title: 'Today', value: '$today', icon: Icons.today_outlined, gradient: theme.purpleGrad),
        AppKpiCard(title: 'Leads Added', value: '$leads', icon: Icons.person_add_alt_1_outlined, gradient: theme.greenGrad),
        AppKpiCard(title: 'Meetings & Follow-ups', value: '$meetFollow', icon: Icons.event_available_outlined, gradient: theme.orangeGrad),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // FILTER TABS + VIEW TOGGLE
  // ---------------------------------------------------------------------
  Widget _buildFilterTabs(List<Map<String, dynamic>> list, ThemeModel theme) {
    final tt = theme.textTheme;
    final tabs = <(String, String)>[
      ('all', 'All'),
      ('lead_created', 'Leads'),
      ('meeting', 'Meetings'),
      ('follow_up', 'Follow-ups'),
      ('quotation', 'Quotations'),
      ('deal', 'Deals'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tabs.map((t) {
        final isActive = _filter == t.$1;
        final count = t.$1 == 'all' ? list.length : list.where((a) => _typeOf(a) == t.$1).length;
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

  Widget _listItem(Map<String, dynamic> a, ThemeModel theme) {
    final tt = theme.textTheme;
    final type = _typeOf(a);
    final desc = a['description']?.toString() ?? humanize(type);
    final lead = asMap(a['lead'])['business_name']?.toString();
    final (icon, color) = _getIconAndColor(type, theme);

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(desc, style: tt.titleSmall),
        subtitle: lead != null ? Text(lead, style: tt.bodySmall) : null,
        trailing: Text(dmy(a['occurred_at']), style: tt.labelSmall),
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
        mainAxisExtent: 140,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i], theme),
    );
  }

  Widget _cardItem(Map<String, dynamic> a, ThemeModel theme) {
    final tt = theme.textTheme;
    final type = _typeOf(a);
    final desc = a['description']?.toString() ?? humanize(type);
    final lead = asMap(a['lead'])['business_name']?.toString();
    final (icon, color) = _getIconAndColor(type, theme);

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 18),
                ),
                Text(dmy(a['occurred_at']), style: tt.labelSmall),
              ],
            ),
            const SizedBox(height: 12),
            Text(desc, maxLines: 2, overflow: TextOverflow.ellipsis, style: tt.titleSmall),
            const Spacer(),
            if (lead != null)
              Row(
                children: [
                  Icon(Icons.business, size: 12, color: theme.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(lead, maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.labelSmall),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}