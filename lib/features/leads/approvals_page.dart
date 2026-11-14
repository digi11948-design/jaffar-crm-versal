import 'dart:async'; // Stream ke liye import
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

class ApprovalsPage extends ConsumerStatefulWidget {
  const ApprovalsPage({super.key});

  @override
  ConsumerState<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends ConsumerState<ApprovalsPage> with TickerProviderStateMixin {
  late AnimationController _sphereController;
  late AnimationController _ringController;
  String _selectedFilter = 'All';
  double _mouseX = 0;
  double _mouseY = 0;

  bool _isLoading = true;
  List<Map<String, dynamic>> _approvals = [];

  // Realtime listener ke liye variable
  StreamSubscription<List<Map<String, dynamic>>>? _leadsSubscription;

  List<Map<String, dynamic>> get _filteredList {
    if (_selectedFilter == 'All') return _approvals;
    return _approvals.where((a) => a['category'] == _selectedFilter).toList();
  }

  @override
  void initState() {
    super.initState();
    _sphereController = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
    _ringController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();

    _fetchApprovals(); // Pehli baar load karne ke liye
    _listenToRealtimeLeads(); // Live updates sunne ke liye
  }

  @override
  void dispose() {
    _leadsSubscription?.cancel(); // Page band hone par stream cancel karein
    _sphereController.dispose();
    _ringController.dispose();
    super.dispose();
  }

  // 🔴 NAYA FUNCTION: Realtime Listener
  void _listenToRealtimeLeads() {
    _leadsSubscription = Supabase.instance.client
        .from('leads')
        .stream(primaryKey: ['id'])
        .eq('approval_status', 'pending')
        .listen((data) {
      if (mounted) {
        setState(() {
          _approvals = data.map((lead) {
            return {
              'id': lead['id'],
              'title': 'New Lead: ${lead['business_name']}',
              'category': 'New Lead',
              'agent': 'Sales Agent', // Yahan agent ka naam la sakte hain agar join karein
              'time': 'Just now',
              'note': 'Source: ${lead['source'] ?? 'Unknown'}. Phone: ${lead['phone'] ?? 'N/A'}',
              'icon': Icons.person_add_alt_1,
              'color': Colors.blueAccent,
              'raw': lead,
            };
          }).toList();
          _isLoading = false;
        });
      }
    });
  }

  // Purana function (Initial Load ke liye rakha hai)
  Future<void> _fetchApprovals() async {
    // Agar stream pehle hi data le aaya hai toh loading state skip karein
    if (_approvals.isNotEmpty) return;

    setState(() => _isLoading = true);
    try {
      final db = Supabase.instance.client;
      final res = await db
          .from('leads')
          .select('id, business_name, phone, source, created_at, approval_status')
          .eq('approval_status', 'pending')
          .order('created_at', ascending: false);

      setState(() {
        _approvals = List<Map<String, dynamic>>.from(res as List).map((lead) {
          return {
            'id': lead['id'],
            'title': 'New Lead: ${lead['business_name']}',
            'category': 'New Lead',
            'agent': 'Sales Agent',
            'time': 'Just now',
            'note': 'Source: ${lead['source'] ?? 'Unknown'}. Phone: ${lead['phone'] ?? 'N/A'}',
            'icon': Icons.person_add_alt_1,
            'color': Colors.blueAccent,
            'raw': lead,
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) _showToast('Error loading approvals: $e', isError: true);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: Stack(
        children: [
          // 1. BACKGROUND ANIMATION
          if (AppThemes.current.isDark)
            Positioned.fill(
              child: IgnorePointer(
                child: MouseRegion(
                  onHover: (event) {
                    _mouseX = (event.position.dx - MediaQuery.of(context).size.width / 2) * 0.0005;
                    _mouseY = (event.position.dy - MediaQuery.of(context).size.height / 2) * 0.0005;
                  },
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
            ),

          // 2. MAIN CONTENT (Lazy Loading for Performance)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: CustomScrollView(
                slivers: [
                  // Header & Stats & Filters as Slivers
                  SliverPadding(
                    padding: const EdgeInsets.all(24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildHeader(),
                        const SizedBox(height: 24),
                        _buildStatsGrid(),
                        const SizedBox(height: 24),
                        _buildFilterTabs(),
                        const SizedBox(height: 16),
                        if (_isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(40),
                              child: CircularProgressIndicator(color: Colors.teal),
                            ),
                          )
                        else if (_filteredList.isEmpty)
                          _buildEmptyState(),
                      ]),
                    ),
                  ),

                  // List of Approvals (Lazy Loaded)
                  if (!_isLoading && _filteredList.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildApprovalCard(_filteredList[index]),
                            );
                          },
                          childCount: _filteredList.length,
                        ),
                      ),
                    ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                ],
              ),
            ),
          ),
        ],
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Approvals Inbox', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Review and action pending requests from your team.', style: TextStyle(color: _textMuted)),
            ],
          ),
          ElevatedButton.icon(
            onPressed: _fetchApprovals,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Refresh List'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _tealHighlight,
              foregroundColor: _bgColor,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    int newLeadsCount = _approvals.where((a) => a['category'] == 'New Lead').length;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard('Total Pending', '${_approvals.length}', 'Needs your attention', _tealHighlight),
        _buildStatCard('New Leads', '$newLeadsCount', 'Waiting for approval', Colors.blueAccent),
        _buildStatCard('Lead Updates', '0', 'Meeting notes & status', Colors.orangeAccent),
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

  Widget _buildFilterTabs() {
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
              f == 'All' ? 'All Requests (${_approvals.length})' : f,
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

  Widget _buildApprovalCard(Map<String, dynamic> a) {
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
              style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, side: const BorderSide(color: Colors.redAccent)),
              child: const Text('Reject'),
            ),
          ],
        );

        return isWide
            ? Row(children: [Expanded(child: content), buttons])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [content, const SizedBox(height: 16), const Divider(color: Colors.white24), buttons]);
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

  void _showActionModal(String action, Map<String, dynamic> item) {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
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
                        final db = Supabase.instance.client;
                        final rawLead = item['raw'];
                        if (rawLead != null) {
                          if (action == 'Approve') {
                            await db.from('leads').update({
                              'approval_status': 'approved',
                              'approved_at': DateTime.now().toIso8601String(),
                            }).eq('id', rawLead['id']);
                          } else {
                            await db.from('leads').update({
                              'approval_status': 'rejected',
                              'approval_note': noteController.text.trim(),
                            }).eq('id', rawLead['id']);
                          }
                          _showToast('$action confirmed successfully!');
                        }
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
      ..color = AppThemes.current.tealHighlight.withValues(alpha: 0.1)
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
      ..color = AppThemes.current.goldLight.withValues(alpha: 0.6)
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