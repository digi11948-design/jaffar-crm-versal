import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../leads/add_lead_screen.dart';
import '../leads/lead_detail_screen.dart';

// Theme import
import '../../app_theme.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class TeamLeadsPage extends ConsumerStatefulWidget {
  const TeamLeadsPage({super.key});

  @override
  ConsumerState<TeamLeadsPage> createState() => _TeamLeadsPageState();
}

class _TeamLeadsPageState extends ConsumerState<TeamLeadsPage> with TickerProviderStateMixin {
  late AnimationController _sphereController;
  late AnimationController _ringController;
  double _mouseX = 0;
  double _mouseY = 0;

  bool _isLoading = true;
  List<Map<String, dynamic>> _leads = [];
  List<Map<String, dynamic>> _agents = [];

  // Filters
  String _searchQuery = '';
  String? _statusFilter;
  String? _agentFilter;
  bool _onlyUnapproved = false;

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
    _sphereController = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
    _ringController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
    _fetchData();
  }

  @override
  void dispose() {
    _sphereController.dispose();
    _ringController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final db = Supabase.instance.client;

      // FIX: is_deleted ko false YA NULL dono fetch karein taake agent ki updates show hon
      final leadsRes = await db
          .from('leads')
          .select('id, lead_code, business_name, phone, status, approval_status, owner_id, next_follow_up_at')
          .or('is_deleted.eq.false,is_deleted.is.null')
          .order('created_at', ascending: false);

      final agentsRes = await db
          .from('profiles')
          .select('id, full_name')
          .eq('role', 'sales_agent')
          .eq('status', 'active')
          .order('full_name');

      final agentsList = List<Map<String, dynamic>>.from(agentsRes as List);

      final Map<String, String> agentNames = {};
      for (var a in agentsList) {
        agentNames[a['id'] as String] = a['full_name'] as String? ?? 'Unknown';
      }

      final leadsList = List<Map<String, dynamic>>.from(leadsRes as List).map((lead) {
        final ownerId = lead['owner_id'] as String?;
        return {
          ...lead,
          'owner_name': ownerId != null ? (agentNames[ownerId] ?? 'Assigned Agent') : null,
        };
      }).toList();

      setState(() {
        _leads = leadsList;
        _agents = agentsList;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) _showToast('Error loading data: $e', isError: true);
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
            color: isError ? Colors.white : _bgColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isError ? Colors.redAccent : _tealHighlight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredLeads {
    return _leads.where((l) {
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
          if (l['owner_id'] != null) return false;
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
    return Scaffold(
      backgroundColor: _bgColor,
      body: MouseRegion(
        onHover: (event) {
          setState(() {
            _mouseX = (event.position.dx - MediaQuery.of(context).size.width / 2) * 0.0005;
            _mouseY = (event.position.dy - MediaQuery.of(context).size.height / 2) * 0.0005;
          });
        },
        child: Stack(
          children: [
            if (AppThemes.current.isDark)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_sphereController, _ringController]),
                    builder: (context, child) {
                      return CustomPaint(
                        painter: _CyberBackgroundPainter(
                          sphereValue: _sphereController.value,
                          ringValue: _ringController.value,
                          mouseX: _mouseX,
                          mouseY: _mouseY,
                        ),
                      );
                    },
                  ),
                ),
              ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1300),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildFilters(),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      Center(
                          child: Padding(
                              padding: const EdgeInsets.all(40),
                              child: CircularProgressIndicator(color: _tealHighlight)
                          )
                      )
                    else if (_filteredLeads.isEmpty)
                      _buildEmptyState()
                    else
                      _buildLeadsTable(),
                  ],
                ),
              ),
            ),
          ],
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
                Text('Team Leads', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
                const SizedBox(height: 4),
                Text('Manage and track all sales leads across your team.', style: TextStyle(color: _textMuted)),
              ],
            ),
          ),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _showToast('Exporting leads as CSV...'),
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
                  if (res == true) _fetchData();
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('+ Add Lead'),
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

  Widget _buildStatsGrid() {
    int unassigned = _leads.where((l) => l['owner_id'] == null).length;
    int won = _leads.where((l) => l['status'] == 'won').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard('Total Team Leads', '${_leads.length}', 'Across all agents', _tealHighlight),
        _buildStatCard('Unassigned Leads', '$unassigned', 'Need distribution', Colors.redAccent),
        _buildStatCard('Leads Won', '$won', 'This month', Colors.greenAccent),
        _buildStatCard('Pipeline Value', 'Rs. 2.5M', 'Active leads value', _goldLight),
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

  Widget _buildLeadsTable() {
    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(builder: (context, constraints) {
        // Threshold barha diya taake table aur buttons aaram se fit hon
        final isWide = constraints.maxWidth > 1100;

        if (isWide) {
          return Column(
            children: [
              _tableHeader(),
              Divider(color: _borderColor, height: 24),
              ..._filteredLeads.map((lead) => _leadRow(lead)).toList(),
            ],
          );
        } else {
          return Column(
            children: _filteredLeads.map((lead) => _leadCard(lead)).toList(),
          );
        }
      }),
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
        h('Actions', 2), // Space manage ki gayi hai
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
                : const Text('Unassigned', style: TextStyle(color: Colors.redAccent, fontSize: 12, fontStyle: FontStyle.italic)),
          ),
          Expanded(
              flex: 2,
              child: Text(
                  isApproved ? 'Approved' : 'Pending',
                  style: TextStyle(color: isApproved ? Colors.greenAccent : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)
              )
          ),
          // FIX: Buttons ko Icons mein badal diya taake jagah bache aur "Assign" nazar aaye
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
                  tooltip: 'View Details',
                ),
                IconButton(
                  icon: Icon(Icons.person_add, size: 20, color: Colors.blueAccent),
                  onPressed: () => _showAssignDialog(lead),
                  tooltip: 'Assign Agent',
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
      margin: const EdgeInsets.only(bottom: 12),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lead['phone'] ?? 'N/A', style: TextStyle(fontFamily: 'monospace', color: _textMuted, fontSize: 12)),
                Text(isApproved ? 'Approved' : 'Pending', style: TextStyle(color: isApproved ? Colors.greenAccent : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            // FIX: Mobile view mein Assign button ko clear aur visible banaya
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.person, size: 14, color: _textMuted),
                    const SizedBox(width: 4),
                    Text(ownerName ?? 'Unassigned', style: TextStyle(color: ownerName != null ? _textMain : Colors.redAccent, fontSize: 12)),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => _showAssignDialog(lead),
                  icon: Icon(Icons.person_add, size: 16, color: _tealHighlight),
                  label: Text('Assign', style: TextStyle(fontSize: 12, color: _tealHighlight, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    backgroundColor: _tealHighlight.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  ),
                ),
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
      case 'won': color = Colors.greenAccent; break;
      case 'lost': color = Colors.redAccent; break;
      case 'new': color = Colors.blueAccent; break;
      case 'interested': color = Colors.orangeAccent; break;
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
                            _fetchData();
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

// --- FIXED Custom Glass Card Widget ---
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
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
      ),
    );
  }
}

// --- 3D Background Painter ---
class _CyberBackgroundPainter extends CustomPainter {
  final double sphereValue;
  final double ringValue;
  final double mouseX;
  final double mouseY;

  _CyberBackgroundPainter({required this.sphereValue, required this.ringValue, required this.mouseX, required this.mouseY});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.7, size.height * 0.3);

    final spherePaint = Paint()
      ..color = const Color(0xFF14B8A6).withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(sphereValue * math.pi * 2 + mouseX);

    for (int i = 0; i < 5; i++) {
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 300, height: 100 + i * 40), spherePaint);
    }
    canvas.restore();

    final ringPaint = Paint()
      ..color = const Color(0xFFF2C14E).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    final particleCount = 60;
    for (int i = 0; i < particleCount; i++) {
      final angle = (i / particleCount) * math.pi * 2 + (ringValue * math.pi * 2);
      final radius = 180 + math.sin(angle * 3) * 20;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius * 0.4;

      canvas.drawCircle(Offset(x, y), 2, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberBackgroundPainter old) => true;
}