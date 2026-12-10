import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // <-- Direct Supabase ke liye

import '../../config/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class ApprovalsPage extends ConsumerStatefulWidget {
  const ApprovalsPage({super.key});

  @override
  ConsumerState<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends ConsumerState<ApprovalsPage> {
  String _selectedFilter = 'All';
  bool _isCardView = true;

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    final theme = AppThemes.current;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: TextStyle(color: isError ? theme.textMain : theme.bgColor, fontWeight: FontWeight.bold)),
        backgroundColor: isError ? theme.dangerColor : theme.tealHighlight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final leadsAsync = ref.watch(leadsStreamProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: leadsAsync.when(
            loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
            error: (err, stack) => Center(child: Text('Error: $err', style: tt.bodyLarge?.copyWith(color: theme.dangerColor))),
            data: (allLeads) {
              final pendingLeads = allLeads.where((l) => l['approval_status'] == 'pending').toList();

              final mappedApprovals = pendingLeads.map((lead) {
                return {
                  'id': lead['id'],
                  'title': 'New Lead: ${lead['business_name'] ?? 'Unknown'}',
                  'category': 'New Lead',
                  'agent': 'Sales Agent',
                  'time': 'Just now',
                  'note': 'Source: ${lead['source'] ?? 'Unknown'}. Phone: ${lead['phone'] ?? 'N/A'}',
                  'icon': Icons.person_add_alt_1,
                  'color': theme.tealHighlight,
                  'raw': lead,
                };
              }).toList();

              final filteredList = _selectedFilter == 'All'
                  ? mappedApprovals
                  : mappedApprovals.where((a) => a['category'] == _selectedFilter).toList();

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(theme),
                    const SizedBox(height: 24),
                    _buildStatsGrid(mappedApprovals, theme),
                    const SizedBox(height: 24),
                    AppPanel(
                      title: 'Pending Requests',
                      headerIcon: Icons.pending_actions,
                      headerGradient: theme.orangeGrad,
                      headerTrailing: _buildViewToggle(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildFilterTabs(mappedApprovals, theme),
                          const SizedBox(height: 16),
                          if (filteredList.isEmpty)
                            _buildEmptyState(theme)
                          else if (_isCardView)
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 450,
                                mainAxisExtent: 240,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: filteredList.length,
                              itemBuilder: (context, index) => _buildCardViewItem(filteredList[index], theme),
                            )
                          else
                            Column(
                              children: [
                                for (final item in filteredList)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _buildListViewItem(item, theme),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Approvals Inbox', style: tt.headlineSmall?.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Review and action pending requests from your team.',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, color: Color(0xFFA7F3D0), size: 12),
                const SizedBox(width: 8),
                Text('Live Sync Active', style: tt.bodyMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // List / Card view toggle (AppPanel header ke andar)
  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.view_list, size: 20),
            color: !_isCardView ? Colors.white : Colors.white.withValues(alpha: 0.55),
            onPressed: () => setState(() => _isCardView = false),
            tooltip: 'List View',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            icon: const Icon(Icons.grid_view, size: 20),
            color: _isCardView ? Colors.white : Colors.white.withValues(alpha: 0.55),
            onPressed: () => setState(() => _isCardView = true),
            tooltip: 'Card View',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(List<Map<String, dynamic>> currentApprovals, ThemeModel theme) {
    final int newLeadsCount = currentApprovals.where((a) => a['category'] == 'New Lead').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Pending',
          value: '${currentApprovals.length}',
          icon: Icons.pending_actions,
          gradient: theme.blueGrad,
        ),
        AppKpiCard(
          title: 'New Leads',
          value: '$newLeadsCount',
          icon: Icons.person_add_alt_1,
          gradient: theme.greenGrad,
        ),
        AppKpiCard(
          title: 'Lead Updates',
          value: '0',
          icon: Icons.edit_note,
          gradient: theme.orangeGrad,
        ),
        AppKpiCard(
          title: 'Deals & Payments',
          value: '0',
          icon: Icons.payments_outlined,
          gradient: theme.purpleGrad,
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // FILTER TABS
  // ---------------------------------------------------------------------
  Widget _buildFilterTabs(List<Map<String, dynamic>> currentApprovals, ThemeModel theme) {
    final tt = theme.textTheme;
    final filters = ['All', 'New Lead', 'Lead Update', 'Quotation', 'Payment'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: filters.map((f) {
        final isActive = _selectedFilter == f;
        return InkWell(
          onTap: () => setState(() => _selectedFilter = f),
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
              f == 'All' ? 'All Requests (${currentApprovals.length})' : f,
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

  // ---------------------------------------------------------------------
  // CARD VIEW ITEM
  // ---------------------------------------------------------------------
  Widget _buildCardViewItem(Map<String, dynamic> a, ThemeModel theme) {
    final tt = theme.textTheme;
    final Color cardColor = a['color'] as Color;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      color: theme.surfaceSubtle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cardColor.withValues(alpha: 0.3)),
                ),
                child: Icon(a['icon'], color: cardColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a['title'], style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('By ${a['agent']} • ${a['time']}', style: tt.labelSmall),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: cardColor.withValues(alpha: 0.3)),
                ),
                child: Text(a['category'], style: tt.labelSmall?.copyWith(color: cardColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.glassBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: theme.borderColor),
            ),
            child: Text(a['note'], style: tt.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => _showActionModal('Reject', a),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.dangerColor,
                  side: BorderSide(color: theme.dangerColor),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Reject'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _showActionModal('Approve', a),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.tealHighlight,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Approve'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // LIST VIEW ITEM
  // ---------------------------------------------------------------------
  Widget _buildListViewItem(Map<String, dynamic> a, ThemeModel theme) {
    final tt = theme.textTheme;
    final Color cardColor = a['color'] as Color;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      color: theme.surfaceSubtle,
      child: LayoutBuilder(builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        final Widget content = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cardColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cardColor.withValues(alpha: 0.3)),
              ),
              child: Icon(a['icon'], color: cardColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(a['title'], style: tt.titleMedium)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: cardColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: cardColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(a['category'], style: tt.labelSmall?.copyWith(color: cardColor)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Requested by ${a['agent']} • ${a['time']}', style: tt.bodySmall),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.glassBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: theme.borderColor),
                    ),
                    child: Text(a['note'], style: tt.bodySmall),
                  ),
                ],
              ),
            ),
          ],
        );

        final Widget buttons = Row(
          mainAxisAlignment: isWide ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            ElevatedButton(
              onPressed: () => _showActionModal('Approve', a),
              style: ElevatedButton.styleFrom(backgroundColor: theme.tealHighlight, foregroundColor: Colors.white),
              child: const Text('Approve'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => _showActionModal('Reject', a),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.dangerColor,
                side: BorderSide(color: theme.dangerColor),
              ),
              child: const Text('Reject'),
            ),
          ],
        );

        return isWide
            ? Row(children: [Expanded(child: content), const SizedBox(width: 16), buttons])
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            content,
            const SizedBox(height: 16),
            Divider(color: theme.borderColor),
            buttons,
          ],
        );
      }),
    );
  }

  // ---------------------------------------------------------------------
  // EMPTY STATE
  // ---------------------------------------------------------------------
  Widget _buildEmptyState(ThemeModel theme) {
    final tt = theme.textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.inbox, size: 60, color: theme.textMuted),
            const SizedBox(height: 16),
            Text('No approvals match this filter.', style: tt.bodyLarge),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // ACTION DIALOG
  // ---------------------------------------------------------------------
  void _showActionModal(String action, Map<String, dynamic> item) {
    final noteController = TextEditingController();
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            leftBorderColor: theme.tealHighlight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$action Request', style: tt.headlineSmall),
                const SizedBox(height: 8),
                Text('Processing item: ${item['title']}', style: tt.bodySmall),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  style: tt.bodyMedium,
                  decoration: InputDecoration(
                    hintText: action == 'Reject' ? 'Please provide a reason (Required)' : 'Add optional note...',
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        if (action == 'Reject' && noteController.text.trim().isEmpty) {
                          _showToast('Reason is required to reject', isError: true);
                          return;
                        }
                        Navigator.pop(ctx);

                        // Direct Supabase RPC Call (Bina Service ke)
                        try {
                          await Supabase.instance.client.rpc('decide_lead', params: {
                            'p_id': item['raw']['id'],
                            'p_approve': action == 'Approve',
                            'p_note': noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                          });
                          _showToast('$action confirmed successfully!');
                        } catch (e) {
                          _showToast('Error: $e', isError: true);
                        }
                      },
                      child: const Text('Confirm Action'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}