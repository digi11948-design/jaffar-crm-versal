import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../core/helpers/format.dart';
import '../../providers/lead_provider.dart'; // <-- Singular Provider (Stream)
import '../../providers/theme_provider.dart';
import 'lead_detail_screen.dart';

/// Status ke hisaab se rang (won = green, lost = red, baqi = primary)
Color _statusColor(String status, ThemeModel theme) {
  if (status == 'won') return theme.successColor;
  if (status == 'lost') return theme.dangerColor;
  return theme.tealHighlight;
}

/// won / lost / open (baqi sab)
String _bucket(Map<String, dynamic> l) {
  final s = l['status']?.toString() ?? 'new';
  if (s == 'won') return 'won';
  if (s == 'lost') return 'lost';
  return 'open';
}

class LeadsPage extends ConsumerStatefulWidget {
  const LeadsPage({super.key, required this.canAssign});
  final bool canAssign;

  @override
  ConsumerState<LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends ConsumerState<LeadsPage> {
  final _search = TextEditingController();
  bool _isCardView = true;
  String _filter = 'all'; // all | open | won | lost

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(String id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => LeadDetailScreen(leadId: id, canAssign: widget.canAssign)),
    );
    // Stream khud update hota rahega, refresh ki zaroorat nahi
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

    final asyncLeads = ref.watch(leadsStreamProvider); // <-- Stream use karein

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
                asyncLeads.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.all(60),
                    child: Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(child: Text(e.toString(), style: tt.bodyLarge?.copyWith(color: theme.dangerColor))),
                  ),
                  data: (all) {
                    final q = _search.text.trim().toLowerCase();
                    final list = all.where((l) {
                      if (_filter != 'all' && _bucket(l) != _filter) return false;
                      if (q.isEmpty) return true;
                      return [l['business_name'], l['contact_person'], l['phone'], l['lead_code']]
                          .any((v) => (v?.toString().toLowerCase() ?? '').contains(q));
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatsGrid(all, theme),
                        const SizedBox(height: 24),
                        AppPanel(
                          title: 'Leads (${list.length})',
                          headerIcon: Icons.people_alt_outlined,
                          headerGradient: theme.purpleGrad,
                          headerTrailing: _buildViewToggle(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildSearchField(theme),
                              const SizedBox(height: 12),
                              _buildFilterTabs(all, theme),
                              const SizedBox(height: 16),
                              if (list.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Center(
                                    child: Text(
                                      all.isEmpty ? 'No leads yet.' : 'No lead matches.',
                                      style: tt.bodyLarge?.copyWith(color: theme.textMuted),
                                    ),
                                  ),
                                )
                              else if (_isCardView)
                                _buildGrid(list, theme)
                              else
                                _buildList(list, theme),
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
          Text('My Leads', style: tt.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(
            'All leads assigned to you or added by you.',
            style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS (tap karne par neeche list us status par filter ho jati hai)
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(List<Map<String, dynamic>> all, ThemeModel theme) {
    final int won = all.where((l) => _bucket(l) == 'won').length;
    final int lost = all.where((l) => _bucket(l) == 'lost').length;
    final int open = all.length - won - lost;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Leads',
          value: '${all.length}',
          icon: Icons.people_alt_outlined,
          gradient: theme.blueGrad,
          onTap: () => setState(() => _filter = 'all'),
        ),
        AppKpiCard(
          title: 'Won',
          value: '$won',
          icon: Icons.emoji_events_outlined,
          gradient: theme.greenGrad,
          onTap: () => setState(() => _filter = 'won'),
        ),
        AppKpiCard(
          title: 'In Progress',
          value: '$open',
          icon: Icons.timelapse,
          gradient: theme.purpleGrad,
          onTap: () => setState(() => _filter = 'open'),
        ),
        AppKpiCard(
          title: 'Lost',
          value: '$lost',
          icon: Icons.thumb_down_alt_outlined,
          gradient: theme.orangeGrad,
          onTap: () => setState(() => _filter = 'lost'),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // SEARCH + FILTER TABS + VIEW TOGGLE
  // ---------------------------------------------------------------------
  Widget _buildSearchField(ThemeModel theme) {
    final tt = theme.textTheme;
    return TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      style: tt.bodyMedium,
      decoration: InputDecoration(
        hintText: 'Search leads by name or phone',
        hintStyle: tt.bodyMedium?.copyWith(color: theme.textMuted),
        prefixIcon: Icon(Icons.search, color: theme.textMuted),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
          icon: Icon(Icons.close, size: 18, color: theme.textMuted),
          onPressed: () {
            _search.clear();
            setState(() {});
          },
        ),
        filled: true,
        fillColor: theme.surfaceSubtle,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: theme.tealHighlight),
        ),
      ),
    );
  }

  Widget _buildFilterTabs(List<Map<String, dynamic>> all, ThemeModel theme) {
    final tt = theme.textTheme;
    final tabs = <(String, String)>[
      ('all', 'All'),
      ('open', 'In Progress'),
      ('won', 'Won'),
      ('lost', 'Lost'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tabs.map((t) {
        final isActive = _filter == t.$1;
        final count = t.$1 == 'all' ? all.length : all.where((l) => _bucket(l) == t.$1).length;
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

  Widget _listItem(Map<String, dynamic> l, ThemeModel theme) {
    final tt = theme.textTheme;
    final owner = asMap(l['owner'])['full_name'];
    final status = l['status']?.toString() ?? 'new';

    // Material + shape: panel ke andar alag nazar aaye, aur tap par ripple dikhe
    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: ListTile(
        onTap: () => _open(l['id'].toString()),
        title: Text(l['business_name']?.toString() ?? '', style: tt.titleSmall),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            [l['lead_code'], l['phone'], owner != null ? 'Owner: $owner' : 'Unassigned'].where((e) => e != null).join('  •  '),
            style: tt.bodySmall,
          ),
        ),
        trailing: StatusPill(status),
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
        mainAxisExtent: 145,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) => _cardItem(list[i], theme),
    );
  }

  Widget _cardItem(Map<String, dynamic> l, ThemeModel theme) {
    final tt = theme.textTheme;
    final owner = asMap(l['owner'])['full_name'];
    final status = l['status']?.toString() ?? 'new';

    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: InkWell(
        onTap: () => _open(l['id'].toString()),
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
                      l['business_name']?.toString() ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(status, compact: true),
                ],
              ),
              const SizedBox(height: 4),
              Text(l['lead_code']?.toString() ?? '', style: tt.bodySmall),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.phone_outlined, size: 14, color: theme.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      l['phone']?.toString() ?? 'No phone',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodyMedium,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 14, color: theme.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      owner?.toString() ?? 'Unassigned',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status badge (won / lost / baqi). Doosre screens bhi isay use kar sakte hain.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.compact = false});
  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = AppThemes.current;
    final color = _statusColor(status, theme);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        humanize(status),
        style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700, fontSize: compact ? 10 : 12),
      ),
    );
  }
}