import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class SalesDocumentsPage extends ConsumerStatefulWidget {
  const SalesDocumentsPage({super.key});

  @override
  ConsumerState<SalesDocumentsPage> createState() => _SalesDocumentsPageState();
}

class _SalesDocumentsPageState extends ConsumerState<SalesDocumentsPage> {
  int _activeTab = 0; // 0 = Sales, 1 = Documents

  // Har build par current theme se hi colors lete hain.
  ThemeModel get theme => AppThemes.current;

  @override
  Widget build(BuildContext context) {
    // Theme badalne par yeh page rebuild hoga.
    ref.watch(themeModeProvider);

    final leadsAsync = ref.watch(leadsStreamProvider);
    final agentsAsync = ref.watch(agentsStreamProvider);
    final docsAsync = ref.watch(documentsStreamProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: leadsAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Error: $e', style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
            ),
          ),
          data: (allLeads) {
            // 1. Won leads (recent sales)
            final wonLeads = allLeads
                .where((l) => l['status']?.toString().toLowerCase() == 'won')
                .toList();

            // 2. Owner names
            final Map<String, String> agentNames = {};
            for (final a in (agentsAsync.valueOrNull ?? const [])) {
              agentNames[a['id'].toString()] = a['full_name']?.toString() ?? 'Unknown';
            }

            // 3. Stats
            double totalRevenue = 0.0;
            for (final l in wonLeads) {
              final budget = l['budget_pkr'];
              if (budget != null) {
                totalRevenue += (budget is num)
                    ? budget.toDouble()
                    : (double.tryParse(budget.toString()) ?? 0.0);
              }
            }
            final String revenueStr = totalRevenue >= 1000000
                ? 'Rs. ${(totalRevenue / 1000000).toStringAsFixed(2)}M'
                : 'Rs. ${(totalRevenue / 1000).toStringAsFixed(1)}K';

            final docsList = docsAsync.valueOrNull ?? const [];

            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildStatsGrid(wonLeads.length, revenueStr, docsList.length),
                const SizedBox(height: 24),
                _buildTabs(),
                const SizedBox(height: 20),
                if (_activeTab == 0) _buildSalesTable(wonLeads, agentNames),
                if (_activeTab == 1) _buildDocumentsGrid(docsList),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER (Dashboard hero banner jaisa)
  // ---------------------------------------------------------------------------
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: theme.tealHighlight.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sales & Documents',
                  style: theme.textTheme.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track your team\'s revenue, closed deals, and shared files.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload Document', style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STATS (gradient KPI cards)
  // ---------------------------------------------------------------------------
  Widget _buildStatsGrid(int dealsCount, String revenue, int docsCount) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Revenue',
          value: revenue,
          icon: Icons.monetization_on,
          gradient: theme.orangeGrad,
          trendText: 'Lifetime won',
        ),
        AppKpiCard(
          title: 'Deals Closed',
          value: '$dealsCount',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'Successfully won',
        ),
        AppKpiCard(
          title: 'Total Documents',
          value: '$docsCount',
          icon: Icons.folder_open,
          gradient: theme.purpleGrad,
          trendText: 'Uploaded files',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TABS
  // ---------------------------------------------------------------------------
  Widget _buildTabs() {
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.borderColor))),
      child: Row(
        children: [
          _tabButton('Sales & Revenue', 0, Icons.trending_up),
          const SizedBox(width: 24),
          _tabButton('Documents', 1, Icons.folder_open),
        ],
      ),
    );
  }

  Widget _tabButton(String title, int index, IconData icon) {
    final isActive = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      child: Container(
        padding: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: isActive ? theme.tealHighlight : Colors.transparent, width: 2),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isActive ? theme.tealHighlight : theme.textMuted),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? theme.tealHighlight : theme.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: SALES TABLE
  // ---------------------------------------------------------------------------
  Widget _buildSalesTable(List<Map<String, dynamic>> wonLeads, Map<String, String> agentNames) {
    return AppPanel(
      title: 'Recent Sales',
      headerIcon: Icons.trending_up,
      headerGradient: theme.greenGrad,
      headerTrailing: Text(
        '${wonLeads.length} won',
        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
      ),
      child: wonLeads.isEmpty
          ? Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text('No won deals yet.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted)),
        ),
      )
          : SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 800,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _th('Client Name', 3),
                  _th('Sales Agent', 3),
                  _th('Amount', 2),
                  _th('Status', 2),
                ],
              ),
              Divider(color: theme.borderColor, height: 24),
              for (final lead in wonLeads) _buildSaleRow(lead, agentNames),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaleRow(Map<String, dynamic> lead, Map<String, String> agentNames) {
    final ownerName = agentNames[lead['owner_id']?.toString()] ?? 'Unassigned';
    final budget = lead['budget_pkr'];
    final num budgetNum = budget is num ? budget : (double.tryParse('$budget') ?? 0);
    final amount = budget != null ? 'Rs. ${budgetNum.toStringAsFixed(0)}' : 'N/A';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              (lead['business_name'] ?? 'Unknown').toString(),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(ownerName, style: theme.textTheme.bodySmall?.copyWith(color: theme.textMuted, fontSize: 13)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              amount,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.goldLight, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.successColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Won',
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.successColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _th(String text, int flex) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: DOCUMENTS GRID
  // ---------------------------------------------------------------------------
  String _dateOnly(dynamic value) {
    final str = value?.toString() ?? '';
    return str.length >= 10 ? str.substring(0, 10) : 'Recently';
  }

  Widget _buildDocumentsGrid(List<Map<String, dynamic>> docs) {
    return AppPanel(
      title: 'Shared Documents',
      headerIcon: Icons.folder_open,
      headerGradient: theme.purpleGrad,
      headerTrailing: Text(
        '${docs.length} files',
        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
      ),
      child: docs.isEmpty
          ? Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text('No documents uploaded yet.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.textMuted)),
        ),
      )
          : LayoutBuilder(
        builder: (context, constraints) {
          final int crossAxisCount = constraints.maxWidth > 1000 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 2.8,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) => _buildDocCard(docs[index]),
          );
        },
      ),
    );
  }

  Widget _buildDocCard(Map<String, dynamic> doc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: theme.purpleGrad,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.insert_drive_file, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  (doc['file_name'] ?? 'Document').toString(),
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Uploaded: ${_dateOnly(doc['created_at'])}',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}