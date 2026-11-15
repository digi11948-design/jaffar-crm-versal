import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
// Web par file download karne ke liye universal_html use hota hai
import 'package:universal_html/html.dart' as html;

// Theme import
import '../../config/app_theme.dart';

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _selectedPeriod = 'This Month';

  // Dynamic Data jo filter ke hisaab se change hoga
  Map<String, dynamic> _currentData = {};

  // Saara Mock Data (Har period ke liye alag)
  final Map<String, Map<String, dynamic>> _reportData = {
    'This Week': {
      'revenue': 'Rs. 1.2M',
      'leads': '120',
      'conversion': '18.5%',
      'deals': '12',
      'chart': [0.2, 0.4, 0.3, 0.6, 0.7, 1.0],
      'agents': [
        {'name': 'Beta Agent', 'deals': 5, 'revenue': 'Rs. 500K', 'target': 80},
        {'name': 'Gamma Agent', 'deals': 4, 'revenue': 'Rs. 400K', 'target': 60},
        {'name': 'Delta Agent', 'deals': 3, 'revenue': 'Rs. 300K', 'target': 40},
      ]
    },
    'This Month': {
      'revenue': 'Rs. 4.85M',
      'leads': '450',
      'conversion': '24.5%',
      'deals': '38',
      'chart': [0.4, 0.55, 0.45, 0.7, 0.85, 1.0],
      'agents': [
        {'name': 'Beta Agent', 'deals': 18, 'revenue': 'Rs. 1.85M', 'target': 95},
        {'name': 'Gamma Agent', 'deals': 12, 'revenue': 'Rs. 1.20M', 'target': 75},
        {'name': 'Delta Agent', 'deals': 8, 'revenue': 'Rs. 0.80M', 'target': 55},
      ]
    },
    'This Quarter': {
      'revenue': 'Rs. 14.5M',
      'leads': '1350',
      'conversion': '28.1%',
      'deals': '115',
      'chart': [0.3, 0.45, 0.6, 0.75, 0.9, 1.0],
      'agents': [
        {'name': 'Gamma Agent', 'deals': 45, 'revenue': 'Rs. 5.5M', 'target': 110},
        {'name': 'Beta Agent', 'deals': 40, 'revenue': 'Rs. 5.0M', 'target': 100},
        {'name': 'Omega Agent', 'deals': 30, 'revenue': 'Rs. 4.0M', 'target': 85},
      ]
    },
    'This Year': {
      'revenue': 'Rs. 55.2M',
      'leads': '5200',
      'conversion': '30.4%',
      'deals': '450',
      'chart': [0.2, 0.35, 0.5, 0.65, 0.8, 1.0],
      'agents': [
        {'name': 'Beta Agent', 'deals': 150, 'revenue': 'Rs. 18.5M', 'target': 120},
        {'name': 'Omega Agent', 'deals': 140, 'revenue': 'Rs. 16.2M', 'target': 115},
        {'name': 'Delta Agent', 'deals': 120, 'revenue': 'Rs. 14.0M', 'target': 95},
      ]
    }
  };

  @override
  void initState() {
    super.initState();
    _currentData = _reportData[_selectedPeriod]!; // Default data load karein
  }

  // --- CSV DOWNLOAD FUNCTION ---
  void _downloadReport() {
    List<List<dynamic>> rows = [
      ['Report Period', _selectedPeriod],
      [],
      ['KPI', 'Value'],
      ['Total Revenue', _currentData['revenue']],
      ['Total Leads', _currentData['leads']],
      ['Conversion Rate', _currentData['conversion']],
      ['Deals Won', _currentData['deals']],
      [],
      ['Top Agents', 'Deals Won', 'Revenue', 'Target (%)'],
    ];

    for (var agent in _currentData['agents']) {
      rows.add([agent['name'], agent['deals'], agent['revenue'], agent['target']]);
    }

    String csvData = const ListToCsvConverter().convert(rows);

    // Web par file download trigger karein
    final bytes = html.Blob([csvData], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(bytes);
    html.AnchorElement(href: url)
      ..setAttribute("download", "Sales_Report_${_selectedPeriod.replaceAll(' ', '_')}.csv")
      ..click();
    html.Url.revokeObjectUrl(url);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('Report Downloaded Successfully!'), backgroundColor: _tealHighlight),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold hata diya hai taake background theme ke sath match kare
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildKpiGrid(),
            const SizedBox(height: 24),
            _buildChartsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _tealHighlight, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reports & Analytics', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Analyze your team\'s performance and sales metrics.', style: TextStyle(color: _textMuted)),
            ],
          ),
          Row(
            children: [
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: _bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPeriod,
                    dropdownColor: _glassBg,
                    style: TextStyle(color: _textMain, fontSize: 13),
                    icon: Icon(Icons.arrow_drop_down, color: _tealHighlight),
                    items: ['This Week', 'This Month', 'This Quarter', 'This Year'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setState(() {
                        _selectedPeriod = newValue!;
                        _currentData = _reportData[_selectedPeriod]!; // Data change
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _downloadReport, // Download function call
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Export Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _tealHighlight,
                  foregroundColor: _bgColor,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid() {
    return LayoutBuilder(builder: (context, constraints) {
      // Screen ke hisaab se card ki width tay karein
      double cardWidth = constraints.maxWidth > 900
          ? (constraints.maxWidth - 48) / 4 // 4 Cards in a row
          : (constraints.maxWidth > 600
          ? (constraints.maxWidth - 16) / 2 // 2 Cards in a row
          : constraints.maxWidth); // 1 Card in a row

      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          SizedBox(width: cardWidth, child: _buildKpiCard('Total Revenue', _currentData['revenue'], 'vs last period', _goldLight)),
          SizedBox(width: cardWidth, child: _buildKpiCard('Total Leads', _currentData['leads'], 'vs last period', _tealHighlight)),
          SizedBox(width: cardWidth, child: _buildKpiCard('Conversion Rate', _currentData['conversion'], 'vs last period', AppThemes.current.dangerColorAccent)),
          // Hardcoded Colors.blueAccent ko hata kar successColor laga diya hai
          SizedBox(width: cardWidth, child: _buildKpiCard('Deals Won', _currentData['deals'], 'vs Target', AppThemes.current.successColor)),
        ],
      );
    });
  }

  Widget _buildKpiCard(String title, String value, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textMuted, letterSpacing: 1.0),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: _textMain),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildChartsSection() {
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth > 800;

      Widget chartCard = Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sales Performance ($_selectedPeriod)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _textMain)),
            const SizedBox(height: 4),
            Text('Revenue trend over time', style: TextStyle(fontSize: 12, color: _textMuted)),
            const SizedBox(height: 30),
            SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Hardcoded blue colors hata kar theme colors lagaye hain
                  _buildBar('P1', _currentData['chart'][0], _tealHighlight.withValues(alpha: 0.5)),
                  _buildBar('P2', _currentData['chart'][1], _tealHighlight.withValues(alpha: 0.7)),
                  _buildBar('P3', _currentData['chart'][2], _tealHighlight.withValues(alpha: 0.8)),
                  _buildBar('P4', _currentData['chart'][3], _tealHighlight),
                  _buildBar('P5', _currentData['chart'][4], _tealHighlight),
                  _buildBar('P6', _currentData['chart'][5], _goldLight),
                ],
              ),
            ),
          ],
        ),
      );

      Widget leaderboardCard = Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Top Performing Agents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _textMain)),
            const SizedBox(height: 4),
            Text('Ranked by revenue ($_selectedPeriod)', style: TextStyle(fontSize: 12, color: _textMuted)),
            const SizedBox(height: 20),
            ...(_currentData['agents'] as List).map((agent) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: _tealHighlight.withValues(alpha: 0.2),
                              child: Text(agent['name'][0], style: TextStyle(color: _tealHighlight, fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 10),
                            Text(agent['name'], style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 13)),
                          ],
                        ),
                        Text(agent['revenue'], style: TextStyle(fontWeight: FontWeight.bold, color: _goldLight, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${agent['deals']} Deals Won', style: TextStyle(fontSize: 11, color: _textMuted)),
                        Text('${agent['target']}% Target', style: TextStyle(fontSize: 11, color: _tealHighlight)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: agent['target'] / 120, // Max target 120% assume kiya
                        backgroundColor: _bgColor,
                        valueColor: AlwaysStoppedAnimation<Color>(_tealHighlight),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      );

      if (isWide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: chartCard),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: leaderboardCard),
          ],
        );
      } else {
        return Column(
          children: [
            chartCard,
            const SizedBox(height: 16),
            leaderboardCard,
          ],
        );
      }
    });
  }

  Widget _buildBar(String label, double heightFactor, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 30,
          height: 150 * heightFactor,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            border: Border.all(color: color, width: 1.5),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 11, color: _textMuted, fontWeight: FontWeight.bold)),
      ],
    );
  }
}