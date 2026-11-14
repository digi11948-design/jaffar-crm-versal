import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Theme import (Path check kar lein)
import '../../app_theme.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class SalesDocumentsPage extends ConsumerStatefulWidget {
  const SalesDocumentsPage({super.key});

  @override
  ConsumerState<SalesDocumentsPage> createState() => _SalesDocumentsPageState();
}

class _SalesDocumentsPageState extends ConsumerState<SalesDocumentsPage> with TickerProviderStateMixin {
  late AnimationController _sphereController;
  late AnimationController _ringController;
  double _mouseX = 0;
  double _mouseY = 0;

  int _activeTab = 0; // 0 = Sales, 1 = Documents

  // --- MOCK DATA ---
  final List<Map<String, dynamic>> _recentSales = [
    {'client': 'Zenith Corp', 'agent': 'Beta Agent', 'amount': 'Rs. 450,000', 'date': 'Today, 10:30 AM', 'status': 'Paid'},
    {'client': 'Al-Madina Traders', 'agent': 'Delta Agent', 'amount': 'Rs. 120,000', 'date': 'Yesterday', 'status': 'Pending'},
    {'client': 'Faisalabad Solar Hub', 'agent': 'Gamma Agent', 'amount': 'Rs. 850,000', 'date': '12 Nov 2026', 'status': 'Paid'},
    {'client': 'TechNova Solutions', 'agent': 'Beta Agent', 'amount': 'Rs. 300,000', 'date': '10 Nov 2026', 'status': 'Paid'},
  ];

  final List<Map<String, dynamic>> _documents = [
    {'name': 'Quotation_Zenith.pdf', 'type': 'Quotation', 'size': '2.4 MB', 'date': 'Today', 'icon': Icons.request_quote, 'color': const Color(0xFF14B8A6)},
    {'name': 'Contract_AlMadina.docx', 'type': 'Contract', 'size': '1.1 MB', 'date': 'Yesterday', 'icon': Icons.description, 'color': Colors.blueAccent},
    {'name': 'Invoice_450k_Nov.pdf', 'type': 'Invoice', 'size': '0.8 MB', 'date': '12 Nov 2026', 'icon': Icons.receipt_long, 'color': const Color(0xFFF2C14E)},
    {'name': 'Proposal_Faisalabad.pptx', 'type': 'Proposal', 'size': '5.2 MB', 'date': '10 Nov 2026', 'icon': Icons.slideshow, 'color': Colors.purpleAccent},
  ];

  @override
  void initState() {
    super.initState();
    _sphereController = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
    _ringController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
  }

  @override
  void dispose() {
    _sphereController.dispose();
    _ringController.dispose();
    super.dispose();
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
            // Background Animation (Sirf Dark Mode)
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

            // Main Content
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildStatsGrid(),
                    const SizedBox(height: 24),
                    _buildTabs(),
                    const SizedBox(height: 20),
                    if (_activeTab == 0) _buildSalesTable(),
                    if (_activeTab == 1) _buildDocumentsGrid(),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sales & Documents', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Track your team\'s revenue, closed deals, and shared files.', style: TextStyle(color: _textMuted)),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload Document'),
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
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard('Total Revenue', 'Rs. 1.72M', 'This month', _goldLight),
        _buildStatCard('Deals Closed', '4', 'This month', Colors.greenAccent),
        _buildStatCard('Pending Payments', 'Rs. 120K', '1 Invoice pending', Colors.redAccent),
        _buildStatCard('Total Documents', '${_documents.length}', 'Uploaded files', _tealHighlight),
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

  Widget _buildTabs() {
    return Container(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _borderColor))),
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
          border: Border(bottom: BorderSide(color: isActive ? _tealHighlight : Colors.transparent, width: 2)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isActive ? _tealHighlight : _textMuted),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? _tealHighlight : _textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: SALES TABLE ---
  Widget _buildSalesTable() {
    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Table Header
          Row(
            children: [
              _th('Client Name', 3),
              _th('Sales Agent', 3),
              _th('Amount', 2),
              _th('Date', 2),
              _th('Status', 2),
              const SizedBox(width: 60), // Action space
            ],
          ),
          Divider(color: _borderColor, height: 24),

          // Table Rows
          ..._recentSales.map((sale) => _salesRow(sale)).toList(),
        ],
      ),
    );
  }

  Widget _th(String text, int flex) {
    return Expanded(
      flex: flex,
      child: Text(text.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _textMuted)),
    );
  }

  Widget _salesRow(Map<String, dynamic> sale) {
    final isPaid = sale['status'] == 'Paid';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(sale['client'], style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 13), overflow: TextOverflow.ellipsis)),
          Expanded(flex: 3, child: Text(sale['agent'], style: TextStyle(color: _textMuted, fontSize: 13))),
          Expanded(flex: 2, child: Text(sale['amount'], style: TextStyle(color: isPaid ? _goldLight : _textMain, fontWeight: FontWeight.bold, fontSize: 13))),
          Expanded(flex: 2, child: Text(sale['date'], style: TextStyle(color: _textMuted, fontSize: 12))),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPaid ? Colors.green.withValues(alpha: 0.1) : Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: isPaid ? Colors.green.withValues(alpha: 0.3) : Colors.redAccent.withValues(alpha: 0.3)),
                ),
                child: Text(sale['status'], style: TextStyle(color: isPaid ? Colors.green : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          SizedBox(
            width: 60,
            child: IconButton(
              icon: Icon(Icons.visibility, size: 18, color: _tealHighlight),
              onPressed: () {},
              tooltip: 'View Details',
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 2: DOCUMENTS GRID ---
  Widget _buildDocumentsGrid() {
    return LayoutBuilder(builder: (context, constraints) {
      int crossAxisCount = constraints.maxWidth > 1000 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.5,
        ),
        itemCount: _documents.length,
        itemBuilder: (context, index) {
          final doc = _documents[index];
          return _documentCard(doc);
        },
      );
    });
  }

  Widget _documentCard(Map<String, dynamic> doc) {
    return _GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              color: (doc['color'] as Color).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: (doc['color'] as Color).withValues(alpha: 0.3)),
            ),
            child: Icon(doc['icon'], color: doc['color'], size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(doc['name'], style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 13), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(doc['type'], style: TextStyle(fontSize: 10, color: doc['color'], fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Text('• ${doc['size']}', style: TextStyle(fontSize: 10, color: _textMuted)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Uploaded: ${doc['date']}', style: TextStyle(fontSize: 10, color: _textMuted)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.download, size: 18, color: _textMuted),
            onPressed: () {},
            tooltip: 'Download',
          ),
        ],
      ),
    );
  }
}

// --- Custom Glass Card Widget ---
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