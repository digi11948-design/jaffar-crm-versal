import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'add_agent_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../providers/lead_provider.dart'; // <-- Corrected Import
import '../../providers/theme_provider.dart';

class MyTeamPage extends ConsumerStatefulWidget {
  const MyTeamPage({super.key});

  @override
  ConsumerState<MyTeamPage> createState() => _MyTeamPageState();
}

class _MyTeamPageState extends ConsumerState<MyTeamPage> {
  bool _isCardView = true;

  @override
  Widget build(BuildContext context) {
    // Theme change par page rebuild karne ke liye
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final tt = theme.textTheme;

    final agentsAsync = ref.watch(agentsStreamProvider);
    final leadsAsync = ref.watch(leadsStreamProvider);

    int teamLeadsCount = 0;
    double teamRevenue = 0.0;

    leadsAsync.whenData((leads) {
      teamLeadsCount = leads.where((l) => l['owner_id'] != null && l['owner_id'].toString().trim().isNotEmpty).length;
      for (var l in leads) {
        if (l['status'] == 'won' && l['budget_pkr'] != null) {
          final budget = l['budget_pkr'];
          if (budget is num) {
            teamRevenue += budget.toDouble();
          } else {
            teamRevenue += double.tryParse(budget.toString()) ?? 0.0;
          }
        }
      }
    });

    final String revString = teamRevenue >= 1000000
        ? 'Rs. ${(teamRevenue / 1000000).toStringAsFixed(2)}M'
        : 'Rs. ${(teamRevenue / 1000).toStringAsFixed(1)}K';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: agentsAsync.when(
          loading: () => Center(child: CircularProgressIndicator(color: theme.tealHighlight)),
          error: (e, _) => Center(child: Text('Error loading team: $e', style: tt.bodyLarge?.copyWith(color: theme.dangerColor))),
          data: (teamMembers) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildHeader(theme),
                const SizedBox(height: 24),
                _buildStatsGrid(teamMembers.length, teamLeadsCount, revString, theme),
                const SizedBox(height: 24),
                if (teamMembers.isEmpty)
                  AppPanel(
                    title: 'Team Members',
                    headerIcon: Icons.groups,
                    headerGradient: theme.purpleGrad,
                    child: _buildEmptyState(theme),
                  )
                else
                  AppPanel(
                    title: 'Team Members',
                    headerIcon: Icons.groups,
                    headerGradient: theme.purpleGrad,
                    headerTrailing: _buildViewToggle(),
                    child: _isCardView ? _buildTeamGrid(teamMembers, theme) : _buildTeamList(teamMembers, theme),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // HEADER (gradient banner)
  // ---------------------------------------------------------------------
  Widget _buildHeader(ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: theme.blueGrad,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: theme.blueGrad.colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My Team', style: tt.headlineSmall?.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Manage your sales agents and view their performance.',
                  style: tt.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (context) => const AddAgentScreen()));
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add New Agent'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: theme.blueGrad.colors.last,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // KPI CARDS
  // ---------------------------------------------------------------------
  Widget _buildStatsGrid(int totalAgents, int teamLeads, String revenue, ThemeModel theme) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        AppKpiCard(
          title: 'Total Agents',
          value: '$totalAgents',
          icon: Icons.groups,
          gradient: theme.blueGrad,
        ),
        AppKpiCard(
          title: 'Total Team Leads',
          value: '$teamLeads',
          icon: Icons.assignment_ind,
          gradient: theme.greenGrad,
        ),
        AppKpiCard(
          title: 'Team Revenue',
          value: revenue,
          icon: Icons.payments_outlined,
          gradient: theme.orangeGrad,
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeModel theme) {
    final tt = theme.textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.group_off, size: 60, color: theme.textMuted),
            const SizedBox(height: 16),
            Text('No agents found. Add a new agent to get started.', style: tt.bodyLarge),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // VIEW TOGGLE (AppPanel header ke andar)
  // ---------------------------------------------------------------------
  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleButton(Icons.grid_view, true),
          Container(width: 1, height: 24, color: Colors.white.withValues(alpha: 0.25)),
          _toggleButton(Icons.view_list, false),
        ],
      ),
    );
  }

  Widget _toggleButton(IconData icon, bool isCardType) {
    final isActive = _isCardView == isCardType;
    return InkWell(
      onTap: () => setState(() => _isCardView = isCardType),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withValues(alpha: 0.25) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.6)),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // GRID VIEW
  // ---------------------------------------------------------------------
  Widget _buildTeamGrid(List<Map<String, dynamic>> teamMembers, ThemeModel theme) {
    return LayoutBuilder(builder: (context, constraints) {
      final int crossAxisCount = constraints.maxWidth > 1200 ? 4 : (constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1));

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.15,
        ),
        itemCount: teamMembers.length,
        itemBuilder: (context, index) => _buildAgentCard(teamMembers[index], theme),
      );
    });
  }

  Widget _buildAgentCard(Map<String, dynamic> member, ThemeModel theme) {
    final tt = theme.textTheme;
    final String name = member['full_name'] ?? 'Unknown Agent';
    final String role = member['designation'] ?? 'Sales Agent';
    final bool isOnline = member['status'] == 'active';
    final String initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'A';
    final Color avatarColor = theme.tealHighlight;

    return InkWell(
      onTap: () => _showAgentDetails(member, theme),
      borderRadius: BorderRadius.circular(12),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        color: theme.surfaceSubtle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: avatarColor.withValues(alpha: 0.2),
                  child: Text(initial, style: tt.titleLarge?.copyWith(color: avatarColor, fontWeight: FontWeight.bold)),
                ),
                _statusPill(isOnline, theme),
              ],
            ),
            const Spacer(),
            Text(name, style: tt.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(role, style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _miniStat('Leads', '0', theme),
                _miniStat('Revenue', 'Rs. 0', theme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // LIST VIEW
  // ---------------------------------------------------------------------
  Widget _buildTeamList(List<Map<String, dynamic>> teamMembers, ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      children: teamMembers.map((member) {
        final String name = member['full_name'] ?? 'Unknown Agent';
        final String role = member['designation'] ?? 'Sales Agent';
        final bool isOnline = member['status'] == 'active';
        final String initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'A';
        final Color avatarColor = theme.tealHighlight;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _showAgentDetails(member, theme),
            borderRadius: BorderRadius.circular(12),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              color: theme.surfaceSubtle,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: avatarColor.withValues(alpha: 0.2),
                    child: Text(initial, style: tt.titleLarge?.copyWith(color: avatarColor, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: tt.titleMedium, overflow: TextOverflow.ellipsis),
                        Text(role, style: tt.bodySmall, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Expanded(flex: 2, child: _miniStat('Leads', '0', theme)),
                  Expanded(flex: 2, child: _miniStat('Revenue', 'Rs. 0', theme)),
                  _statusPill(isOnline, theme),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: Icon(Icons.edit, size: 20, color: theme.tealHighlight),
                    onPressed: () => _showEditAgentDialog(member, theme),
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

  Widget _statusPill(bool isOnline, ThemeModel theme) {
    final tt = theme.textTheme;
    final Color c = isOnline ? theme.successColor : theme.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Text(isOnline ? 'Online' : 'Offline', style: tt.labelSmall?.copyWith(color: c, fontWeight: FontWeight.bold)),
    );
  }

  Widget _miniStat(String label, String value, ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.labelSmall),
        Text(value, style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // AGENT DETAILS DIALOG
  // ---------------------------------------------------------------------
  void _showAgentDetails(Map<String, dynamic> member, ThemeModel theme) {
    final tt = theme.textTheme;
    final String name = member['full_name'] ?? 'Unknown Agent';
    final String role = member['designation'] ?? 'Sales Agent';
    final String email = member['email'] ?? 'No email';
    final String joinedDate = member['created_at'] != null ? member['created_at'].toString().substring(0, 10) : 'N/A';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: GlassCard(
            padding: const EdgeInsets.all(24),
            leftBorderColor: theme.tealHighlight,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: theme.tealHighlight.withValues(alpha: 0.2),
                            child: Text(
                              name.isNotEmpty ? name[0] : 'A',
                              style: tt.headlineSmall?.copyWith(color: theme.tealHighlight, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: tt.headlineSmall, overflow: TextOverflow.ellipsis),
                                Text(role, style: tt.bodySmall),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close, color: theme.textMuted)),
                  ],
                ),
                Divider(color: theme.borderColor, height: 32),
                _detailRow(Icons.email_outlined, 'Email', email, theme),
                const SizedBox(height: 12),
                _detailRow(Icons.phone_outlined, 'Phone', 'Not provided', theme),
                const SizedBox(height: 12),
                _detailRow(Icons.calendar_today_outlined, 'Joined', joinedDate, theme),
                Divider(color: theme.borderColor, height: 32),
                Text('Performance Overview', style: tt.titleSmall),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _bigStatBox('Total Leads', '0', theme.tealHighlight, theme)),
                    const SizedBox(width: 12),
                    Expanded(child: _bigStatBox('Revenue', 'Rs. 0', theme.goldLight, theme)),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showEditAgentDialog(member, theme);
                      },
                      icon: Icon(Icons.edit, size: 16, color: theme.tealHighlight),
                      label: Text('Edit Profile', style: TextStyle(color: theme.tealHighlight)),
                      style: OutlinedButton.styleFrom(side: BorderSide(color: theme.tealHighlight)),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(backgroundColor: theme.tealHighlight, foregroundColor: Colors.white),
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

  // ---------------------------------------------------------------------
  // EDIT AGENT DIALOG
  // ---------------------------------------------------------------------
  void _showEditAgentDialog(Map<String, dynamic> member, ThemeModel theme) {
    final tt = theme.textTheme;
    final String currentName = member['full_name'] ?? 'Unknown Agent';
    final nameController = TextEditingController(text: member['full_name']);
    final roleController = TextEditingController(text: member['designation']);
    final emailController = TextEditingController(text: member['email']);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (context, setDialogState) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              leftBorderColor: theme.tealHighlight,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Edit Agent Details', style: tt.headlineSmall),
                    const SizedBox(height: 4),
                    Text('Update database records for $currentName', style: tt.bodySmall),
                    const SizedBox(height: 24),
                    _buildTextField('Full Name', nameController, theme),
                    const SizedBox(height: 16),
                    _buildTextField('Role / Designation', roleController, theme),
                    const SizedBox(height: 16),
                    _buildTextField('Email Address', emailController, theme),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isSaving ? null : () => Navigator.pop(ctx),
                          child: Text('Cancel', style: TextStyle(color: theme.textMuted)),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                            setDialogState(() => isSaving = true);
                            final newName = nameController.text.trim();
                            final newRole = roleController.text.trim();
                            final newEmail = emailController.text.trim();
                            try {
                              final res = await Supabase.instance.client
                                  .from('profiles')
                                  .update({
                                'full_name': newName,
                                'designation': newRole,
                                'email': newEmail,
                              })
                                  .eq('id', member['id'])
                                  .select();

                              if (res.isEmpty) throw Exception("Update failed! Check RLS policies.");

                              if (mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Agent details updated successfully!'),
                                    backgroundColor: theme.successColor,
                                  ),
                                );
                              }
                            } catch (e) {
                              setDialogState(() => isSaving = false);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Error: $e'), backgroundColor: theme.dangerColor),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: theme.tealHighlight, foregroundColor: Colors.white),
                          child: isSaving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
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
      }),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, ThemeModel theme) {
    final tt = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.labelSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: tt.bodyMedium,
          decoration: InputDecoration(
            filled: true,
            fillColor: theme.surfaceSubtle,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.tealHighlight)),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value, ThemeModel theme) {
    final tt = theme.textTheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.textMuted),
        const SizedBox(width: 8),
        Text('$label: ', style: tt.bodySmall),
        Expanded(child: Text(value, style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _bigStatBox(String label, String value, Color color, ThemeModel theme) {
    final tt = theme.textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(label, style: tt.labelSmall),
          const SizedBox(height: 4),
          Text(value, style: tt.titleMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}