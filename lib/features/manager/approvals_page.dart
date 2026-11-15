import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../core/widgets/cyber_background.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class ApprovalsPage extends ConsumerStatefulWidget {
  const ApprovalsPage({super.key});

  @override
  ConsumerState<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends ConsumerState<ApprovalsPage> {
  String _selectedFilter = 'All';
  bool _isCardView = true; // Toggle State

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: TextStyle(color: isError ? AppThemes.current.textMain : _bgColor, fontWeight: FontWeight.bold)),
        backgroundColor: isError ? AppThemes.current.dangerColorAccent : _tealHighlight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final leadsAsync = ref.watch(leadsStreamProvider);

    return CyberBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: leadsAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: AppThemes.current.tealHighlight)),
              error: (err, stack) => Center(child: Text('Error: $err', style: TextStyle(color: _textMain))),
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
                    'color': AppThemes.current.tealHighlight,
                    'raw': lead,
                  };
                }).toList();

                final filteredList = _selectedFilter == 'All'
                    ? mappedApprovals
                    : mappedApprovals.where((a) => a['category'] == _selectedFilter).toList();

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(24),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildHeader(),
                          const SizedBox(height: 24),
                          _buildStatsGrid(mappedApprovals),
                          const SizedBox(height: 24),
                          _buildFilterTabs(mappedApprovals),
                          const SizedBox(height: 16),
                          if (filteredList.isEmpty) _buildEmptyState(),
                        ]),
                      ),
                    ),

                    // List / Card View Logic
                    if (filteredList.isNotEmpty)
                      _isCardView
                          ? SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverGrid(
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 450,
                            mainAxisExtent: 240,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          delegate: SliverChildBuilderDelegate(
                                (context, index) => _buildCardViewItem(filteredList[index]),
                            childCount: filteredList.length,
                          ),
                        ),
                      )
                          : SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                                (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildListViewItem(filteredList[index]),
                            ),
                            childCount: filteredList.length,
                          ),
                        ),
                      ),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return _GlassCard(
      padding: const EdgeInsets.all(24),
      leftBorderColor: _tealHighlight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Approvals Inbox', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
                const SizedBox(height: 4),
                Text('Review and action pending requests from your team.', style: TextStyle(color: _textMuted)),
              ],
            ),
          ),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: _tealHighlight.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _tealHighlight.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, color: AppThemes.current.successColor, size: 12),
                    const SizedBox(width: 8),
                    Text('Live Sync Active', style: TextStyle(color: _tealHighlight, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              Container(
                decoration: BoxDecoration(
                  color: _glassBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.view_list, size: 20),
                      color: !_isCardView ? _tealHighlight : _textMuted,
                      onPressed: () => setState(() => _isCardView = false),
                      tooltip: 'List View',
                    ),
                    IconButton(
                      icon: const Icon(Icons.grid_view, size: 20),
                      color: _isCardView ? _tealHighlight : _textMuted,
                      onPressed: () => setState(() => _isCardView = true),
                      tooltip: 'Card View',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(List<Map<String, dynamic>> currentApprovals) {
    int newLeadsCount = currentApprovals.where((a) => a['category'] == 'New Lead').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard('Total Pending', '${currentApprovals.length}', 'Needs your attention', _tealHighlight),
        _buildStatCard('New Leads', '$newLeadsCount', 'Waiting for approval', AppThemes.current.tealHighlight),
        _buildStatCard('Lead Updates', '0', 'Meeting notes & status', AppThemes.current.goldLight),
        _buildStatCard('Deals & Payments', '0', 'Verification pending', _goldLight),
      ],
    );
  }

  Widget _buildStatCard(String title, String count, String subtitle, Color borderColor) {
    return SizedBox(
      width: 220,
      child: _GlassCard(
        padding: const EdgeInsets.all(20),
        leftBorderColor: borderColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textMuted, letterSpacing: 1.0)),
            const SizedBox(height: 8),
            Text(count, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: _textMain)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 12, color: borderColor.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTabs(List<Map<String, dynamic>> currentApprovals) {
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
              color: isActive ? _tealHighlight : _glassBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isActive ? _tealHighlight : _borderColor),
            ),
            child: Text(
              f == 'All' ? 'All Requests (${currentApprovals.length})' : f,
              style: TextStyle(
                color: isActive ? _bgColor : _textMuted,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCardViewItem(Map<String, dynamic> a) {
    final Color cardColor = a['color'] as Color;

    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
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
                    Text(a['title'], style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('By ${a['agent']} • ${a['time']}', style: TextStyle(fontSize: 11, color: _textMuted)),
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
                child: Text(a['category'], style: TextStyle(fontSize: 9, color: cardColor, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _bgColor.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(6), border: Border.all(color: _borderColor)),
            child: Text(a['note'], style: TextStyle(fontSize: 12, color: _textMain), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => _showActionModal('Reject', a),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppThemes.current.dangerColorAccent,
                  side: BorderSide(color: AppThemes.current.dangerColorAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Reject', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _showActionModal('Approve', a),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _tealHighlight,
                  foregroundColor: _bgColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  minimumSize: Size.zero,
                ),
                child: const Text('Approve', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildListViewItem(Map<String, dynamic> a) {
    final Color cardColor = a['color'] as Color;

    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        Widget content = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48, height: 48,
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
                      Flexible(child: Text(a['title'], style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain))),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: cardColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: cardColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(a['category'], style: TextStyle(fontSize: 10, color: cardColor, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Requested by ${a['agent']} • ${a['time']}', style: TextStyle(fontSize: 12, color: _textMuted)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _bgColor.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(6), border: Border.all(color: _borderColor)),
                    child: Text(a['note'], style: TextStyle(fontSize: 12, color: _textMain)),
                  ),
                ],
              ),
            ),
          ],
        );

        Widget buttons = Row(
          mainAxisAlignment: isWide ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            ElevatedButton(
              onPressed: () => _showActionModal('Approve', a),
              style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
              child: const Text('Approve'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => _showActionModal('Reject', a),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppThemes.current.dangerColorAccent,
                side: BorderSide(color: AppThemes.current.dangerColorAccent),
              ),
              child: const Text('Reject'),
            ),
          ],
        );

        return isWide
            ? Row(children: [Expanded(child: content), buttons])
            : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              content,
              const SizedBox(height: 16),
              Divider(color: AppThemes.current.textMain24),
              buttons
            ]
        );
      }),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.inbox, size: 60, color: _textMuted),
            const SizedBox(height: 16),
            Text('No approvals match this filter.', style: TextStyle(color: _textMuted, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  // --- FIXED: Action Modal (Width & Brackets) ---
  void _showActionModal(String action, Map<String, dynamic> item) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450), // YAHAN WIDTH FIX KI HAI
          child: _GlassCard(
            padding: const EdgeInsets.all(24),
            leftBorderColor: _tealHighlight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$action Request', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textMain)),
                const SizedBox(height: 8),
                Text('Processing item: ${item['title']}', style: TextStyle(fontSize: 13, color: _textMuted)),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  style: TextStyle(color: _textMain),
                  decoration: InputDecoration(
                    hintText: action == 'Reject' ? 'Please provide a reason (Required)' : 'Add optional note...',
                    hintStyle: TextStyle(color: _textMuted.withValues(alpha: 0.5)),
                    filled: true,
                    fillColor: _bgColor.withValues(alpha: 0.8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _tealHighlight)),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: _textMuted))),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        if (action == 'Reject' && noteController.text.trim().isEmpty) {
                          _showToast('Reason is required to reject', isError: true);
                          return;
                        }
                        Navigator.pop(ctx);

                        try {
                          await ref.read(leadServiceProvider).updateApprovalStatus(
                            leadId: item['raw']['id'],
                            status: action == 'Approve' ? 'approved' : 'rejected',
                            note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
                          );
                          _showToast('$action confirmed successfully!');
                        } catch (e) {
                          _showToast('Error: $e', isError: true);
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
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

// --- PERMANENT FIXED Glass Card Widget ---
class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? leftBorderColor;

  const _GlassCard({required this.child, this.padding = EdgeInsets.zero, this.leftBorderColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(color: _tealHighlight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leftBorderColor != null)
              Container(width: 4, color: leftBorderColor),
            Expanded(
              child: Padding(
                padding: padding,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}