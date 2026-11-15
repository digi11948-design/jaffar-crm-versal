import 'package:flutter/material.dart';
import 'add_meeting_screen.dart'; // Add Meeting Screen ka import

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

class MeetingsTasksPage extends StatefulWidget {
  const MeetingsTasksPage({super.key});

  @override
  State<MeetingsTasksPage> createState() => _MeetingsTasksPageState();
}

class _MeetingsTasksPageState extends State<MeetingsTasksPage> {
  int _activeTab = 0; // 0 = Meetings, 1 = Tasks
  bool _isCardView = true; // View Toggle: Card ya List

  // Mock Data: Meetings
  final List<Map<String, dynamic>> _meetings = [
    {'title': 'Product Demo with Zenith Corp', 'client': 'Zenith Corp', 'agent': 'Beta Agent', 'time': 'Today, 2:00 PM', 'status': 'Upcoming'},
    {'title': 'Follow up with Al-Madina', 'client': 'Al-Madina Traders', 'agent': 'Delta Agent', 'time': 'Tomorrow, 11:00 AM', 'status': 'Upcoming'},
    {'title': 'Quotation Discussion', 'client': 'TechNova', 'agent': 'Gamma Agent', 'time': 'Yesterday, 4:00 PM', 'status': 'Completed'},
  ];

  // Mock Data: Tasks
  final List<Map<String, dynamic>> _tasks = [
    {'title': 'Prepare Quotation for Solar Hub', 'assignedTo': 'Gamma Agent', 'priority': 'High', 'due': 'Today', 'status': 'In Progress'},
    {'title': 'Update CRM with new leads', 'assignedTo': 'Omega Agent', 'priority': 'Medium', 'due': 'Tomorrow', 'status': 'Pending'},
    {'title': 'Call 10 prospects from list', 'assignedTo': 'Beta Agent', 'priority': 'High', 'due': 'Yesterday', 'status': 'Completed'},
  ];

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
            _buildTabsAndToggle(),
            const SizedBox(height: 20),

            // Content Logic
            if (_activeTab == 0)
              (_isCardView ? _buildMeetingsCardView() : _buildMeetingsListView())
            else
              _tasksTable(),
          ],
        ),
      ),
    );
  }

  // --- HEADER WITH ADD BUTTON ---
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
              Text('Meetings & Tasks', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Schedule meetings and assign tasks to your team.', style: TextStyle(color: _textMuted)),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () async {
              // Add Meeting Screen par navigate karein
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddMeetingScreen()),
              );

              // Agar wapas aate waqt 'true' mile (matlab meeting save hui)
              if (result == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: const Text('Meeting Scheduled Successfully!'), backgroundColor: _tealHighlight),
                );
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Schedule Meeting'),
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

  // --- TABS & VIEW TOGGLE ---
  Widget _buildTabsAndToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            _tabButton('Meetings', 0),
            const SizedBox(width: 24),
            _tabButton('Tasks', 1),
          ],
        ),
        if (_activeTab == 0)
          Container(
            decoration: BoxDecoration(
              color: _glassBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              children: [
                _toggleButton(Icons.grid_view, true),
                Container(width: 1, height: 24, color: _borderColor),
                _toggleButton(Icons.view_list, false),
              ],
            ),
          )
      ],
    );
  }

  Widget _toggleButton(IconData icon, bool isCardType) {
    final isActive = _isCardView == isCardType;
    return InkWell(
      onTap: () => setState(() => _isCardView = isCardType),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive ? _tealHighlight.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: isActive ? _tealHighlight : _textMuted),
      ),
    );
  }

  Widget _tabButton(String title, int index) {
    final isActive = _activeTab == index;
    return InkWell(
      onTap: () => setState(() => _activeTab = index),
      child: Container(
        padding: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: isActive ? _tealHighlight : Colors.transparent, width: 2)),
        ),
        child: Text(title, style: TextStyle(fontSize: 14, fontWeight: isActive ? FontWeight.bold : FontWeight.w500, color: isActive ? _tealHighlight : _textMuted)),
      ),
    );
  }

  // --- MEETINGS CARD VIEW ---
  Widget _buildMeetingsCardView() {
    return LayoutBuilder(builder: (context, constraints) {
      int crossAxisCount = constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.2,
        ),
        itemCount: _meetings.length,
        itemBuilder: (context, index) {
          final m = _meetings[index];
          final isCompleted = m['status'] == 'Completed';
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _glassBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(Icons.videocam, color: isCompleted ? AppThemes.current.successColorAccent : _tealHighlight, size: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        // Colors.blueAccent ko _tealHighlight se replace kiya hai
                        color: (isCompleted ? AppThemes.current.successColorAccent : _tealHighlight).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(m['status'], style: TextStyle(color: isCompleted ? AppThemes.current.successColorAccent : _tealHighlight, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const Spacer(),
                Text(m['title'], maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textMain)),
                const SizedBox(height: 4),
                Text('Client: ${m['client']}', style: TextStyle(fontSize: 12, color: _textMuted)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 12, color: _textMuted),
                    const SizedBox(width: 4),
                    Text(m['time'], style: TextStyle(fontSize: 11, color: _textMuted)),
                  ],
                ),
              ],
            ),
          );
        },
      );
    });
  }

  // --- MEETINGS LIST VIEW ---
  Widget _buildMeetingsListView() {
    return Column(
      children: _meetings.map((m) {
        final isCompleted = m['status'] == 'Completed';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _glassBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isCompleted ? AppThemes.current.successColorAccent : _tealHighlight, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: (isCompleted ? AppThemes.current.successColorAccent : _tealHighlight).withValues(alpha: 0.1),
                blurRadius: 10,
              )
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.videocam, color: isCompleted ? AppThemes.current.successColorAccent : _tealHighlight, size: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m['title'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _textMain)),
                    const SizedBox(height: 4),
                    Text('Client: ${m['client']} | Agent: ${m['agent']}', style: TextStyle(fontSize: 12, color: _textMuted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(m['time'], style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 13)),
                  const SizedBox(height: 4),
                  // Colors.blueAccent ko _tealHighlight se replace kiya hai
                  Text(m['status'], style: TextStyle(color: isCompleted ? AppThemes.current.successColorAccent : _tealHighlight, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // --- TASKS TABLE VIEW ---
  Widget _tasksTable() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(flex: 4, child: Text('TASK TITLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textMuted))),
              Expanded(flex: 3, child: Text('ASSIGNED TO', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textMuted))),
              Expanded(flex: 2, child: Text('PRIORITY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textMuted))),
              Expanded(flex: 2, child: Text('DUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _textMuted))),
            ],
          ),
          Divider(color: _borderColor, height: 24),
          ..._tasks.map((t) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(flex: 4, child: Text(t['title'], style: TextStyle(fontWeight: FontWeight.bold, color: _textMain, fontSize: 13))),
                Expanded(flex: 3, child: Text(t['assignedTo'], style: TextStyle(color: _textMuted, fontSize: 13))),
                // Colors.orangeAccent ko _goldLight se replace kiya hai
                Expanded(flex: 2, child: Text(t['priority'], style: TextStyle(color: t['priority'] == 'High' ? AppThemes.current.dangerColorAccent : _goldLight, fontSize: 12, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text(t['due'], style: TextStyle(color: _textMuted, fontSize: 12))),
              ],
            ),
          )).toList(),
        ],
      ),
    );
  }
}