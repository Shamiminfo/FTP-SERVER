import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../core/providers/server_provider.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/notification_service.dart';
import '../../generated/l10n/app_localizations.dart';

class ServerControlButton extends StatefulWidget {
  final double height;
  final EdgeInsetsGeometry? margin;

  const ServerControlButton({super.key, this.height = 52.0, this.margin});

  @override
  State<ServerControlButton> createState() => _ServerControlButtonState();
}

class _ServerControlButtonState extends State<ServerControlButton> {
  Future<void> _toggleServer() async {
    final serverProvider = Provider.of<ServerProvider>(context, listen: false);

    if (serverProvider.isLoading) return;

    if (!serverProvider.isServerRunning) {
      // 0. Network Connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      bool hasConnection =
          connectivityResult.contains(ConnectivityResult.wifi) ||
          connectivityResult.contains(ConnectivityResult.mobile) ||
          connectivityResult.contains(ConnectivityResult.ethernet) ||
          connectivityResult.contains(ConnectivityResult.vpn);

      if (connectivityResult.contains(ConnectivityResult.none) &&
          connectivityResult.length == 1) {
        hasConnection = false;
      }

      if (!hasConnection) {
        if (!mounted) return;
        await _showNetworkErrorModal(context);
        return;
      }

      final permissionService = PermissionService();

      // 1. Storage Permission
      bool hasStorage = await permissionService.isStoragePermissionGranted();
      if (!hasStorage) {
        final granted = await _showProactivePermissionModal(
          context: context,
          title: 'Storage Permission',
          description:
              'Storage access is required to share files over the FTP server.',
          icon: Icons.folder_shared_rounded,
          iconColor: Colors.orange,
        );
        if (!granted) return;
        await permissionService.requestStoragePermission();
      }

      // 2. Battery Optimization
      bool isIgnoringBattery = await permissionService
          .isBatteryOptimizationIgnored();
      if (!isIgnoringBattery) {
        final granted = await _showProactivePermissionModal(
          context: context,
          title: 'Battery Optimization',
          description:
              'Allowing the app to run in the background without battery restrictions keeps the FTP server stable.',
          icon: Icons.battery_charging_full_rounded,
          iconColor: Colors.blue,
        );
        if (!granted) return;
        await permissionService.requestIgnoreBatteryOptimization();
      }

      // 3. Notification Permission
      bool hasNotification = await NotificationService()
          .areNotificationsEnabled();
      if (!hasNotification) {
        final granted = await _showProactivePermissionModal(
          context: context,
          title: 'Notification Permission',
          description:
              'Notification permission is required to keep the server running in the background and show its status.',
          icon: Icons.notifications_active_rounded,
          iconColor: Colors.green,
        );
        if (!granted) return;
        await NotificationService().requestNotificationPermission();
      }
    }

    HapticFeedback.mediumImpact();

    try {
      // Run server toggle in background to prevent UI blocking
      await Future.microtask(() async {
        await serverProvider.toggleServer();
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  serverProvider.isServerRunning
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    serverProvider.isServerRunning
                        ? 'Server started successfully'
                        : 'Server stopped successfully',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: serverProvider.isServerRunning
                ? const Color(0xFF10B981)
                : const Color(0xFF475569),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      // Show error message
      if (mounted) {
        final isPermissionError = e.toString().contains('permissions');

        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isPermissionError
                  ? 'Storage permission required: Please allow file access to start the FTP server.'
                  : 'Failed to start server: ${e.toString()}',
            ),
            backgroundColor: isPermissionError
                ? Colors.orange.shade800
                : Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 4),
            action: isPermissionError
                ? SnackBarAction(
                    label: 'Grant',
                    textColor: Colors.white,
                    onPressed: () async {
                      try {
                        await serverProvider.startServer();
                      } catch (_) {
                        if (mounted) {
                          _showPermissionDialog(context);
                        }
                      }
                    },
                  )
                : null,
          ),
        );
      }
    }
  }

  void _showPermissionDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(l10n.storagePermissionRequired),
          content: Text(l10n.storagePermissionMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                openAppSettings();
              },
              child: Text(l10n.openSettings),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _showProactivePermissionModal({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 42, color: iconColor),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(l10n.cancel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              elevation: 0,
                              backgroundColor: Theme.of(
                                ctx,
                              ).colorScheme.primary,
                              foregroundColor: Theme.of(
                                ctx,
                              ).colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.continueText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ) ??
        false;
  }

  Future<void> _showNetworkErrorModal(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    size: 42,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'No Network Connection',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    ctx,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'Please connect to a local network (Wi-Fi) or mobile data to start the FTP server.',
                  textAlign: TextAlign.center,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                      backgroundColor: Theme.of(ctx).colorScheme.primary,
                      foregroundColor: Theme.of(ctx).colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(AppLocalizations.of(context)!.ok),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Consumer<ServerProvider>(
      builder: (context, serverProvider, child) {
        final isRunning = serverProvider.isServerRunning;
        final isLoading = serverProvider.isLoading;

        final theme = Theme.of(context);
        final primaryColor = theme.colorScheme.primary;

        // Modern gradients
        final gradientColors = isRunning
            ? const [Color(0xFFE11D48), Color(0xFFBE123C)] // Crimson rose
            : [
                primaryColor,
                primaryColor.withValues(alpha: 0.85),
              ]; // App primary color

        final glowColor = isRunning ? const Color(0xFFE11D48) : primaryColor;

        Widget buttonWidget = AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            boxShadow: [
              BoxShadow(
                color: glowColor.withValues(alpha: 0.32),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isLoading ? null : _toggleServer,
              borderRadius: BorderRadius.circular(14),
              splashColor: Colors.white.withValues(alpha: 0.15),
              highlightColor: Colors.white.withValues(alpha: 0.08),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: anim, child: child),
                  ),
                  child: isLoading
                      ? Row(
                          key: const ValueKey('loading_state'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              l10n.processing,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          key: ValueKey(
                            'state_${isRunning ? "running" : "stopped"}',
                          ),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isRunning
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isRunning ? l10n.stopServer : l10n.startServer,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );

        if (widget.margin != null) {
          buttonWidget = Padding(padding: widget.margin!, child: buttonWidget);
        }

        return buttonWidget;
      },
    );
  }
}
