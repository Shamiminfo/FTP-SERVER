import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/custom_role_model.dart' as custom_role;
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import '../../services/custom_role_service_sqlite.dart';

class PredefinedRolesScreen extends StatefulWidget {
  const PredefinedRolesScreen({super.key});

  @override
  State<PredefinedRolesScreen> createState() => _PredefinedRolesScreenState();
}

class _PredefinedRolesScreenState extends State<PredefinedRolesScreen> {
  final CustomRoleServiceSQLite _roleService = CustomRoleServiceSQLite();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    try {
      await _roleService.initialize();
      setState(() => _isLoading = false);
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFC62828)
            : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _roleService,
      child: Consumer<CustomRoleServiceSQLite>(
        builder: (context, roleService, _) {
          return Scaffold(
            body: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : roleService.activeRoles.isEmpty
                ? _buildEmptyState(context)
                : _buildRolesList(context, roleService.activeRoles),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _navigateToCreateRole,
              icon: const Icon(Icons.add_rounded),
              label: Text(AppLocalizations.of(context)!.newRole),
              elevation: 3,
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.surfaceVariant.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.admin_panel_settings_outlined,
                size: 48,
                color: cs.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context)!.noRolesYet,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppLocalizations.of(context)!.createRolesSubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _navigateToCreateRole,
              icon: const Icon(Icons.add_rounded),
              label: Text(AppLocalizations.of(context)!.createFirstRole),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _restoreDefaultRoles,
              icon: const Icon(Icons.restore_rounded),
              label: Text(AppLocalizations.of(context)!.restoreDefaultRoles),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRolesList(
    BuildContext context,
    List<custom_role.CustomRole> roles,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      children: [
        // Header stats
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Text(
                AppLocalizations.of(context)!.rolesCount(roles.length),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.restore_rounded, size: 16),
                label: Text(
                  AppLocalizations.of(context)!.restoreDefaults,
                  style: TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: _restoreDefaultRoles,
              ),
            ],
          ),
        ),
        // Role cards
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRoles,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              itemCount: roles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) => _buildRoleCard(theme, cs, roles[i]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard(
    ThemeData theme,
    ColorScheme cs,
    custom_role.CustomRole role,
  ) {
    Color roleColor;
    try {
      roleColor = Color(int.parse(role.color.replaceFirst('#', '0xff')));
    } catch (_) {
      roleColor = cs.primary;
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _viewRole(role),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Color avatar
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: roleColor.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      role.name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: roleColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (role.description.isNotEmpty)
                        Text(
                          role.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 4),
                      // Permissions chips
                      Row(
                        children: [
                          ...role.permissions
                              .take(3)
                              .map(
                                (p) => Container(
                                  margin: const EdgeInsets.only(right: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: roleColor.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    p,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: roleColor,
                                    ),
                                  ),
                                ),
                              ),
                          if (role.permissions.length > 3)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surfaceVariant,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '+${role.permissions.length - 3}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Menu
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (val) {
                    if (val == 'view') _viewRole(role);
                    if (val == 'edit') _showEditRoleDialog(role);
                    if (val == 'delete') _showDeleteConfirmation(role);
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          const Icon(Icons.visibility_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(AppLocalizations.of(context)!.viewDetails),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          const Icon(Icons.edit_outlined, size: 18),
                          const SizedBox(width: 10),
                          Text(AppLocalizations.of(context)!.editRole),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppLocalizations.of(context)!.delete,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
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

  Future<void> _navigateToCreateRole() async {
    final result = await Navigator.of(context).pushNamed('/create-role');
    if (result == true) await _roleService.initialize();
  }

  Future<void> _showEditRoleDialog(custom_role.CustomRole role) async {
    final result = await Navigator.of(
      context,
    ).pushNamed('/edit-role', arguments: role);
    if (result == true) await _roleService.initialize();
  }

  void _viewRole(custom_role.CustomRole role) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    Color roleColor;
    try {
      roleColor = Color(int.parse(role.color.replaceFirst('#', '0xff')));
    } catch (_) {
      roleColor = cs.primary;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: roleColor.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      role.name[0].toUpperCase(),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: roleColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (role.description.isNotEmpty)
                        Text(
                          role.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context)!.permissions,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: role.permissions
                  .map(
                    (p) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: roleColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        p,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: roleColor,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(AppLocalizations.of(context)!.editRole),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showEditRoleDialog(role);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text(AppLocalizations.of(context)!.delete),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.error,
                      foregroundColor: cs.onError,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showDeleteConfirmation(role);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(custom_role.CustomRole role) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppLocalizations.of(context)!.deleteRole),
        content: Text(
          AppLocalizations.of(context)!.deleteRoleConfirm(role.name),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _deleteRole(role);
            },
            child: Text(AppLocalizations.of(context)!.delete),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRole(custom_role.CustomRole role) async {
    try {
      final usageCount = await _roleService.getRoleUsageCount(role.id);
      if (usageCount > 0) {
        if (mounted)
          _showSnackBar(
            AppLocalizations.of(
              context,
            )!.cannotDeleteRoleUsed(usageCount.toString()),
            isError: true,
          );
        return;
      }
      await _roleService.deleteRole(role.id);
      await _roleService.initialize();
      if (mounted)
        _showSnackBar(AppLocalizations.of(context)!.roleDeleted(role.name));
    } catch (e) {
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorDeletingRole(e.toString()),
          isError: true,
        );
    }
  }

  Future<void> _restoreDefaultRoles() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(AppLocalizations.of(context)!.restoreDefaultRoles),
        content: Text(AppLocalizations.of(context)!.restoreDefaultRolesDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.restore),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _roleService.restoreDefaultRoles();
      await _roleService.initialize();
      if (mounted)
        _showSnackBar(AppLocalizations.of(context)!.defaultRolesRestored);
    } catch (e) {
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorString(e.toString()),
          isError: true,
        );
    }
  }
}
