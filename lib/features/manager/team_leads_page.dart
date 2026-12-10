import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:universal_html/html.dart' as html;
import '../leads/add_lead_screen.dart';
import '../leads/lead_detail_screen.dart';
import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';
import '../../providers/theme_provider.dart';

class TeamLeadsPage extends ConsumerStatefulWidget {
  final String? initialLeadId;
  const TeamLeadsPage({super.key, this.initialLeadId});

  @override
  ConsumerState<TeamLeadsPage> createState() => _TeamLeadsPageState();
}

class _TeamLeadsPageState extends ConsumerState<TeamLeadsPage> {
  // Filters
  String _searchQuery = '';
  String? _statusFilter;
  String? _agentFilter;
  bool _onlyUnapproved = false;

  // View Mode Toggle
  bool _isCardView = true;

  final _searchController = TextEditingController();

  final Map<String, String> _statusOptions = {
    'new': 'New',
    'contacted': 'Contacted',
    'interested': 'Interested',
    'meeting_scheduled': 'Meeting Scheduled',
    'meeting_completed': 'Meeting Completed',
    'quotation_sent': 'Quotation Sent',
    'won': 'Won',
    'lost': 'Lost',
  };

  @override
  void initState() {
    super.initState();
    if (widget.initialLeadId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LeadDetailScreen(
              leadId: widget.initialLeadId!,
              canAssign: true,
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: tt.bodyMedium?.copyWith(
            color: isError ? theme.textMain : theme.bgColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isError ? theme.dangerColor : theme.tealHighlight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _exportLeadsToCsv(List<Map<String, dynamic>> leads) {
    List<List<dynamic>> rows = [
      ['Lead Code', 'Business Name', 'Contact Person', 'Phone', 'Status', 'Approval Status', 'Assigned Agent', 'Budget']
    ];

    for (var lead in leads) {
      rows.add([
        lead['lead_code'] ?? '',
        lead['business_name'] ?? '',
        lead['contact_person'] ?? '',
        lead['phone'] ?? '',
        lead['status'] ?? '',
        lead['approval_status'] ?? '',
        lead['owner_name'] ?? 'Unassigned',
        lead['budget_pkr'] ?? ''
      ]);
    }

    String csvData = const ListToCsvConverter().convert(rows);

    if (kIsWeb) {
      final bytes = html.Blob([csvData], 'text/csv');
      final url = html.Url.createObjectUrlFromBlob(bytes);
      html.AnchorElement(href: url)
        ..setAttribute("download", "Team_Leads_Export.csv")
        ..click();
      html.Url.revokeObjectUrl(url);

      _showToast('Leads exported successfully!');
    } else {
      _showToast('CSV Export only works on Web version.', isError: true);
    }
  }

  List<Map<String, dynamic>> _filterLeads(List<Map<String, dynamic>> allLeads) {
    return allLeads.where((l) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = (l['business_name']?.toString().toLowerCase().contains(q) ?? false) ||
            (l['lead_code']?.toString().toLowerCase().contains(q) ?? false) ||
            (l['phone']?.toString().toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      if (_statusFilter != null && l['status'] != _statusFilter) return false;
      if (_agentFilter != null) {
        if (_agentFilter == 'Unassigned') {
          if (l['owner_id'] != null && l['owner_id'].toString().trim().isNotEmpty && l['owner_id'].toString().trim().toLowerCase() != 'null') return false;
        } else {
          if (l['owner_id'] != _agentFilter) return false;
        }
      }
      if (_onlyUnapproved && l['approval_status'] != 'pending') return false;
      return true;
    }).toList();
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;
    final leadsAsync = ref.watch(leadsStreamProvider);
    final agentsAsync = ref.watch(agentsStreamProvider);

    return Scaffold(
      backgroundColor: theme.bgColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: leadsAsync.when(
            loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
            error: (err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Error: $err', style: tt.bodyLarge?.copyWith(color: theme.dangerColor)),
              ),
            ),
            data: (allLeads) {
              final agentsList = agentsAsync.value ?? [];

              final Map<String, String> agentNames = {};
              for (var a in agentsList) {
                agentNames[a['id'].toString()] = a['full_name']?.toString() ?? 'Unknown';
              }

              final leadsWithNames = allLeads.map((lead) {
                final ownerId = lead['owner_id']?.toString();
                final hasValidOwner = ownerId != null && ownerId.trim().isNotEmpty && ownerId.trim().toLowerCase() != 'null';
                return {
                  ...lead,
                  'owner_name': hasValidOwner ? (agentNames[ownerId] ?? 'Unknown Agent') : null,
                };
              }).toList();

              final filtered = _filterLeads(leadsWithNames);

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(filtered, theme),
                    const SizedBox(height: 24),
                    _buildStatsGrid(leadsWithNames, theme),
                    const SizedBox(height: 24),
                    AppPanel(
                      title: 'Team Leads (${filtered.length})',
                      headerIcon: Icons.groups_outlined,
                      headerGradient: theme.purpleGrad,
                      headerTrailing: _buildViewToggle(),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildFilters(agentsList, theme),
                            const SizedBox(height: 16),
                            if (filtered.isEmpty)
                              _buildEmptyState(theme)
                            else
                              _buildLeadsBody(filtered, theme),
                          ],
                        ),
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

  // ---------------------------------------------------------------- header

  Widget _buildHeader(List<Map<String, dynamic>> filteredLeads, ThemeModel theme) {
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
                Text('Team Leads', style: tt.headlineMedium?.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Manage and track all sales leads across your team.',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _exportLeadsToCsv(filteredLeads),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Export CSV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddLeadScreen(canAssign: true)));
                  if (res == true) {}
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Lead'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: theme.blueGrad.colors.last,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViewToggle() {
    Widget btn(IconData icon, bool active, VoidCallback onTap) => InkWell(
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

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.view_list, !_isCardView, () => setState(() => _isCardView = false)),
          btn(Icons.grid_view, _isCardView, () => setState(() => _isCardView = true)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- KPIs

  Widget _buildStatsGrid(List<Map<String, dynamic>> leads, ThemeModel theme) {
    int unassigned = 0;
    for (var l in leads) {
      final owner = l['owner_id'];
      if (owner == null || owner.toString().trim().isEmpty || owner.toString().trim().toLowerCase() == 'null') {
        unassigned++;
      }
    }

    int won = leads.where((l) => l['status']?.toString().toLowerCase() == 'won').length;

    double pipelineValue = 0.0;
    for (var l in leads) {
      final status = l['status']?.toString().toLowerCase();
      if (status != 'won' && status != 'lost') {
        final budget = l['budget_pkr'];
        if (budget != null) {
          if (budget is num) {
            pipelineValue += budget.toDouble();
          } else {
            pipelineValue += double.tryParse(budget.toString()) ?? 0.0;
          }
        }
      }
    }

    String pipelineStr = pipelineValue >= 1000000
        ? 'Rs. ${(pipelineValue / 1000000).toStringAsFixed(2)}M'
        : 'Rs. ${(pipelineValue / 1000).toStringAsFixed(1)}K';

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Team Leads',
          value: '${leads.length}',
          icon: Icons.groups_outlined,
          gradient: theme.blueGrad,
          trendText: 'Across all agents',
          onTap: () => setState(() {
            _statusFilter = null;
            _agentFilter = null;
            _onlyUnapproved = false;
          }),
        ),
        AppKpiCard(
          title: 'Unassigned Leads',
          value: '$unassigned',
          icon: Icons.person_off_outlined,
          gradient: theme.orangeGrad,
          trendText: 'Need distribution',
          onTap: () => setState(() => _agentFilter = 'Unassigned'),
        ),
        AppKpiCard(
          title: 'Leads Won',
          value: '$won',
          icon: Icons.check_circle_outline,
          gradient: theme.greenGrad,
          trendText: 'This month',
          onTap: () => setState(() => _statusFilter = 'won'),
        ),
        AppKpiCard(
          title: 'Pipeline Value',
          value: pipelineStr,
          icon: Icons.account_balance_wallet_outlined,
          gradient: theme.purpleGrad,
          trendText: 'Active leads value',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- filters

  Widget _buildFilters(List<Map<String, dynamic>> agentsList, ThemeModel theme) {
    final tt = theme.textTheme;
    final itemStyle = tt.bodySmall?.copyWith(color: theme.textMain);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 280,
          height: 40,
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search by Lead ID, Client Name, Phone...',
              prefixIcon: Icon(Icons.search, color: theme.textMuted, size: 18),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        _buildDropdown<String>(
          theme,
          value: _statusFilter,
          hint: 'Status: All',
          items: [null, ..._statusOptions.keys].map((k) => DropdownMenuItem(
            value: k,
            child: Text(k == null ? 'Status: All' : _statusOptions[k]!, style: itemStyle),
          )).toList(),
          onChanged: (v) => setState(() => _statusFilter = v),
        ),
        _buildDropdown<String>(
          theme,
          value: _agentFilter,
          hint: 'Agent: All',
          items: [
            DropdownMenuItem(value: null, child: Text('Agent: All', style: itemStyle)),
            DropdownMenuItem(value: 'Unassigned', child: Text('Unassigned', style: itemStyle)),
            ...agentsList.map((a) => DropdownMenuItem(
              value: a['id'] as String,
              child: Text(a['full_name'] as String? ?? 'Unknown', style: itemStyle),
            ))
          ],
          onChanged: (v) => setState(() => _agentFilter = v),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: _onlyUnapproved,
              activeColor: theme.tealHighlight,
              onChanged: (v) => setState(() => _onlyUnapproved = v ?? false),
            ),
            Text('Only Unapproved', style: tt.bodySmall),
          ],
        )
      ],
    );
  }

  Widget _buildDropdown<T>(
      ThemeModel theme, {
        required T? value,
        required String hint,
        required List<DropdownMenuItem<T>> items,
        required void Function(T?) onChanged,
      }) {
    final tt = theme.textTheme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint, style: tt.bodySmall),
          dropdownColor: theme.glassBg,
          style: tt.bodySmall?.copyWith(color: theme.textMain),
          icon: Icon(Icons.arrow_drop_down, color: theme.textMuted, size: 18),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- body

  Widget _buildLeadsBody(List<Map<String, dynamic>> leads, ThemeModel theme) {
    final isWideScreen = MediaQuery.sizeOf(context).width > 1000;
    final showTable = !_isCardView && isWideScreen;

    if (showTable) {
      return Column(
        children: [
          _tableHeader(theme),
          Divider(color: theme.borderColor, height: 24),
          for (var i = 0; i < leads.length; i++) ...[
            if (i > 0) Divider(color: theme.borderColor, height: 1),
            _leadRow(leads[i], theme),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = 16;
        final double w = constraints.maxWidth;
        final int cols = w >= 900 ? 3 : (w >= 560 ? 2 : 1);
        final double cardWidth = (w - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final lead in leads)
              SizedBox(width: cardWidth, child: _leadCard(lead, theme)),
          ],
        );
      },
    );
  }

  Widget _tableHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    Widget h(String text, int flex) => Expanded(
      flex: flex,
      child: Text(text.toUpperCase(), style: tt.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
    );

    return Row(
      children: [
        h('Lead Details', 4),
        h('Contact', 3),
        h('Status', 2),
        h('Assigned To', 3),
        h('Approval', 2),
        h('Actions', 2),
      ],
    );
  }

  Widget _leadRow(Map<String, dynamic> lead, ThemeModel theme) {
    final tt = theme.textTheme;
    final ownerName = lead['owner_name'] as String?;
    final isApproved = lead['approval_status'] == 'approved';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lead['business_name'] ?? 'Unknown', style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                Text(lead['lead_code'] ?? '', style: tt.labelSmall?.copyWith(fontFamily: 'monospace')),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(lead['phone'] ?? 'N/A', style: tt.bodySmall?.copyWith(fontFamily: 'monospace'), overflow: TextOverflow.ellipsis),
          ),
          Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _statusPill(lead['status'] ?? 'new', theme))),
          Expanded(
            flex: 3,
            child: ownerName != null
                ? Row(children: [
              CircleAvatar(
                radius: 10,
                backgroundColor: theme.tealHighlight.withValues(alpha: 0.2),
                child: Text(
                  ownerName.isNotEmpty ? ownerName[0] : '?',
                  style: tt.labelSmall?.copyWith(color: theme.tealHighlight),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(ownerName, style: tt.bodySmall, overflow: TextOverflow.ellipsis))
            ])
                : Text('Unassigned', style: tt.bodySmall?.copyWith(color: theme.dangerColor, fontStyle: FontStyle.italic)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              isApproved ? 'Approved' : 'Pending',
              style: tt.bodySmall?.copyWith(color: isApproved ? theme.successColor : theme.dangerColor, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility, size: 20, color: theme.tealHighlight),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => LeadDetailScreen(leadId: lead['id'], canAssign: true)));
                  },
                  tooltip: 'View / Edit Details',
                ),
                IconButton(
                  icon: Icon(Icons.person_add, size: 20, color: theme.tealHighlight),
                  onPressed: () => _showAssignDialog(lead),
                  tooltip: 'Assign / Reassign Agent',
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _leadCard(Map<String, dynamic> lead, ThemeModel theme) {
    final tt = theme.textTheme;
    final ownerName = lead['owner_name'] as String?;
    final isApproved = lead['approval_status'] == 'approved';

    return Material(
      color: theme.surfaceSubtle,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lead['business_name'] ?? 'Unknown', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(lead['lead_code'] ?? '', style: tt.labelSmall?.copyWith(fontFamily: 'monospace')),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _statusPill(lead['status'] ?? 'new', theme),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: theme.borderColor, height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.phone, size: 14, color: theme.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(lead['phone'] ?? 'N/A', style: tt.labelSmall?.copyWith(fontFamily: 'monospace'), overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                Text(
                  isApproved ? 'Approved' : 'Pending',
                  style: tt.labelSmall?.copyWith(color: isApproved ? theme.successColor : theme.dangerColor, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.person, size: 14, color: theme.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ownerName ?? 'Unassigned',
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelSmall?.copyWith(color: ownerName != null ? theme.textMain : theme.dangerColor),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.visibility, size: 18, color: theme.tealHighlight),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => LeadDetailScreen(leadId: lead['id'], canAssign: true)));
                  },
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  tooltip: 'View / Edit Details',
                ),
                TextButton.icon(
                  onPressed: () => _showAssignDialog(lead),
                  icon: Icon(Icons.person_add, size: 16, color: theme.tealHighlight),
                  label: Text(
                    ownerName == null ? 'Assign' : 'Reassign',
                    style: tt.labelSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: theme.tealHighlight.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    minimumSize: Size.zero,
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String status, ThemeModel theme) {
    Color color;
    switch (status) {
      case 'won': color = theme.successColor; break;
      case 'lost': color = theme.dangerColor; break;
      case 'new': color = theme.tealHighlight; break;
      case 'interested': color = theme.goldLight; break;
      case 'quotation_sent': color = theme.goldLight; break;
      default: color = theme.tealHighlight;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusOptions[status] ?? status,
        style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  // ---------------------------------------------------------------- dialog

  void _showAssignDialog(Map<String, dynamic> lead) {
    String? selectedAgent = lead['owner_id'];
    final agentsList = ref.read(agentsStreamProvider).value ?? [];
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            backgroundColor: theme.glassBg,
            title: Text('Assign Lead', style: tt.titleLarge),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Select an active Sales Agent to distribute this lead.', style: tt.bodySmall),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    initialValue: selectedAgent,
                    isExpanded: true,
                    hint: const Text('Select Agent'),
                    dropdownColor: theme.glassBg,
                    items: agentsList
                        .map((a) => DropdownMenuItem(
                      value: a['id'] as String,
                      child: Text(a['full_name'] as String? ?? 'Unknown', overflow: TextOverflow.ellipsis),
                    ))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => selectedAgent = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (selectedAgent == null) return;
                  try {
                    await Supabase.instance.client.from('leads').update({'owner_id': selectedAgent}).eq('id', lead['id']);
                    if (ctx.mounted) Navigator.pop(ctx);
                    _showToast('Lead assigned successfully!');
                  } catch (e) {
                    _showToast('Error: $e', isError: true);
                  }
                },
                child: const Text('Assign'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeModel theme) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.filter_list_off, size: 60, color: theme.textMuted),
            const SizedBox(height: 16),
            Text('No leads match your filters.', style: theme.textTheme.bodyLarge?.copyWith(color: theme.textMuted)),
          ],
        ),
      ),
    );
  }
}