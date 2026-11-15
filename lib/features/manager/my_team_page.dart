import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'add_agent_screen.dart';

import '../../config/app_theme.dart';
import '../../providers/lead_provider.dart'; // Import Lead Provider

// --- DYNAMIC COLORS ---
Color get _bgColor => AppThemes.current.bgColor;
Color get _glassBg => AppThemes.current.glassBg;
Color get _tealHighlight => AppThemes.current.tealHighlight;
Color get _goldLight => AppThemes.current.goldLight;
Color get _textMain => AppThemes.current.textMain;
Color get _textMuted => AppThemes.current.textMuted;
Color get _borderColor => AppThemes.current.borderColor;

class MyTeamPage extends ConsumerStatefulWidget {
  const MyTeamPage({super.key});

  @override
  ConsumerState<MyTeamPage> createState() => _MyTeamPageState();
}

class _MyTeamPageState extends ConsumerState<MyTeamPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _teamMembers = [];
  bool _isCardView = true;

  @override
  void initState() {
    super.initState();
    _fetchAgents();
  }

  Future<void> _fetchAgents() async {
    setState(() => _isLoading = true);
    try {
      final res = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('role', 'sales_agent')
          .order('created_at', ascending: false);

      setState(() {
        _teamMembers = List<Map<String, dynamic>>.from(res as List);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading agents: $e'), backgroundColor: AppThemes.current.dangerColorAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // NAYA: Live Leads Data Watch
    final leadsAsync = ref.watch(leadsStreamProvider);
    int teamLeadsCount = 0;
    double teamRevenue = 0.0;

    leadsAsync.whenData((leads) {
      teamLeadsCount = leads.where((l) => l['owner_id'] != null && l['owner_id'].toString().isNotEmpty).length;

      // Revenue calculation based on won deals budget
      for (var l in leads) {
        if (l['status'] == 'won' && l['budget_pkr'] != null) {
          teamRevenue += (l['budget_pkr'] as num).toDouble();
        }
      }
    });

    // Format Revenue (e.g., Rs. 1.2M or Rs. 50K)
    String revString = teamRevenue > 1000000
        ? 'Rs. ${(teamRevenue / 1000000).toStringAsFixed(2)}M'
        : 'Rs. ${(teamRevenue / 1000).toStringAsFixed(1)}K';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildStatsGrid(teamLeadsCount, revString), // NAYA: Stats pass kiye
            const SizedBox(height: 24),

            if (_isLoading)
              Center(child: Padding(padding: const EdgeInsets.all(50), child: CircularProgressIndicator(color: AppThemes.current.tealHighlight)))
            else if (_teamMembers.isEmpty)
              _buildEmptyState()
            else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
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
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (_isCardView) _buildTeamGrid() else _buildTeamList(),
              ]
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
              Text('My Team', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _textMain)),
              const SizedBox(height: 4),
              Text('Manage your sales agents and view their performance.', style: TextStyle(color: _textMuted)),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddAgentScreen()),
              );

              if (result == true) {
                _fetchAgents();
              }
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add New Agent'),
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

  Widget _buildStatsGrid(int teamLeads, String revenue) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _buildStatCard('Total Agents', '${_teamMembers.length}', 'Active sales team', _tealHighlight),
        _buildStatCard('Total Team Leads', '$teamLeads', 'Assigned across agents', AppThemes.current.tealHighlight),
        _buildStatCard('Team Revenue', revenue, 'Won deals total', _goldLight),
      ],
    );
  }

  Widget _buildStatCard(String title, String count, String subtitle, Color borderColor) {
    return SizedBox(
      width: 250,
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.group_off, size: 60, color: _textMuted),
            const SizedBox(height: 16),
            Text('No agents found. Add a new agent to get started.', style: TextStyle(color: _textMuted, fontSize: 16)),
          ],
        ),
      ),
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

  Widget _buildTeamGrid() {
    return LayoutBuilder(builder: (context, constraints) {
      int crossAxisCount = constraints.maxWidth > 1200 ? 4 : (constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1));

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.15,
        ),
        itemCount: _teamMembers.length,
        itemBuilder: (context, index) {
          final member = _teamMembers[index];
          return _buildAgentCard(member);
        },
      );
    });
  }

  Widget _buildAgentCard(Map<String, dynamic> member) {
    final String name = member['full_name'] ?? 'Unknown Agent';
    final String role = member['designation'] ?? 'Sales Agent';
    final bool isOnline = member['status'] == 'active';
    final String initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'A';
    final Color avatarColor = AppThemes.current.tealHighlight;

    return InkWell(
      onTap: () => _showAgentDetails(member),
      borderRadius: BorderRadius.circular(12),
      child: _GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: avatarColor.withValues(alpha: 0.2),
                  child: Text(initial, style: TextStyle(color: avatarColor, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                _statusPill(isOnline),
              ],
            ),
            const Spacer(),
            Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(role, style: TextStyle(fontSize: 12, color: _textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _miniStat('Leads', '0'),
                _miniStat('Revenue', 'Rs. 0'),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTeamList() {
    return Column(
      children: _teamMembers.map((member) {
        final String name = member['full_name'] ?? 'Unknown Agent';
        final String role = member['designation'] ?? 'Sales Agent';
        final bool isOnline = member['status'] == 'active';
        final String initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'A';
        final Color avatarColor = AppThemes.current.tealHighlight;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _showAgentDetails(member),
            borderRadius: BorderRadius.circular(12),
            child: _GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: avatarColor.withValues(alpha: 0.2),
                    child: Text(initial, style: TextStyle(color: avatarColor, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMain), overflow: TextOverflow.ellipsis),
                        Text(role, style: TextStyle(fontSize: 12, color: _textMuted), overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: _miniStat('Leads', '0'),
                  ),
                  Expanded(
                    flex: 2,
                    child: _miniStat('Revenue', 'Rs. 0'),
                  ),
                  _statusPill(isOnline),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: Icon(Icons.edit, size: 20, color: AppThemes.current.tealHighlight),
                    onPressed: () => _showEditAgentDialog(member),
                    tooltip: 'Edit Agent',
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _statusPill(bool isOnline) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOnline ? AppThemes.current.successColor.withValues(alpha: 0.1) : _textMuted.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isOnline ? AppThemes.current.successColor.withValues(alpha: 0.3) : _textMuted.withValues(alpha: 0.3)),
      ),
      child: Text(isOnline ? 'Online' : 'Offline', style: TextStyle(fontSize: 10, color: isOnline ? AppThemes.current.successColor : _textMuted, fontWeight: FontWeight.bold)),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: _textMuted)),
        Text(value, style: TextStyle(fontSize: 13, color: _textMain, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showAgentDetails(Map<String, dynamic> member) {
    final String name = member['full_name'] ?? 'Unknown Agent';
    final String role = member['designation'] ?? 'Sales Agent';
    final String email = member['email'] ?? 'No email';
    final String joinedDate = member['created_at'] != null
        ? member['created_at'].toString().substring(0, 10)
        : 'N/A';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: _GlassCard(
            padding: const EdgeInsets.all(24),
            leftBorderColor: _tealHighlight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppThemes.current.tealHighlight.withValues(alpha: 0.2),
                          child: Text(name.isNotEmpty ? name[0] : 'A', style: TextStyle(color: AppThemes.current.tealHighlight, fontSize: 24, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textMain)),
                            Text(role, style: TextStyle(fontSize: 13, color: _textMuted)),
                          ],
                        ),
                      ],
                    ),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close, color: _textMuted)),
                  ],
                ),
                Divider(color: _borderColor, height: 32),
                _detailRow(Icons.email_outlined, 'Email', email),
                const SizedBox(height: 12),
                _detailRow(Icons.phone_outlined, 'Phone', 'Not provided'),
                const SizedBox(height: 12),
                _detailRow(Icons.calendar_today_outlined, 'Joined', joinedDate),
                Divider(color: _borderColor, height: 32),
                Text('Performance Overview', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textMain)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _bigStatBox('Total Leads', '0', _tealHighlight)),
                    const SizedBox(width: 12),
                    Expanded(child: _bigStatBox('Revenue', 'Rs. 0', _goldLight)),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showEditAgentDialog(member);
                      },
                      icon: Icon(Icons.edit, size: 16, color: AppThemes.current.tealHighlight),
                      label: Text('Edit Profile', style: TextStyle(color: AppThemes.current.tealHighlight)),
                      style: OutlinedButton.styleFrom(side: BorderSide(color: AppThemes.current.tealHighlight)),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
                      child: const Text('Message Agent'),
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

  void _showEditAgentDialog(Map<String, dynamic> member) {
    final String currentName = member['full_name'] ?? 'Unknown Agent';
    final _nameController = TextEditingController(text: member['full_name']);
    final _roleController = TextEditingController(text: member['designation']);
    final _emailController = TextEditingController(text: member['email']);
    bool _isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: _GlassCard(
                  padding: const EdgeInsets.all(24),
                  leftBorderColor: AppThemes.current.tealHighlight,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Edit Agent Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textMain)),
                        const SizedBox(height: 4),
                        Text('Update database records for $currentName', style: TextStyle(fontSize: 12, color: _textMuted)),
                        const SizedBox(height: 24),
                        _buildTextField('Full Name', _nameController),
                        const SizedBox(height: 16),
                        _buildTextField('Role / Designation', _roleController),
                        const SizedBox(height: 16),
                        _buildTextField('Email Address', _emailController),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: _isSaving ? null : () => Navigator.pop(ctx),
                              child: Text('Cancel', style: TextStyle(color: _textMuted)),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: _isSaving ? null : () async {
                                setDialogState(() => _isSaving = true);
                                final newName = _nameController.text.trim();
                                final newRole = _roleController.text.trim();
                                final newEmail = _emailController.text.trim();
                                try {
                                  final res = await Supabase.instance.client.from('profiles').update({
                                    'full_name': newName,
                                    'designation': newRole,
                                    'email': newEmail,
                                  }).eq('id', member['id']).select();
                                  if (res.isEmpty) throw Exception("Update failed! Check RLS policies.");
                                  setState(() {
                                    final index = _teamMembers.indexWhere((m) => m['id'] == member['id']);
                                    if (index != -1) {
                                      _teamMembers[index]['full_name'] = newName;
                                      _teamMembers[index]['designation'] = newRole;
                                      _teamMembers[index]['email'] = newEmail;
                                    }
                                  });
                                  if (mounted) {
                                    Navigator.pop(ctx);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: const Text('Agent details updated successfully!'), backgroundColor: AppThemes.current.successColor),
                                    );
                                  }
                                } catch (e) {
                                  setDialogState(() => _isSaving = false);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e'), backgroundColor: AppThemes.current.dangerColorAccent),
                                    );
                                  }
                                }
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: _tealHighlight, foregroundColor: _bgColor),
                              child: _isSaving
                                  ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _bgColor))
                                  : const Text('Save Changes'),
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
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: _textMuted, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: TextStyle(color: _textMain, fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: _bgColor.withValues(alpha: 0.5),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _tealHighlight)),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _textMuted),
        const SizedBox(width: 8),
        Text('$label: ', style: TextStyle(fontSize: 13, color: _textMuted)),
        Expanded(child: Text(value, style: TextStyle(fontSize: 13, color: _textMain, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _bigStatBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: _textMuted)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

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