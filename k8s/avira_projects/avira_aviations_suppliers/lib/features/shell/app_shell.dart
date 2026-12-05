import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:avira_aviations_suppliers/design_system/index.dart';
import 'package:avira_aviations_suppliers/shared/providers/app_providers.dart';

// ---------------------------------------------------------------------------
// Breakpoints
// ---------------------------------------------------------------------------

const double _kDesktopBreak = 1200;
const double _kTabletBreak = 768;
const double _kSidebarExpanded = 232;
const double _kSidebarCollapsed = 60;
const double _kTopBarHeight = 64;

// ---------------------------------------------------------------------------
// Nav item model
// ---------------------------------------------------------------------------

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.path,
  });

  final String label;
  final IconData icon;
  final String path;
}

const _primaryNav = <_NavItem>[
  _NavItem(
    label: 'Dashboard',
    icon: LucideIcons.layoutDashboard,
    path: '/dashboard',
  ),
  _NavItem(label: 'Orders', icon: LucideIcons.clipboardList, path: '/orders'),
  _NavItem(label: 'Analytics', icon: LucideIcons.barChart2, path: '/analytics'),
  _NavItem(label: 'Airports', icon: LucideIcons.mapPin, path: '/airports'),
];

const _adminNav = <_NavItem>[
  _NavItem(
    label: 'Notifications',
    icon: LucideIcons.bell,
    path: '/notifications',
  ),
  _NavItem(label: 'Settings', icon: LucideIcons.settings, path: '/settings'),
];

// ---------------------------------------------------------------------------
// AppShell
// ---------------------------------------------------------------------------

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, required this.currentRoute, super.key});

  final Widget child;
  final String currentRoute;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _sidebarExpanded = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width;
    if (width < _kDesktopBreak && width >= _kTabletBreak) {
      _sidebarExpanded = false;
    }
  }

  void _toggleSidebar() => setState(() => _sidebarExpanded = !_sidebarExpanded);

  void _navigate(String path) => context.go(path);

  Future<void> _signOut() async {
    final client = Supabase.instance.client;
    // Tear down realtime first so streams stop emitting before the auth flip.
    // Defensive: authStateMonitorProvider also calls this on signedOut events.
    try {
      await client.removeAllChannels();
    } catch (_) {}
    // Global scope kills the session in every browser tab; otherwise a stale
    // tab can still mutate data with a token the user thought they revoked.
    await client.auth.signOut(scope: SignOutScope.global);
    // Invalidate all user-scoped providers so stale data does not leak into
    // the next session.
    ref.invalidate(ordersProvider);
    ref.invalidate(dashboardKpisProvider);
    ref.invalidate(airportsProvider);
    ref.invalidate(activityFeedProvider);
    ref.invalidate(userRoleProvider);
    ref.invalidate(orderFiltersProvider);
    ref.invalidate(selectedOrderProvider);
    ref.invalidate(selectedAirportProvider);
    ref.invalidate(alertBannerDismissedProvider);
    ref.invalidate(orgProfileProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(currentHqIdProvider);
    ref.invalidate(hqAgentsProvider);
    ref.invalidate(isHQUserProvider);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < _kTabletBreak;
    final isDesktop = width >= _kDesktopBreak;

    if (isMobile) {
      return _MobileShell(
        currentRoute: widget.currentRoute,
        onNavigate: _navigate,
        onSignOut: _signOut,
        child: widget.child,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.base,
      body: Column(
        children: [
          _TopBar(
            currentRoute: widget.currentRoute,
            sidebarExpanded: _sidebarExpanded,
            onToggle: _toggleSidebar,
            isMobile: false,
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Sidebar(
                  expanded: isDesktop ? _sidebarExpanded : false,
                  currentRoute: widget.currentRoute,
                  onNavigate: _navigate,
                  onSignOut: _signOut,
                  forceCollapsed: !isDesktop,
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mobile shell
// ---------------------------------------------------------------------------

class _MobileShell extends ConsumerWidget {
  const _MobileShell({
    required this.currentRoute,
    required this.onNavigate,
    required this.onSignOut,
    required this.child,
  });

  final String currentRoute;
  final void Function(String) onNavigate;
  final Future<void> Function() onSignOut;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.base,
      drawer: Drawer(
        backgroundColor: AppColors.sidebarDark,
        width: _kSidebarExpanded,
        child:
            _SidebarContent(
                  expanded: true,
                  currentRoute: currentRoute,
                  onNavigate: (path) {
                    Navigator.of(context).pop();
                    onNavigate(path);
                  },
                  onSignOut: onSignOut,
                )
                .animate()
                .fadeIn(duration: 250.ms)
                .slideX(
                  begin: -0.1,
                  end: 0,
                  duration: 250.ms,
                  curve: Curves.easeOutCubic,
                ),
      ),
      body: Column(
        children: [
          _TopBar(
            currentRoute: currentRoute,
            sidebarExpanded: false,
            onToggle: () => Scaffold.of(context).openDrawer(),
            isMobile: true,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Top bar
// ---------------------------------------------------------------------------

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.currentRoute,
    required this.sidebarExpanded,
    required this.onToggle,
    required this.isMobile,
  });

  final String currentRoute;
  final bool sidebarExpanded;
  final VoidCallback onToggle;
  final bool isMobile;

  String _titleFor(String route) {
    return switch (route) {
      '/dashboard' => 'Dashboard',
      '/orders' => 'Orders',
      final String r when r.startsWith('/orders/') => 'Order Detail',
      '/analytics' => 'Analytics',
      '/airports' => 'Airports',
      '/notifications' => 'Notifications',
      '/settings' => 'Settings',
      _ => 'Avira Fuel Platform',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    final user = Supabase.instance.client.auth.currentUser;

    return Container(
      height: _kTopBarHeight,
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          _IconBtn(
            icon: sidebarExpanded && !isMobile
                ? LucideIcons.panelLeftClose
                : LucideIcons.panelLeft,
            onTap: onToggle,
            tooltip: sidebarExpanded ? 'Collapse sidebar' : 'Expand sidebar',
          ),
          const SizedBox(width: AppSpacing.sm),
          if (!isMobile) ...[
            // Breadcrumb for desktop
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Avira',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkSubtle,
                  ),
                ),
                Text(
                  ' > ',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.inkSubtle,
                  ),
                ),
                Text(_titleFor(currentRoute), style: AppTypography.subheading),
              ],
            ),
          ],
          const Spacer(),
          _NotificationBell(
            unread: unread,
            onTap: () => context.go('/notifications'),
          ),
          const SizedBox(width: AppSpacing.xs),
          _UserMenu(user: user),
        ],
      ),
    );
  }
}


class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.unread, required this.onTap});
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _IconBtn(
          icon: LucideIcons.bell,
          onTap: onTap,
          tooltip: 'Notifications',
        ),
        if (unread > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: AppColors.statusCancelled,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              child: Text(
                unread > 99 ? '99+' : '$unread',
                style: AppTypography.codeSmall.copyWith(
                  color: AppColors.onAccent,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

class _UserMenu extends ConsumerStatefulWidget {
  const _UserMenu({required this.user});
  final User? user;

  @override
  ConsumerState<_UserMenu> createState() => _UserMenuState();
}

class _UserMenuState extends ConsumerState<_UserMenu> {
  bool _hovered = false;

  String _displayName() {
    final meta = widget.user?.userMetadata;
    return meta?['company_name'] as String? ??
        meta?['full_name'] as String? ??
        widget.user?.email?.split('@').first ??
        'Avira';
  }

  @override
  Widget build(BuildContext context) {
    final isHQUser = ref.watch(isHQUserProvider);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => context.go('/settings'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.surfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.tag),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent,
                  border: Border.all(color: AppColors.borderSubtle, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/avira_logo.jpg',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _displayName(),
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    isHQUser ? 'HQ Admin' : 'Agent',
                    style: AppTypography.caption.copyWith(
                      fontSize: 10,
                      color: AppColors.inkSubtle,
                    ),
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

// ---------------------------------------------------------------------------
// Sidebar (wrapper handles animation)
// ---------------------------------------------------------------------------

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.expanded,
    required this.currentRoute,
    required this.onNavigate,
    required this.onSignOut,
    this.forceCollapsed = false,
  });

  final bool expanded;
  final String currentRoute;
  final void Function(String) onNavigate;
  final Future<void> Function() onSignOut;
  final bool forceCollapsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isExpanded = forceCollapsed ? false : expanded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      width: isExpanded ? _kSidebarExpanded : _kSidebarCollapsed,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.sidebarDark,
          // Diagonal gradient overlay for premium feel
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.sidebarDark,
              AppColors.sidebarDark.withValues(alpha: 0.95),
              AppColors.sidebarMid.withValues(alpha: 0.3),
            ],
            stops: const [0.0, 0.7, 1.0],
          ),
          border: Border(
            right: BorderSide(
              color: AppColors.onDark.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
        ),
        child: _SidebarContent(
          expanded: isExpanded,
          currentRoute: currentRoute,
          onNavigate: onNavigate,
          onSignOut: onSignOut,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sidebar content
// ---------------------------------------------------------------------------

class _SidebarContent extends ConsumerWidget {
  const _SidebarContent({
    required this.expanded,
    required this.currentRoute,
    required this.onNavigate,
    required this.onSignOut,
  });

  final bool expanded;
  final String currentRoute;
  final void Function(String) onNavigate;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    final user = Supabase.instance.client.auth.currentUser;

    final isHQUser = ref.watch(isHQUserProvider);

    // Operations: Dashboard + Orders visible to all roles
    final operationsNav = _primaryNav
        .where((item) => item.path == '/dashboard' || item.path == '/orders')
        .toList();

    // Management: Analytics + Airports for L0 (HQ) only
    final managementNav = isHQUser
        ? _primaryNav
              .where(
                (item) => item.path == '/analytics' || item.path == '/airports',
              )
              .toList()
        : <_NavItem>[];

    return Column(
      children: [
        _SidebarWorkspace(expanded: expanded, user: user),
        const SizedBox(height: AppSpacing.xs),
        Divider(
          height: 1,
          thickness: 1,
          color: AppColors.onDark.withValues(alpha: 0.10),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (expanded)
          const _SectionLabel(label: 'OPERATIONS')
        else
          const SizedBox(height: AppSpacing.xs),
        ...operationsNav.map(
          (item) => _NavTile(
            item: item,
            isActive: _isActive(item.path),
            expanded: expanded,
            onTap: () => onNavigate(item.path),
          ),
        ),
        if (managementNav.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.onDark.withValues(alpha: 0.10),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (expanded)
            const _SectionLabel(label: 'MANAGEMENT')
          else
            const SizedBox(height: AppSpacing.xs),
          ...managementNav.map(
            (item) => _NavTile(
              item: item,
              isActive: _isActive(item.path),
              expanded: expanded,
              onTap: () => onNavigate(item.path),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Divider(
          height: 1,
          thickness: 1,
          color: AppColors.onDark.withValues(alpha: 0.10),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (expanded)
          const _SectionLabel(label: 'ACCOUNT')
        else
          const SizedBox(height: AppSpacing.xs),
        ..._adminNav.map(
          (item) => _NavTile(
            item: item,
            isActive: _isActive(item.path),
            expanded: expanded,
            badge: item.path == '/notifications' && unread > 0 ? unread : null,
            onTap: () => onNavigate(item.path),
          ),
        ),
        const Spacer(),
        Divider(
          height: 1,
          thickness: 1,
          color: AppColors.onDark.withValues(alpha: 0.10),
        ),
        _SidebarBottom(expanded: expanded, user: user, onSignOut: onSignOut),
      ],
    );
  }

  bool _isActive(String path) {
    if (path == '/orders') {
      return currentRoute == '/orders' || currentRoute.startsWith('/orders/');
    }
    return currentRoute == path;
  }
}

// ---------------------------------------------------------------------------
// Workspace header (top of sidebar)
// ---------------------------------------------------------------------------

class _SidebarWorkspace extends StatelessWidget {
  const _SidebarWorkspace({required this.expanded, required this.user});

  final bool expanded;
  final User? user;

  String _companyName(User? user) {
    final meta = user?.userMetadata;
    final name =
        meta?['company_name'] as String? ??
        meta?['full_name'] as String? ??
        user?.email?.split('@').first ??
        'Avira';
    // Title-case and truncate
    return name.length > 18 ? '${name.substring(0, 16)}…' : name;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kTopBarHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? AppSpacing.sm : AppSpacing.xs,
        ),
        child: Row(
          children: [
            // Logo mark
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accent, AppColors.accentMuted],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                LucideIcons.planeTakeoff,
                size: 15,
                color: AppColors.onAccent,
              ),
            ),

            if (expanded) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _companyName(user),
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.onDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Supplier Portal',
                      style: AppTypography.codeSmall.copyWith(
                        color: AppColors.onDark.withValues(alpha: 0.45),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronDown,
                size: 13,
                color: AppColors.onDark.withValues(alpha: 0.40),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section label
// ---------------------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.xxs,
        bottom: AppSpacing.xxs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: AppTypography.label.copyWith(
            fontSize: 10,
            letterSpacing: 0.7,
            color: AppColors.onDark.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Nav tile
// ---------------------------------------------------------------------------

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.item,
    required this.isActive,
    required this.expanded,
    this.badge,
    this.onTap,
  });

  final _NavItem item;
  final bool isActive;
  final bool expanded;
  final int? badge;
  final VoidCallback? onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isActive
        ? AppColors.onDark.withValues(alpha: 0.12)
        : _hovered
        ? AppColors.onDark.withValues(alpha: 0.06)
        : Colors.transparent;

    final iconColor = widget.isActive
        ? AppColors.onDark
        : _hovered
        ? AppColors.onDark.withValues(alpha: 0.85)
        : AppColors.onDark.withValues(alpha: 0.50);

    final labelColor = widget.isActive
        ? AppColors.onDark
        : _hovered
        ? AppColors.onDark
        : AppColors.onDark.withValues(alpha: 0.70);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: 1.5,
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppRadius.tag),
            ),
            child: Row(
              children: [
                // Active indicator bar
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 3,
                  height: 18,
                  margin: const EdgeInsets.only(left: 2),
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? AppColors.onDark
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),

                // Icon
                Icon(widget.item.icon, size: 16, color: iconColor),

                if (widget.expanded) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      style: AppTypography.body.copyWith(
                        color: labelColor,
                        fontSize: 13,
                        fontWeight: widget.isActive
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.badge != null) ...[
                    _BadgePill(count: widget.badge!),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Badge pill
// ---------------------------------------------------------------------------

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxs,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: AppColors.statusCancelled,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: AppTypography.codeSmall.copyWith(
          color: AppColors.onAccent,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sidebar bottom — user + sign out
// ---------------------------------------------------------------------------

class _SidebarBottom extends ConsumerStatefulWidget {
  const _SidebarBottom({
    required this.expanded,
    required this.user,
    required this.onSignOut,
  });

  final bool expanded;
  final User? user;
  final Future<void> Function() onSignOut;

  @override
  ConsumerState<_SidebarBottom> createState() => _SidebarBottomState();
}

class _SidebarBottomState extends ConsumerState<_SidebarBottom> {
  bool _signingOut = false;

  Future<void> _handleSignOut() async {
    setState(() => _signingOut = true);
    try {
      await widget.onSignOut();
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  String _initials(String? email) {
    if (email == null || email.isEmpty) return 'S';
    final parts = email.split('@').first.split('.');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return email[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.user?.email ?? 'supplier@avira.io';
    final initials = _initials(email);
    final isHQUser = ref.watch(isHQUserProvider);

    if (!widget.expanded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: _IconBtn(
          icon: LucideIcons.logOut,
          onTap: _handleSignOut,
          tooltip: 'Sign out',
          loading: _signingOut,
          dark: true,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          // Avatar with gradient
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.accent, AppColors.accentMuted],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: AppTypography.codeSmall.copyWith(
                  color: AppColors.onAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  email.split('@').first,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.onDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Container(
                  margin: const EdgeInsets.only(top: AppSpacing.xxs),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxs,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isHQUser
                        ? AppColors.accent.withValues(alpha: 0.25)
                        : AppColors.onDark.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isHQUser)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xxs),
                          child: Icon(
                            LucideIcons.shieldCheck,
                            size: 8,
                            color: AppColors.onDark.withValues(alpha: 0.85),
                          ),
                        ),
                      Text(
                        isHQUser ? 'HQ Admin' : 'Operations',
                        style: AppTypography.codeSmall.copyWith(
                          color: isHQUser
                              ? AppColors.onDark.withValues(alpha: 0.85)
                              : AppColors.onDark.withValues(alpha: 0.55),
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _IconBtn(
            icon: LucideIcons.logOut,
            onTap: _handleSignOut,
            tooltip: 'Sign out',
            loading: _signingOut,
            dark: true,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared small icon button
// ---------------------------------------------------------------------------

class _IconBtn extends StatefulWidget {
  const _IconBtn({
    required this.icon,
    this.onTap,
    this.tooltip,
    this.loading = false,
    this.dark = false,
    this.iconColor, // ignore: unused_element_parameter
  });

  final IconData icon;
  final dynamic onTap;
  final String? tooltip;
  final bool loading;
  final bool dark;
  final Color? iconColor;

  @override
  State<_IconBtn> createState() => _IconBtnState();
}

class _IconBtnState extends State<_IconBtn> {
  bool _hovered = false;

  void _handleTap() {
    if (widget.onTap == null) return;
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    Widget btn = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.loading ? null : _handleTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: _hovered
                ? (widget.dark
                      ? AppColors.onDark.withValues(alpha: 0.10)
                      : AppColors.surfaceElevated)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.tag),
          ),
          child: Center(
            child: widget.loading
                ? SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      valueColor: AlwaysStoppedAnimation(
                        widget.dark
                            ? AppColors.onDark.withValues(alpha: 0.50)
                            : AppColors.inkSubtle,
                      ),
                    ),
                  )
                : Icon(
                    widget.icon,
                    size: 15,
                    color:
                        widget.iconColor ??
                        (widget.dark
                            ? AppColors.onDark.withValues(alpha: 0.55)
                            : AppColors.inkMuted),
                  ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      btn = Tooltip(message: widget.tooltip, child: btn);
    }
    return btn;
  }
}
