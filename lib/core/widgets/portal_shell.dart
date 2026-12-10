import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_theme.dart';
import '../../providers/theme_provider.dart';

class NavItem {
  final String title;
  final IconData icon;
  final String? badge;

  const NavItem({
    required this.title,
    required this.icon,
    this.badge,
  });
}

class PortalShell extends ConsumerStatefulWidget {
  final String portalTitle;
  final String userName;
  final String userRoleLabel;
  final List<NavItem> navItems;
  final String activePage;
  final ValueChanged<String> onPageSelected;
  final Widget body;

  const PortalShell({
    super.key,
    required this.portalTitle,
    required this.userName,
    required this.userRoleLabel,
    required this.navItems,
    required this.activePage,
    required this.onPageSelected,
    required this.body,
  });

  @override
  ConsumerState<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends ConsumerState<PortalShell> {
  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeModeProvider);
    final theme = AppThemes.current;
    final bool isDesktop = MediaQuery.of(context).size.width >= 900;

    return SelectionArea(
      child: Scaffold(
        backgroundColor: theme.bgColor,
        body: Column(
          children: [
            _buildTopHeader(theme, isDesktop),
            Expanded(
              child: Row(
                children: [
                  if (isDesktop) _buildSidebar(theme),
                  Expanded(child: widget.body),
                ],
              ),
            ),
          ],
        ),
        drawer: isDesktop ? null : Drawer(child: _buildSidebar(theme)),
      ),
    );
  }

  Widget _buildTopHeader(ThemeModel theme, bool isDesktop) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: theme.glassBg,
        border: Border(bottom: BorderSide(color: theme.borderColor, width: 1)),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu, color: theme.tealHighlight),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.tealHighlight.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor),
            ),
            child: Text(
              widget.portalTitle,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.goldLight, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          if (isDesktop)
            Text('Jaffar Sales CRM', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const Spacer(),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(widget.userName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              Text(widget.userRoleLabel, style: theme.textTheme.labelSmall?.copyWith(color: theme.tealHighlight)),
            ],
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: Icon(Icons.logout, color: theme.dangerColorAccent),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(ThemeModel theme) {
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: theme.glassBg,
        border: Border(right: BorderSide(color: theme.borderColor, width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: widget.navItems.map((item) {
                final bool isActive = widget.activePage == item.title;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    tileColor: isActive ? theme.tealHighlight.withValues(alpha: 0.15) : Colors.transparent,
                    leading: Icon(
                      item.icon,
                      color: isActive ? theme.tealHighlight : theme.textMuted,
                      size: 20,
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        color: isActive ? theme.tealHighlight : theme.textMain,
                        fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13.5,
                      ),
                    ),
                    trailing: item.badge != null
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.dangerColorAccent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.badge!,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          )
                        : null,
                    onTap: () {
                      widget.onPageSelected(item.title);
                      if (Scaffold.of(context).isDrawerOpen) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          // Theme Selector in Sidebar Footer (Bottom Left)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.bgColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.palette, size: 16, color: theme.tealHighlight),
                    const SizedBox(width: 8),
                    Text('Select Theme', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: theme.textMain)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: theme.bgColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: theme.borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ThemeModel>(
                      value: AppThemes.allThemes.firstWhere(
                        (t) => t.name == theme.name,
                        orElse: () => AppThemes.allThemes.first,
                      ),
                      isExpanded: true,
                      dropdownColor: theme.glassBg,
                      icon: Icon(Icons.arrow_drop_down, color: theme.tealHighlight),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.textMain),
                      items: AppThemes.allThemes.map((t) {
                        return DropdownMenuItem<ThemeModel>(
                          value: t,
                          child: Text(t.name, style: TextStyle(color: theme.textMain, fontSize: 12)),
                        );
                      }).toList(),
                      onChanged: (newTheme) {
                        if (newTheme != null) {
                          AppThemes.current = newTheme;
                          ref.read(themeModeProvider.notifier).state = newTheme;
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('build-1', style: TextStyle(color: theme.textMuted, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
