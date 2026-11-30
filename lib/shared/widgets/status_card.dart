import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/server_provider.dart';
import '../../core/services/user_management_service.dart';
import '../../generated/l10n/app_localizations.dart';

class StatusCard extends StatefulWidget {
  const StatusCard({super.key});

  @override
  State<StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<StatusCard> {
  final Stream<DateTime> _timerStream = Stream.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  ).asBroadcastStream();

  Future<void> _handleModeSwitch(
    BuildContext context,
    ServerProvider serverProvider,
    bool secure,
  ) async {
    if (serverProvider.isSecureMode == secure) return;

    if (serverProvider.isServerRunning) {
      final activeConns = serverProvider.totalActiveConnections;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (secure ? Colors.purple : Colors.blue).withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  secure ? Icons.lock_outline : Icons.lock_open_outlined,
                  color: secure ? Colors.purple : Colors.blue,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  secure
                      ? AppLocalizations.of(ctx)!.switchToSecureMode
                      : AppLocalizations.of(ctx)!.switchToStandardMode,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                secure
                    ? AppLocalizations.of(ctx)!.secureModeWarning
                    : AppLocalizations.of(ctx)!.standardModeWarning,
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              if (activeConns > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(
                            ctx,
                          )!.activeConnectionsWarning(activeConns),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.orange.shade800,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: secure ? Colors.purple : Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(AppLocalizations.of(context)!.switchAndRestart),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      await serverProvider.switchMode(secure, confirmed: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  secure ? Icons.lock : Icons.lock_open,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Text(
                  secure
                      ? 'Switched to Secure Mode (FTPS & HTTPS)'
                      : 'Switched to Standard Mode (FTP & HTTP)',
                ),
              ],
            ),
            backgroundColor: secure ? Colors.purple : Colors.blue,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.errorSwitchingMode(e.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return '${difference.inSeconds}s ago';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m ago';
    } else {
      return '${difference.inDays}d ${difference.inHours % 24}h ago';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return Consumer<ServerProvider>(
      builder: (context, serverProvider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Mode Switcher ──────────────────────────────────
            _buildModeSwitcher(context, theme, serverProvider),
            const SizedBox(height: 12),

            // ── Main Server Status Card ────────────────────────
            _buildMainStatusCard(context, theme, l10n, serverProvider),

            const SizedBox(height: 10),

            // ── Stats Row ──────────────────────────────────────
            _buildStatsRow(context, theme, l10n, serverProvider),

            // ── Connection URL Cards (visible when running) ────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => SizeTransition(
                sizeFactor: animation,
                axisAlignment: -1.0,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: serverProvider.isServerRunning
                  ? Padding(
                      key: const ValueKey('running_details'),
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        children: [
                          _buildUrlCard(
                            context,
                            theme,
                            label: serverProvider.isSecureMode ? 'FTPS' : 'FTP',
                            url: serverProvider.ftpUrl,
                            icon: serverProvider.isSecureMode
                                ? Icons.lock
                                : Icons.folder_shared,
                            color: serverProvider.isSecureMode
                                ? Colors.purple
                                : Colors.blue,
                            showBrowser: false,
                          ),
                          const SizedBox(height: 8),
                          _buildUrlCard(
                            context,
                            theme,
                            label: serverProvider.isSecureMode
                                ? 'HTTPS'
                                : 'HTTP',
                            url: serverProvider.webUrl,
                            icon: serverProvider.isSecureMode
                                ? Icons.lock
                                : Icons.language,
                            color: serverProvider.isSecureMode
                                ? Colors.teal
                                : const Color(0xFF2E7D32),
                            showBrowser: true,
                            onBrowserTap: () async {
                              final uri = Uri.parse(serverProvider.webUrl);
                              try {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(
                                    context,
                                  ).clearSnackBars();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        AppLocalizations.of(
                                          context,
                                        )!.couldNotOpenBrowser(e.toString()),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          // Default Login Badge
                          _buildLoginCredentialsBadge(context, theme),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty_details')),
            ),

            // ── File Filtering Toggle ──────────────────────────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => SizeTransition(
                sizeFactor: animation,
                axisAlignment: -1.0,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: serverProvider.isServerRunning
                  ? Padding(
                      key: const ValueKey('file_filtering_card'),
                      padding: const EdgeInsets.only(top: 10),
                      child: _buildFileFilteringCard(
                        context,
                        theme,
                        l10n,
                        serverProvider,
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty_filtering')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildModeSwitcher(
    BuildContext context,
    ThemeData theme,
    ServerProvider serverProvider,
  ) {
    final bool isSecure = serverProvider.isSecureMode;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          _buildModeOption(
            context: context,
            theme: theme,
            label: 'Standard',
            sublabel: 'FTP / HTTP',
            icon: Icons.lock_open_rounded,
            isSelected: !isSecure,
            selectedColor: Colors.blue.shade700,
            onTap: () => _handleModeSwitch(context, serverProvider, false),
          ),
          _buildModeOption(
            context: context,
            theme: theme,
            label: 'Secure',
            sublabel: 'FTPS / HTTPS',
            icon: Icons.lock_rounded,
            isSelected: isSecure,
            selectedColor: Colors.purple.shade600,
            onTap: () => _handleModeSwitch(context, serverProvider, true),
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption({
    required BuildContext context,
    required ThemeData theme,
    required String label,
    required String sublabel,
    required IconData icon,
    required bool isSelected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? selectedColor
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? selectedColor
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      sublabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: isSelected
                            ? selectedColor.withValues(alpha: 0.75)
                            : theme.colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.6,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainStatusCard(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
    ServerProvider serverProvider,
  ) {
    final isRunning = serverProvider.isServerRunning;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: 84, // Fixed height to prevent layout jumps
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isRunning
            ? const Color(0xFF2E7D32).withValues(alpha: 0.06)
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isRunning
              ? const Color(0xFF2E7D32).withValues(alpha: 0.25)
              : theme.colorScheme.outline.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // Animation / Icon
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            width: isRunning ? 72 : 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(isRunning ? 14 : 26),
              color: isRunning
                  ? const Color(0xFF2E7D32).withValues(alpha: 0.15)
                  : theme.colorScheme.surfaceVariant,
            ),
            child: isRunning
                ? Lottie.asset(
                    'assets/animation/File transfer loop animation.json',
                    fit: BoxFit.contain,
                    repeat: true,
                    options: LottieOptions(enableMergePaths: true),
                  )
                : Icon(
                    Icons.dns_outlined,
                    size: 26,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
          ),
          const SizedBox(width: 14),

          // Status Text
          Expanded(
            child: SizedBox(
              height: 52,
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      l10n.ftpServer,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      isRunning ? l10n.running : l10n.stopped,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: isRunning
                            ? const Color(0xFF2E7D32)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    if (isRunning && serverProvider.serverStartTime != null)
                      StreamBuilder<DateTime>(
                        stream: _timerStream,
                        builder: (context, snapshot) {
                          return Text(
                            'Started ${_formatTime(serverProvider.serverStartTime!)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.1,
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Status Pill
          _buildStatusPill(theme, isRunning, l10n),
        ],
      ),
    );
  }

  Widget _buildStatusPill(
    ThemeData theme,
    bool isRunning,
    AppLocalizations l10n,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isRunning
            ? const Color(0xFF2E7D32)
            : theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isRunning
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            isRunning ? l10n.on : l10n.off,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isRunning
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUrlCard(
    BuildContext context,
    ThemeData theme, {
    required String label,
    required String url,
    required IconData icon,
    required Color color,
    required bool showBrowser,
    VoidCallback? onBrowserTap,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SelectableText(
              url,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          if (showBrowser && onBrowserTap != null)
            IconButton(
              icon: const Icon(Icons.open_in_browser_rounded, size: 18),
              tooltip: 'Open in Browser',
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: onBrowserTap,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 16),
            tooltip: 'Copy',
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.urlCopied(label)),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF2E7D32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  margin: const EdgeInsets.all(16),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCredentialsBadge(BuildContext context, ThemeData theme) {
    final activeUsername =
        UserManagementService().currentUser?.username ?? 'Configured User';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 14,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            'Account:',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              activeUsername,
              style: TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
    ServerProvider serverProvider,
  ) {
    final isRunning = serverProvider.isServerRunning;
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            theme,
            icon: Icons.wifi_rounded,
            valueWidget: SizedBox(
              height: 22,
              child: ObfuscatedTextReveal(
                text: serverProvider.serverIpAddress ?? '192.168.0.1',
                isRevealed: isRunning,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isRunning
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                ),
              ),
            ),
            labelWidget: ObfuscatedTextReveal(
              text: '2121',
              prefixText: 'Port: ',
              isRevealed: isRunning,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            iconColor: isRunning ? theme.colorScheme.primary : Colors.grey,
            isRunning: isRunning,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            theme,
            icon: Icons.people_alt_outlined,
            valueWidget: SizedBox(
              height: 22,
              child: ObfuscatedTextReveal(
                text: '${serverProvider.activeConnections}',
                isRevealed: isRunning,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isRunning
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                ),
              ),
            ),
            labelWidget: Text(
              l10n.connections,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            iconColor: isRunning ? theme.colorScheme.secondary : Colors.grey,
            isRunning: isRunning,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    ThemeData theme, {
    required IconData icon,
    required Widget valueWidget,
    required Widget labelWidget,
    required Color iconColor,
    required bool isRunning,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [valueWidget, const SizedBox(height: 2), labelWidget],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileFilteringCard(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
    ServerProvider serverProvider,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.filter_list_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.fileFiltering,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  serverProvider.isFilteringEnabled
                      ? l10n.securityModeSomeFilesHidden
                      : l10n.fullAccessAllFilesVisible,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: serverProvider.isFilteringEnabled,
            onChanged: (value) async {
              try {
                await serverProvider.setFilteringEnabled(value);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${l10n.error}: $e'),
                      backgroundColor: theme.colorScheme.error,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class ObfuscatedTextReveal extends StatefulWidget {
  final String text;
  final bool isRevealed;
  final TextStyle? style;
  final String prefixText;

  const ObfuscatedTextReveal({
    super.key,
    required this.text,
    required this.isRevealed,
    this.style,
    this.prefixText = '',
  });

  @override
  State<ObfuscatedTextReveal> createState() => _ObfuscatedTextRevealState();
}

class _ObfuscatedTextRevealState extends State<ObfuscatedTextReveal>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _charCount;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _charCount = StepTween(
      begin: 0,
      end: widget.text.length,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    if (widget.isRevealed) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(ObfuscatedTextReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text) {
      _charCount = StepTween(
        begin: 0,
        end: widget.text.length,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    }
    if (widget.isRevealed && !oldWidget.isRevealed) {
      _controller.forward(from: 0.0);
    } else if (!widget.isRevealed && oldWidget.isRevealed) {
      _controller.reverse(from: 1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _charCount,
      builder: (context, child) {
        final revealedCount = _charCount.value;
        String result = widget.prefixText;
        for (int i = 0; i < widget.text.length; i++) {
          final char = widget.text[i];
          if (i < revealedCount || char == '.' || char == ':' || char == ' ') {
            result += char;
          } else {
            result += '*';
          }
        }
        return Text(
          result,
          style: widget.style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}
