import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/leads/lead_detail_screen.dart';
import '../../models/profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_providers.dart';
import '../../providers/theme_provider.dart';
import '../helpers/format.dart';
import '../helpers/nav_bus.dart';
import '../../config/app_theme.dart';
import 'quick_add_menu.dart';

class NavItem {
  const NavItem(this.label, this.icon, {this.group, this.glyph, this.badge});

  final String label;
  final IconData icon;
  final String? group;
  final String? glyph;
  final int? badge;
}

const _symbolFonts = [
  'Noto Sans Symbols',
  'Noto Sans Symbols 2',
  'Segoe UI Symbol',
  'Arial Unicode MS',
];

const _glyphs = {
  'Dashboard': '◈',
  'Today': '◈',
  'Overview': '◈',
  'Leads': '♙',
  'My Leads': '♙',
  'Walking Leads': '↗',
  'Meetings': '▦',
  'Follow-ups': '◷',
  'Calendar': '▣',
  'Pipeline': '▤',
  'Quotations': '▤',
  'Deals': '◇',
  'Performance': '▥',
  'My Performance': '▥',
  'Notifications': '♢',
  'Activity History': '↺',
  'History': '↺',
  'My Profile': '◎',
  'Profile': '◎',
  'Tasks': '✓',
};

String _groupOf(NavItem it) {
  if (it.group != null) return it.group!;
  switch (it.label) {
    case 'Pipeline':
    case 'Quotations':
    case 'Deals':
      return 'Business';
    case 'Performance':
    case 'My Performance':
    case 'Notifications':
    case 'Activity History':
    case 'History':
    case 'My Profile':
    case 'Profile':
      return 'Insights & account';
    default:
      return 'Workspace';
  }
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.profile,
    required this.items,
    required this.pages,
    this.onRefresh,
    this.showQuickAdd = false,
  }) : assert(items.length == pages.length);

  final String title;
  final Profile profile;
  final List<NavItem> items;
  final List<Widget> pages;
  final VoidCallback? onRefresh;
  final bool showQuickAdd;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    NavBus.goTo.addListener(_onNav);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(themeModeProvider.notifier).setFromProfile(widget.profile.theme);
      }
    });
  }

  @override
  void dispose() {
    NavBus.goTo.removeListener(_onNav);
    _search.dispose();
    super.dispose();
  }

  void _onNav() {
    final label = NavBus.goTo.value;
    if (label == null) return;
    final i = widget.items.indexWhere((e) => e.label == label);
    if (i >= 0 && mounted) setState(() => _index = i);
  }

  void _select(int i) {
    setState(() => _index = i);
    _scaffoldKey.currentState?.closeDrawer();
  }

  void _openTab(List<String> labels, String missing) {
    final i = widget.items.indexWhere((e) => labels.contains(e.label));
    if (i >= 0) {
      _select(i);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(missing)));
    }
  }

  bool get _canAssign =>
      widget.profile.role == UserRole.manager ||
          widget.profile.role == UserRole.admin;

  Future<void> _runSearch(String text) async {
    final q = text.replaceAll(RegExp(r'[%,()*]'), ' ').trim();
    if (q.isEmpty) return;
    List<Map<String, dynamic>> rows = [];
    String? err;
    try {
      final r = await Supabase.instance.client
          .from('leads')
          .select('id,lead_code,business_name,phone,status')
          .eq('is_deleted', false)
          .or('business_name.ilike.%$q%,contact_person.ilike.%$q%,'
          'phone.ilike.%$q%,lead_code.ilike.%$q%')
          .order('created_at', ascending: false)
          .limit(20);
      rows = List<Map<String, dynamic>>.from(r as List);
    } catch (e) {
      err = e.toString();
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppThemes.current.glassBg,
        title: Text('Search result for "$q"',
            style: TextStyle(color: AppThemes.current.textMain)),
        content: SizedBox(
          width: 460,
          child: err != null
              ? Text(err, style: TextStyle(color: AppThemes.current.textMain))
              : rows.isEmpty
              ? Text('No lead matches your search.',
              style: TextStyle(color: AppThemes.current.textMain))
              : ListView(
            shrinkWrap: true,
            children: [
              for (final l in rows)
                ListTile(
                  dense: true,
                  title: Text(l['business_name']?.toString() ?? '',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppThemes.current.textMain)),
                  subtitle: Text(
                      '${l['lead_code'] ?? ''}  •  ${l['phone'] ?? ''}',
                      style: TextStyle(
                          color: AppThemes.current.textMuted)),
                  trailing: Text(humanize(l['status'].toString()),
                      style: TextStyle(
                          fontSize: 12,
                          color: AppThemes.current.tealHighlight)),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LeadDetailScreen(
                          leadId: l['id'] as String,
                          canAssign: _canAssign,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Close',
                  style: TextStyle(color: AppThemes.current.tealHighlight))),
        ],
      ),
    );
  }

  String get _initials {
    final parts = widget.profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'J';
    return parts.take(2).map((e) => e[0]).join().toUpperCase();
  }

  Widget _iconButton(
      BuildContext context, IconData icon, String tip, VoidCallback onTap) {
    final theme = Theme.of(context);
    final textColor = AppThemes.current.textMain;
    final borderColor = AppThemes.current.borderColor;

    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: AppThemes.current.glassBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Icon(icon, size: 19, color: textColor),
        ),
      ),
    );
  }

  Widget _topbar(BuildContext context, bool wide) {
    final theme = Theme.of(context);
    final surface = AppThemes.current.glassBg;
    final textMuted = AppThemes.current.textMuted;
    final teal = AppThemes.current.tealHighlight;
    final bg = AppThemes.current.bgColor;

    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 14),
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: AppThemes.current.borderColor)),
      ),
      child: Row(
        children: [
          if (!wide) ...[
            _iconButton(context, Icons.menu, 'Menu',
                    () => _scaffoldKey.currentState?.openDrawer()),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  _runSearch(v);
                  _search.clear();
                },
                style: TextStyle(color: AppThemes.current.textMain),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: wide
                      ? 'Search leads by name, phone or Lead ID…'
                      : 'Search leads…',
                  hintStyle: TextStyle(color: textMuted),
                  prefixIcon: Icon(Icons.search, size: 22, color: textMuted),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: AppThemes.current.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: AppThemes.current.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: teal),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (widget.onRefresh != null) ...[
            _iconButton(context, Icons.refresh, 'Refresh', widget.onRefresh!),
            const SizedBox(width: 7),
          ],
          _iconButton(
              context,
              Icons.notifications_none,
              'Notifications',
                  () => _openTab(['Notifications'],
                  'The Notifications page comes in the next update.')),
          const SizedBox(width: 7),
          _iconButton(
              context,
              Icons.settings_outlined,
              'Profile settings',
                  () => _openTab(['My Profile', 'Profile'],
                  'The Profile page comes in the next update.')),
          const SizedBox(width: 14),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: [teal, teal.withValues(alpha: 0.6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
            ),
            child: Text(_initials,
                style: TextStyle(
                    color: bg,
                    fontWeight: FontWeight.w800,
                    fontSize: 13)),
          ),
          if (wide) ...[
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.profile.fullName,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppThemes.current.textMain)),
                Text(widget.profile.role.label,
                    style: TextStyle(color: textMuted, fontSize: 10)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 760;

    final sidebar = _Sidebar(
      items: widget.items,
      index: _index,
      onSelect: _select,
      onSignOut: () => ref.read(authRepositoryProvider).signOut(),
    );

    return Scaffold(
      backgroundColor: AppThemes.current.bgColor,
      key: _scaffoldKey,
      drawer: wide ? null : Drawer(width: 265, child: sidebar),
      floatingActionButton: widget.showQuickAdd
          ? QuickAddMenu(onSaved: widget.onRefresh)
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: wide
          ? Row(
        children: [
          SizedBox(width: 248, child: sidebar),
          Expanded(
            child: Column(
              children: [
                _topbar(context, true),
                Expanded(child: widget.pages[_index]),
              ],
            ),
          ),
        ],
      )
          : SafeArea(
        child: Column(
          children: [
            _topbar(context, false),
            Expanded(child: widget.pages[_index]),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ sidebar

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.items,
    required this.index,
    required this.onSelect,
    required this.onSignOut,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = <String>['Workspace', 'Business', 'Insights & account'];
    for (final it in items) {
      final g = _groupOf(it);
      if (!order.contains(g)) order.add(g);
    }

    final bgColor =
    AppThemes.current.isDark ? const Color(0xFF07131E) : Colors.white;
    final teal = AppThemes.current.tealHighlight;
    final textMuted = AppThemes.current.textMuted;
    final textMain = AppThemes.current.textMain;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(right: BorderSide(color: AppThemes.current.borderColor)),
      ),
      padding: const EdgeInsets.fromLTRB(15, 22, 15, 18),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 22),
              child: Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [teal, teal.withValues(alpha: 0.6)],
                      ),
                      boxShadow: [
                        BoxShadow(
                            color: teal.withValues(alpha: 0.3),
                            blurRadius: 22,
                            offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Text('J',
                        style: TextStyle(
                            color: AppThemes.current.bgColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('JAFFAR SALES CRM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: textMain,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2)),
                        Text('Executive workspace',
                            style: TextStyle(color: textMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final g in order)
                    if (items.any((e) => _groupOf(e) == g)) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(11, 13, 11, 7),
                        child: Text(g.toUpperCase(),
                            style: TextStyle(
                                color: textMuted,
                                fontSize: 10,
                                letterSpacing: 1.5)),
                      ),
                      for (var i = 0; i < items.length; i++)
                        if (_groupOf(items[i]) == g)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: _NavButton(
                              item: items[i],
                              active: i == index,
                              onTap: () => onSelect(i),
                            ),
                          ),
                    ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppThemes.current.glassBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppThemes.current.borderColor),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: AppThemes.current.name,
                  isExpanded: true,
                  dropdownColor: AppThemes.current.glassBg,
                  icon: Icon(Icons.arrow_drop_down, color: teal),
                  style: TextStyle(
                      color: textMain,
                      fontSize: 13,
                      fontFamilyFallback: _symbolFonts),
                  items: AppThemes.allThemes.map((theme) {
                    return DropdownMenuItem<String>(
                      value: theme.name,
                      child: Row(
                        children: [
                          Icon(Icons.palette, size: 16, color: teal),
                          const SizedBox(width: 8),
                          Text(theme.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (newThemeName) {
                    if (newThemeName != null) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setTheme(newThemeName);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
            _SideButton(text: '⎋   Sign out', onTap: onSignOut),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 12, 9, 0),
              child: Text('Jaffar Sales CRM · Live data',
                  style: TextStyle(color: textMuted, fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppThemes.current.glassBg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppThemes.current.borderColor),
        ),
        child: Text(text,
            style: TextStyle(
                color: AppThemes.current.textMain,
                fontSize: 14,
                fontFamilyFallback: _symbolFonts)),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton(
      {required this.item, required this.active, required this.onTap});
  final NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final active = widget.active;
    final teal = AppThemes.current.tealHighlight;

    final color = active
        ? teal
        : (_hover ? AppThemes.current.textMain : AppThemes.current.textMuted);
    final glyph = it.glyph ?? _glyphs[it.label];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          transform:
          Matrix4.translationValues(_hover && !active ? 2 : 0, 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              decoration: BoxDecoration(
                gradient: active
                    ? LinearGradient(colors: [
                  teal.withValues(alpha: 0.2),
                  teal.withValues(alpha: 0.05)
                ])
                    : null,
                color: (!active && _hover) ? AppThemes.current.glassBg : null,
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 11),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          child: Center(
                            child: glyph != null
                                ? Text(glyph,
                                style: TextStyle(
                                    color: color,
                                    fontSize: 16,
                                    fontFamilyFallback: _symbolFonts))
                                : Icon(it.icon, size: 17, color: color),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(it.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: color,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ),
                        if (it.badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: teal.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('${it.badge}',
                                style: TextStyle(color: teal, fontSize: 10)),
                          ),
                      ],
                    ),
                  ),
                  if (active)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 3,
                      child: ColoredBox(color: teal),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}