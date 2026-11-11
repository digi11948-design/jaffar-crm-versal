import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/leads/lead_detail_screen.dart';
import '../../models/profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_providers.dart';
import '../../providers/theme_provider.dart';
import '../constants/app_colors.dart';
import '../helpers/format.dart';
import '../helpers/nav_bus.dart';
import '../../features/forms/quick_add_menu.dart';

class NavItem {
  const NavItem(this.label, this.icon, {this.group, this.glyph, this.badge});

  final String label;
  final IconData icon;

  /// Sidebar heading. When null it is chosen from the label.
  final String? group;

  /// Symbol shown instead of the icon (the HTML uses text symbols).
  final String? glyph;

  /// Small count shown at the right of the item.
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

  /// Opens the first tab whose label is in [labels]; tells the user otherwise.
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
        title: Text('Search result for "$q"'),
        content: SizedBox(
          width: 460,
          child: err != null
              ? Text(err)
              : rows.isEmpty
              ? const Text('No lead matches your search.')
              : ListView(
            shrinkWrap: true,
            children: [
              for (final l in rows)
                ListTile(
                  dense: true,
                  title: Text(l['business_name']?.toString() ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${l['lead_code'] ?? ''}  •  ${l['phone'] ?? ''}'),
                  trailing: Text(humanize(l['status'].toString()),
                      style: const TextStyle(fontSize: 12)),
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
              child: const Text('Close')),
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
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Icon(icon, size: 19),
        ),
      ),
    );
  }

  Widget _topbar(BuildContext context, bool wide) {
    final theme = Theme.of(context);
    final surface = theme.cardTheme.color;
    return Container(
      height: 76,
      padding: EdgeInsets.symmetric(horizontal: wide ? 30 : 14),
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0A0B4930), blurRadius: 18, offset: Offset(0, 3)),
        ],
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
                decoration: InputDecoration(
                  isDense: true,
                  hintText: wide
                      ? 'Search leads by name, phone or Lead ID…'
                      : 'Search leads…',
                  prefixIcon: const Icon(Icons.search, size: 22),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: theme.dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: theme.dividerColor),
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
                'The Notifications page comes in the next update.'),
          ),
          const SizedBox(width: 7),
          _iconButton(
            context,
            Icons.settings_outlined,
            'Profile settings',
                () => _openTab(['My Profile', 'Profile'],
                'The Profile page comes in the next update.'),
          ),
          const SizedBox(width: 14),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: [AppColors.mint, AppColors.forest],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
            ),
            child: Text(_initials,
                style: const TextStyle(
                    color: Colors.white,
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
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
                Text(widget.profile.role.label,
                    style: TextStyle(color: theme.hintColor, fontSize: 10)),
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
      onTheme: () => ref.read(themeModeProvider.notifier).toggle(),
      onSignOut: () => ref.read(authRepositoryProvider).signOut(),
    );

    return Scaffold(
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

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.items,
    required this.index,
    required this.onSelect,
    required this.onTheme,
    required this.onSignOut,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onTheme;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final order = <String>['Workspace', 'Business', 'Insights & account'];
    for (final it in items) {
      final g = _groupOf(it);
      if (!order.contains(g)) order.add(g);
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.35, -1),
          end: Alignment(0.35, 1),
          colors: [AppColors.deep, AppColors.deep2],
        ),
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
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.mintBright, Color(0xFF0F806B)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x5520BFA9),
                            blurRadius: 22,
                            offset: Offset(0, 8)),
                      ],
                    ),
                    child: const Text('J',
                        style: TextStyle(
                            color: Color(0xFF063B32),
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('JAFFAR SALES CRM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Color(0xFFEFFFF8),
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.2)),
                        Text('Executive workspace',
                            style: TextStyle(
                                color: Color(0xFF9CC8BA), fontSize: 11)),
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
                            style: const TextStyle(
                                color: Color(0xFF82A99D),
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
            _SideButton(
                text: '◐   Toggle light / dark mode', onTap: onTheme),
            const SizedBox(height: 8),
            _SideButton(text: '⎋   Sign out', onTap: onSignOut),
            const Padding(
              padding: EdgeInsets.fromLTRB(9, 12, 9, 0),
              child: Text('Jaffar Sales CRM · Live data',
                  style: TextStyle(color: Color(0xFF83A99D), fontSize: 10)),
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
          color: const Color(0x10FFFFFF),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: Text(text,
            style: const TextStyle(
                color: Color(0xFFEAFFF8),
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
    final color = active
        ? const Color(0xFF76F2D6)
        : (_hover ? Colors.white : const Color(0xFFC5DED5));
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
          transform: Matrix4.translationValues(_hover && !active ? 2 : 0, 0, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              decoration: BoxDecoration(
                gradient: active
                    ? const LinearGradient(
                    colors: [Color(0x3320BFA9), Color(0x1120BFA9)])
                    : null,
                color: (!active && _hover) ? const Color(0x14FFFFFF) : null,
              ),
              child: Stack(
                children: [
                  Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
                              color: const Color(0x20FFFFFF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text('${it.badge}',
                                style: TextStyle(color: color, fontSize: 10)),
                          ),
                      ],
                    ),
                  ),
                  if (active)
                    const Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 3,
                      child: ColoredBox(color: Color(0xFF43E0C0)),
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