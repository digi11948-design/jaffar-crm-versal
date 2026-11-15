import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:csv/csv.dart';
import 'package:universal_html/html.dart' as html;
import '../../core/widgets/cyber_background.dart';
import '../leads/add_lead_screen.dart';
import '../leads/lead_detail_screen.dart';
import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class TeamLeadsPage extends ConsumerStatefulWidget {
  final String? initialLeadId;
  const TeamLeadsPage({super.key, this.initialLeadId});

  @override
  ConsumerState<TeamLeadsPage> createState() => _TeamLeadsPageState();
}

class _TeamLeadsPageState extends ConsumerState<TeamLeadsPage> {
  List<Map<String, dynamic>> _agents = [];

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
    _fetchAgents();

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

  Future<void> _fetchAgents() async {
    try {
      final agentsRes = await Supabase.instance.client
          .from('profiles')
          .select('id, full_name')
          .eq('role', 'sales_agent')
          .order('full_name');

      if (mounted) {
        setState(() {
          _agents = List<Map<String, dynamic>>.from(agentsRes as List);
        });
      }
    } catch (e) {
      if (mounted) _showToast('Error loading agents: $e', isError: true);
    }
  }

  void _showToast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: TextStyle(
            color: isError ? AppThemes.current.textMain : _bgColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isError ? AppThemes.current.dangerColorAccent : _tealHighlight,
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
    final bytes = html.Blob([csvData], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(bytes);
    html.AnchorElement(href: url)
      ..setAttribute("download", "Team_Leads_Export.csv")
      ..click();
    html.Url.revokeObjectUrl(url);

    _showToast('Leads exported successfully!');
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

  @override
  Widget build(BuildContext context) {
    final leadsAsync = ref.watch(leadsStreamProvider);

    return CyberBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1300),
            child: leadsAsync.when(
              loading: () => Center(child: CircularProgressIndicator(color: _tealHighlight)),
              error: (err, stack) => Center(child: Text('Error: $err', style: TextStyle(color: _textMain))),
              data: (allLeads) {
                final Map<String, String> agentNames = {};
                for (var a in _agents) {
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

                // --- DEBUG PRINT (Yahan console mein dekhein) ---
                if (leadsWithNames.isNotEmpty) {
                  print("=== LEAD DEBUG ===");
                  print("Total Leads: ${leadsWithNames.length}");
                  print("First Lead ID: '${leadsWithNames.first['owner_id']}', Name: '${leadsWithNames.first['owner_name']}', Status: '${leadsWithNames.first['status']}', Budget: '${leadsWithNames.first['budget_pkr']}'");
                }
                // ---------------------------------------------

                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildHeader(filtered),
                    const SizedBox(height: 24),
                    _buildStatsGrid(leadsWithNames),
                    const SizedBox(height: 24),
                    _buildFilters(),
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      _buildEmptyState()
                    else
                      _buildLeadsBody(filtered),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(List<Map<String, dynamic>> filteredLeads) {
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
                Text('Team Leads', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
                const SizedBox(height: 4),
                Text('Manage and track all sales leads across your team.', style: TextStyle(color: _textMuted)),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: _bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => setState(() => _isCardView = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: !_isCardView ? _tealHighlight.withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(Icons.view_list, size: 20, color: !_isCardView ? _tealHighlight : _textMuted),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _isCardView = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: _isCardView ? _tealHighlight.withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Icon(Icons.grid_view, size: 20, color: _isCardView ? _tealHighlight : _textMuted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _exportLeadsToCsv(filteredLeads),
                icon: const Icon(Icons.download, size: 16),
                label: const Text('Export CSV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _tealHighlight,
                  side: BorderSide(color: _borderColor),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddLeadScreen(canAssign: true)));
                  if (res == true) {}
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Lead'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _tealHighlight,
                  foregroundColor: _bgColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // YAHAN FIX HAI: Bilkul direct owner_id par check kar rahe hain
  Widget _buildStatsGrid(List<Map<String, dynamic>> leads) {
    int unassigned = 0;
    for (var l in leads) {
      final owner = l['owner_id'];
      if (owner == null || owner.toString().trim().isEmpty || owner.toString().trim().toLowerCase() == 'null') {
        unassigned++;
      }
    }

    int won = leads.where((l) {
      return l['status']?.toString().toLowerCase() == 'won';
    }).length;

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
        _buildStatCard('Total Team Leads', '${leads.length}', 'Across all agents', _tealHighlight),
        _buildStatCard('Unassigned Leads', '$unassigned', 'Need distribution', AppThemes.current.dangerColorAccent),
        _buildStatCard('Leads Won', '$won', 'This month', AppThemes.current.successColorAccent),
        _buildStatCard('Pipeline Value', pipelineStr, 'Active leads value', _goldLight),
      ],
    );
  }

  Widget _buildStatCard(String title, String count, String subtitle, Color borderColor) {
    return SizedBox(
      width: 230,
      child: _GlassCard(
        padding: const EdgeInsets.all(20),
        leftBorderColor: borderColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textMuted, letterSpacing: 1.0)),
            const SizedBox(height: 8),
            Text(count, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: _textMain)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(fontSize: 12, color: borderColor.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return _GlassCard(
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 250,
            height: 40,
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: TextStyle(color: _textMain, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search by Lead ID, Client Name, Phone...',
                hintStyle: TextStyle(color: _textMuted, fontSize: 12),
                prefixIcon: Icon(Icons.search, color: _textMuted, size: 18),
                filled: true,
                fillColor: _bgColor,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _tealHighlight)),
              ),
            ),
          ),
          _buildDropdown<String>(
            value: _statusFilter,
            hint: 'Status: All',
            items: [null, ..._statusOptions.keys].map((k) => DropdownMenuItem(
              value: k,
              child: Text(k == null ? 'Status: All' : _statusOptions[k]!, style: const TextStyle(fontSize: 12)),
            )).toList(),
            onChanged: (v) => setState(() => _statusFilter = v),
          ),
          _buildDropdown<String>(
            value: _agentFilter,
            hint: 'Agent: All',
            items: [
              const DropdownMenuItem(value: null, child: Text('Agent: All', style: TextStyle(fontSize: 12))),
              const DropdownMenuItem(value: 'Unassigned', child: Text('Unassigned', style: TextStyle(fontSize: 12))),
              ..._agents.map((a) => DropdownMenuItem(
                value: a['id'] as String,
                child: Text(a['full_name'] as String? ?? 'Unknown', style: const TextStyle(fontSize: 12)),
              ))
            ],
            onChanged: (v) => setState(() => _agentFilter = v),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _onlyUnapproved,
                onChanged: (v) => setState(() => _onlyUnapproved = v ?? false),
                fillColor: WidgetStateProperty.resolveWith((states) => _onlyUnapproved ? _tealHighlight : Colors.transparent),
              ),
              Text('Only Unapproved', style: TextStyle(color: _textMuted, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({required T? value, required String hint, required List<DropdownMenuItem<T>> items, required void Function(T?) onChanged}) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint, style: TextStyle(color: _textMuted, fontSize: 12)),
          dropdownColor: _bgColor,
          style: TextStyle(color: _textMain, fontSize: 12),
          icon: Icon(Icons.arrow_drop_down, color: _textMuted, size: 18),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildLeadsBody(List<Map<String, dynamic>> leads) {
    final isWideScreen = MediaQuery.of(context).size.width > 1000;
    final showTable = !_isCardView && isWideScreen;

    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: showTable
          ? Column(
        children: [
          _tableHeader(),
          Divider(color: _borderColor, height: 24),
          ...leads.map((lead) => _leadRow(lead)).toList(),
        ],
      )
          : Wrap(
        spacing: 16,
        runSpacing: 16,
        children: leads.map((lead) {
          return SizedBox(
            width: isWideScreen ? 380 : double.infinity,
            child: _leadCard(lead),
          );
        }).toList(),
      ),
    );
  }

  Widget _tableHeader() {
    Widget h(String text, int flex) => Expanded(
      flex: flex,
      child: Text(text.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textMuted)),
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

  Widget _leadRow(Map<String, dynamic> lead) {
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
                Text(lead['business_name'] ?? 'Unknown', style: TextStyle(fontWeight: FontWeight.bold, color: _textMain), overflow: TextOverflow.ellipsis),
                Text(lead['lead_code'] ?? '', style: TextStyle(fontSize: 11, color: _textMuted, fontFamily: 'monospace')),
              ],
            ),
          ),
          Expanded(flex: 3, child: Text(lead['phone'] ?? 'N/A', style: TextStyle(fontFamily: 'monospace', color: _textMuted, fontSize: 12))),
          Expanded(flex: 2, child: Align(alignment: Alignment.centerLeft, child: _statusPill(lead['status'] ?? 'new'))),
          Expanded(
            flex: 3,
            child: ownerName != null
                ? Row(children: [
              CircleAvatar(radius: 10, backgroundColor: _tealHighlight.withValues(alpha: 0.2), child: Text(ownerName.isNotEmpty ? ownerName[0] : '?', style: TextStyle(fontSize: 10, color: _tealHighlight))),
              const SizedBox(width: 8),
              Expanded(child: Text(ownerName, style: TextStyle(color: _textMain, fontSize: 12), overflow: TextOverflow.ellipsis))
            ])
                : Text('Unassigned', style: TextStyle(color: AppThemes.current.dangerColorAccent, fontSize: 12, fontStyle: FontStyle.italic)),
          ),
          Expanded(
              flex: 2,
              child: Text(
                  isApproved ? 'Approved' : 'Pending',
                  style: TextStyle(color: isApproved ? AppThemes.current.successColorAccent : AppThemes.current.dangerColorAccent, fontSize: 12, fontWeight: FontWeight.bold)
              )
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility, size: 20, color: _tealHighlight),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => LeadDetailScreen(leadId: lead['id'], canAssign: true)));
                  },
                  tooltip: 'View / Edit Details',
                ),
                IconButton(
                  icon: Icon(Icons.person_add, size: 20, color: _tealHighlight),
                  onPressed: () => _showAssignDialog(lead),
                  tooltip: 'Assign / Reassign Agent', // NAYA: Tooltip change
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _leadCard(Map<String, dynamic> lead) {
    final ownerName = lead['owner_name'] as String?;
    final isApproved = lead['approval_status'] == 'approved';

    return Card(
      color: _bgColor,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lead['business_name'] ?? 'Unknown', style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 16), overflow: TextOverflow.ellipsis),
                      Text(lead['lead_code'] ?? '', style: TextStyle(fontSize: 11, color: _textMuted, fontFamily: 'monospace')),
                    ],
                  ),
                ),
                _statusPill(lead['status'] ?? 'new'),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: _borderColor, height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.phone, size: 14, color: _textMuted),
                    const SizedBox(width: 4),
                    Text(lead['phone'] ?? 'N/A', style: TextStyle(fontFamily: 'monospace', color: _textMuted, fontSize: 12)),
                  ],
                ),
                Text(isApproved ? 'Approved' : 'Pending', style: TextStyle(color: isApproved ? AppThemes.current.successColorAccent : AppThemes.current.dangerColorAccent, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.person, size: 14, color: _textMuted),
                    const SizedBox(width: 4),
                    Text(ownerName ?? 'Unassigned', style: TextStyle(color: ownerName != null ? _textMain : AppThemes.current.dangerColorAccent, fontSize: 12)),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.visibility, size: 18, color: _tealHighlight),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => LeadDetailScreen(leadId: lead['id'], canAssign: true)));
                      },
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                      tooltip: 'View / Edit Details',
                    ),
                    TextButton.icon(
                      onPressed: () => _showAssignDialog(lead),
                      icon: Icon(Icons.person_add, size: 16, color: _tealHighlight),
                      // NAYA: Agar ownerName null hai toh 'Assign' warna 'Reassign'
                      label: Text(ownerName == null ? 'Assign' : 'Reassign', style: TextStyle(fontSize: 12, color: _tealHighlight, fontWeight: FontWeight.bold)),
                      style: TextButton.styleFrom(
                        backgroundColor: _tealHighlight.withValues(alpha: 0.1),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        minimumSize: Size.zero,
                      ),
                    ),
                  ],
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String status) {
    Color color;
    switch (status) {
      case 'won': color = AppThemes.current.successColorAccent; break;
      case 'lost': color = AppThemes.current.dangerColorAccent; break;
      case 'new': color = _tealHighlight; break;
      case 'interested': color = _goldLight; break;
      case 'quotation_sent': color = _goldLight; break;
      default: color = _tealHighlight;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(_statusOptions[status] ?? status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _showAssignDialog(Map<String, dynamic> lead) {
    String? selectedAgent = lead['owner_id'];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return Dialog(
            backgroundColor: Colors.transparent,
            child: _GlassCard(
              padding: const EdgeInsets.all(24),
              leftBorderColor: _tealHighlight,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Assign Lead', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textMain)),
                  const SizedBox(height: 8),
                  Text('Select an active Sales Agent to distribute this lead.', style: TextStyle(fontSize: 13, color: _textMuted)),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: _bgColor, borderRadius: BorderRadius.circular(8), border: Border.all(color: _borderColor)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedAgent,
                        isExpanded: true,
                        hint: Text('Select Agent', style: TextStyle(color: _textMuted)),
                        dropdownColor: _bgColor,
                        style: TextStyle(color: _textMain),
                        items: _agents.map((a) => DropdownMenuItem(value: a['id'] as String, child: Text(a['full_name'] as String? ?? 'Unknown'))).toList(),
                        onChanged: (v) => setStateDialog(() => selectedAgent = v),
                      ),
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
                          if (selectedAgent == null) return;
                          try {
                            await Supabase.instance.client.from('leads').update({'owner_id': selectedAgent}).eq('id', lead['id']);
                            Navigator.pop(ctx);
                            _showToast('Lead assigned successfully!');
                          } catch (e) {
                            _showToast('Error: $e', isError: true);
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
                        child: const Text('Assign'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.filter_list_off, size: 60, color: _textMuted),
            const SizedBox(height: 16),
            Text('No leads match your filters.', style: TextStyle(color: _textMuted, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

// --- FIXED Glass Card Widget ---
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
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: leftBorderColor != null ? BorderSide(color: leftBorderColor!, width: 4) : BorderSide.none,
            ),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}