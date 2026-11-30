import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/providers/server_provider.dart';
import '../../generated/l10n/app_localizations.dart';

/// Data model for navigation items in [AppBottomNavBar].
class AppBottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? routeName;
  final bool showBadge;
  final Color? badgeColor;

  const AppBottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.routeName,
    this.showBadge = false,
    this.badgeColor,
  });
}

/// A modern, reusable, and highly customizable Bottom Navigation Bar
/// designed for the FTP Server app.
///
/// Compatible with:
/// - Dashboard / Home Screen
/// - Tabbed page views (via [onTap] callback)
/// - Standalone route navigation (via [enableDefaultNavigation])
class AppBottomNavBar extends StatelessWidget {
  /// The index of the currently selected destination.
  final int currentIndex;

  /// Callback when a destination is tapped.
  /// If provided, this callback will be executed.
  final ValueChanged<int>? onTap;

  /// If true and [onTap] is not supplied (or returns unhandled),
  /// the nav bar will automatically push/navigate to the destination route.
  final bool enableDefaultNavigation;

  /// Whether to show a live status badge on the Server tab when running.
  final bool showLiveServerBadge;

  /// Optional custom items to override the default 4 app tabs.
  final List<AppBottomNavItem>? customItems;

  /// Optional margin around the nav bar for floating style.
  final EdgeInsetsGeometry? margin;

  /// Elevation of the container.
  final double elevation;

  /// Background color override.
  final Color? backgroundColor;

  const AppBottomNavBar({
    super.key,
    this.currentIndex = 0,
    this.onTap,
    this.enableDefaultNavigation = false,
    this.showLiveServerBadge = true,
    this.customItems,
    this.margin,
    this.elevation = 8.0,
    this.backgroundColor,
  });

  /// Default items for the FTP Server application.
  List<AppBottomNavItem> _buildDefaultItems(
    BuildContext context,
    bool isServerRunning,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      AppBottomNavItem(
        icon: Icons.dns_outlined,
        activeIcon: Icons.dns_rounded,
        label: l10n?.navServer ?? 'Server',
        routeName: '/',
        showBadge: isServerRunning,
        badgeColor: const Color(0xFF4CAF50),
      ),
      AppBottomNavItem(
        icon: Icons.people_outline_rounded,
        activeIcon: Icons.people_rounded,
        label: l10n?.navUsers ?? 'Users',
        routeName: '/users',
      ),
      AppBottomNavItem(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: l10n?.navLogs ?? 'Logs',
        routeName: '/logs',
      ),
      AppBottomNavItem(
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings_rounded,
        label: l10n?.navSettings ?? 'Settings',
        routeName: '/settings',
      ),
    ];
  }

  void _handleTap(
    BuildContext context,
    int index,
    List<AppBottomNavItem> items,
  ) {
    HapticFeedback.lightImpact();

    if (onTap != null) {
      onTap!(index);
      return;
    }

    if (!enableDefaultNavigation) return;

    if (index == currentIndex) return;

    final targetRoute = items[index].routeName;
    if (targetRoute == null) return;

    if (targetRoute == '/') {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      final currentRoute = ModalRoute.of(context)?.settings.name;
      if (currentRoute != null && currentRoute != '/') {
        Navigator.of(context).pushReplacementNamed(targetRoute);
      } else {
        Navigator.of(context).pushNamed(targetRoute);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Safely check ServerProvider for running state without throwing if missing
    bool isServerRunning = false;
    if (showLiveServerBadge) {
      try {
        final serverProvider = Provider.of<ServerProvider>(
          context,
          listen: true,
        );
        isServerRunning = serverProvider.isServerRunning;
      } catch (_) {
        isServerRunning = false;
      }
    }

    final items = customItems ?? _buildDefaultItems(context, isServerRunning);

    Widget navBarWidget = Container(
      decoration: BoxDecoration(
        color:
            backgroundColor ??
            (isDark
                ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.98)),
        borderRadius: margin != null ? BorderRadius.circular(24) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
        border: margin == null
            ? Border(
                top: BorderSide(
                  color: colorScheme.outline.withValues(
                    alpha: isDark ? 0.2 : 0.1,
                  ),
                  width: 1,
                ),
              )
            : Border.all(
                color: colorScheme.outline.withValues(alpha: 0.15),
                width: 1,
              ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;

              return Expanded(
                child: _NavBarItemWidget(
                  item: item,
                  isSelected: isSelected,
                  onTap: () => _handleTap(context, index, items),
                  colorScheme: colorScheme,
                ),
              );
            }),
          ),
        ),
      ),
    );

    if (margin != null) {
      navBarWidget = Padding(padding: margin!, child: navBarWidget);
    }

    return navBarWidget;
  }
}

class _NavBarItemWidget extends StatelessWidget {
  final AppBottomNavItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _NavBarItemWidget({
    required this.item,
    required this.isSelected,
    required this.onTap,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = colorScheme.primary;
    final inactiveColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.7);

    return InkWell(
      onTap: onTap,
      splashColor: activeColor.withValues(alpha: 0.12),
      highlightColor: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with optional live badge
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isSelected ? item.activeIcon : item.icon,
                    key: ValueKey('${item.label}_$isSelected'),
                    size: 24,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                ),
                // Live indicator badge
                if (item.showBadge)
                  Positioned(
                    top: -2,
                    right: -4,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: item.badgeColor ?? const Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.surface,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (item.badgeColor ?? const Color(0xFF4CAF50))
                                .withValues(alpha: 0.6),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            // Label
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeColor : inactiveColor,
                letterSpacing: 0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              child: Text(item.label),
            ),
          ],
        ),
      ),
    );
  }
}
