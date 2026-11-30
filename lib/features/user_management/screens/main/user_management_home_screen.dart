import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../models/custom_role_model.dart';
import 'package:ftp_09_14_20225/core/services/user_management_service.dart';
import '../../services/custom_role_service_sqlite.dart';
import '../roles/predefined_roles_screen.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import '../../../../shared/widgets/app_bottom_nav_bar.dart';

class UserManagementHomeScreen extends StatefulWidget {
  final bool isEmbedded;
  const UserManagementHomeScreen({super.key, this.isEmbedded = false});

  @override
  State<UserManagementHomeScreen> createState() =>
      _UserManagementHomeScreenState();
}

class _UserManagementHomeScreenState extends State<UserManagementHomeScreen>
    with TickerProviderStateMixin {
  final UserManagementService _userService = UserManagementService();
  final CustomRoleServiceSQLite _customRoleService = CustomRoleServiceSQLite();
  List<UserModel> _users = [];
  List<CustomRole> _customRoles = [];
  bool _isLoading = true;
  late TabController _tabController;

  final TextEditingController _searchController = TextEditingController();
  List<UserModel> _filteredUsers = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _searchController.addListener(_onSearchChanged);
    _loadUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _isSearching = query.isNotEmpty;
      _filteredUsers = query.isEmpty
          ? List.from(_users)
          : _users.where((u) {
              return u.username.toLowerCase().contains(query) ||
                  _getRoleDisplayName(u).toLowerCase().contains(query);
            }).toList();
    });
  }

  Future<void> _loadUsers() async {
    try {
      await _userService.initialize();
      await _customRoleService.initialize();
      setState(() {
        _users = List.from(_userService.users);
        _customRoles = List.from(_customRoleService.activeRoles);
        _filteredUsers = List.from(_users);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorLoadingUsers(e.toString()),
          isError: true,
        );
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
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.userManagement),
        automaticallyImplyLeading: !widget.isEmbedded,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.65),
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          tabs: [
            Tab(
              text: AppLocalizations.of(context)!.users.toUpperCase(),
              icon: const Icon(Icons.people_alt_outlined, size: 18),
            ),
            Tab(
              text: AppLocalizations.of(context)!.roles.toUpperCase(),
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildUsersTab(theme, cs), _buildRolesTab()],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: _navigateToAddUser,
              icon: const Icon(Icons.person_add_rounded),
              label: Text(AppLocalizations.of(context)!.addUser),
              elevation: 3,
            )
          : null,
      bottomNavigationBar: widget.isEmbedded
          ? null
          : const AppBottomNavBar(
              currentIndex: 1,
              enableDefaultNavigation: true,
            ),
    );
  }

  Widget _buildUsersTab(ThemeData theme, ColorScheme cs) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_users.isEmpty) {
      return _buildEmptyState(
        icon: Icons.people_outline_rounded,
        title: AppLocalizations.of(context)!.noUsersYet,
        subtitle: AppLocalizations.of(context)!.addFirstUserSubtitle,
        action: ElevatedButton.icon(
          onPressed: _navigateToAddUser,
          icon: const Icon(Icons.person_add_rounded),
          label: Text(AppLocalizations.of(context)!.addFirstUser),
        ),
      );
    }

    final displayList = _filteredUsers;

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: TextField(
            controller: _searchController,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: AppLocalizations.of(context)!.searchUsers,
              hintStyle: TextStyle(color: cs.onSurfaceVariant),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: cs.onSurfaceVariant,
                size: 20,
              ),
              suffixIcon: _isSearching
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: cs.onSurfaceVariant,
                        size: 18,
                      ),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              filled: true,
              fillColor: cs.surfaceVariant.withValues(alpha: 0.3),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: cs.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: cs.primary),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              isDense: true,
            ),
          ),
        ),
        // Stats row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Text(
                _isSearching
                    ? AppLocalizations.of(context)!.usersOfTotal(
                        displayList.length.toString(),
                        _users.length.toString(),
                      )
                    : AppLocalizations.of(context)!.userCount(_users.length),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        // User list
        Expanded(
          child: displayList.isEmpty && _isSearching
              ? _buildEmptyState(
                  icon: Icons.search_off_rounded,
                  title: AppLocalizations.of(context)!.noResults,
                  subtitle: AppLocalizations.of(
                    context,
                  )!.noUsersMatch(_searchController.text),
                  action: TextButton.icon(
                    onPressed: () => _searchController.clear(),
                    icon: const Icon(Icons.clear_rounded),
                    label: Text(AppLocalizations.of(context)!.clearSearch),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: displayList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _buildUserCard(theme, cs, displayList[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildUserCard(ThemeData theme, ColorScheme cs, UserModel user) {
    final roleColor = _getRoleColor(user);
    final initial = user.username[0].toUpperCase();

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
          onTap: () => _viewUser(user),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Avatar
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
                      initial,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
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
                      Row(
                        children: [
                          Text(
                            user.username,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FutureBuilder<int>(
                            future: _userService.getUserUsageCount(user.id),
                            builder: (ctx, snap) {
                              final count = snap.data ?? 0;
                              if (count == 0) return const SizedBox.shrink();
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF2E7D32,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF2E7D32,
                                    ).withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF2E7D32),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.activeStatus(count.toString()),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF2E7D32),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          // Role chip
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: roleColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              _getRoleDisplayName(user),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: roleColor,
                              ),
                            ),
                          ),
                          if (user.email.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                user.email,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (user.rootPath != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              Icon(
                                Icons.folder_outlined,
                                size: 11,
                                color: cs.outline,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  user.rootPath!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.outline,
                                    fontFamily: 'monospace',
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Actions menu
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
                    if (val == 'view') _viewUser(user);
                    if (val == 'edit') _navigateToEditUser(user);
                    if (val == 'delete') _showDeleteConfirmation(user);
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
                          Text(AppLocalizations.of(context)!.editUser),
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

  Widget _buildRolesTab() {
    return const PredefinedRolesScreen();
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.surfaceVariant.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: cs.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 24), action],
          ],
        ),
      ),
    );
  }

  // ── Navigation ──────────────────────────────────────────────────

  Future<void> _navigateToAddUser() async {
    final result = await Navigator.of(context).pushNamed('/add-user');
    if (result != null) await _loadUsers();
  }

  Future<void> _navigateToEditUser(UserModel user) async {
    final result = await Navigator.of(
      context,
    ).pushNamed('/edit-user', arguments: user);
    if (result == true) await _loadUsers();
  }

  void _viewUser(UserModel user) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final roleColor = _getRoleColor(user);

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
            // Handle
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
            // Header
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
                      user.username[0].toUpperCase(),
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
                        user.username,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getRoleDisplayName(user),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: roleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _userDetailRow(
              theme,
              cs,
              Icons.email_outlined,
              AppLocalizations.of(context)!.email,
              user.email.isNotEmpty
                  ? user.email
                  : AppLocalizations.of(context)!.notSet,
            ),
            const SizedBox(height: 12),
            _userDetailRow(
              theme,
              cs,
              Icons.folder_outlined,
              AppLocalizations.of(context)!.accessPath,
              user.rootPath ?? AppLocalizations.of(context)!.notSet,
            ),
            const SizedBox(height: 12),
            _userDetailRow(
              theme,
              cs,
              Icons.calendar_today_outlined,
              AppLocalizations.of(context)!.created,
              user.createdAt.toString().split('.').first,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(AppLocalizations.of(context)!.editUser),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _navigateToEditUser(user);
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
                      _showDeleteConfirmation(user);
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

  Widget _userDetailRow(
    ThemeData theme,
    ColorScheme cs,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: cs.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmation(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(AppLocalizations.of(context)!.deleteUser),
          ],
        ),
        content: Text(
          AppLocalizations.of(context)!.deleteUserConfirm(user.username),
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
              await _deleteUser(user);
            },
            child: Text(AppLocalizations.of(context)!.delete),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteUser(UserModel user) async {
    try {
      await _userService.deleteUser(user.id);
      await _loadUsers();
      if (mounted)
        _showSnackBar(AppLocalizations.of(context)!.userDeleted(user.username));
    } catch (e) {
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorDeletingUser(e.toString()),
          isError: true,
        );
    }
  }

  Color _getRoleColor(UserModel user) {
    if (user.customRoleId != null) {
      final role = _customRoles.firstWhere(
        (r) => r.id == user.customRoleId,
        orElse: () => CustomRole(
          id: '',
          name: '',
          description: '',
          permissions: [],
          createdAt: DateTime.now(),
          color: '#9E9E9E',
        ),
      );
      try {
        return Color(int.parse(role.color.replaceFirst('#', '0xff')));
      } catch (_) {}
    }
    return const Color(0xFF757575);
  }

  String _getRoleDisplayName(UserModel user) {
    if (user.customRoleId != null) {
      final role = _customRoles.firstWhere(
        (r) => r.id == user.customRoleId,
        orElse: () => CustomRole(
          id: '',
          name: AppLocalizations.of(context)!.unknownRole,
          description: '',
          permissions: [],
          createdAt: DateTime.now(),
          color: '#9E9E9E',
        ),
      );
      return role.name;
    }
    return AppLocalizations.of(context)!.noRole;
  }
}
