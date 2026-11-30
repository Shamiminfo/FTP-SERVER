import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/user_management_service.dart';
import '../../models/custom_role_model.dart';
import '../../services/custom_role_service_sqlite.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';

class EditUserScreen extends StatefulWidget {
  final UserModel user;

  const EditUserScreen({super.key, required this.user});

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final UserManagementService _userService = UserManagementService();
  final CustomRoleServiceSQLite _customRoleService = CustomRoleServiceSQLite();

  CustomRole? _selectedCustomRole;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _changePassword = false;

  String? _selectedFolder;
  List<String> _availableFolders = [];
  bool _isLoadingFolders = false;
  bool _useCustomFolder = false;

  List<CustomRole> _customRoles = [];
  bool _isLoadingCustomRoles = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.user.username;
    _emailController.text = widget.user.email;
    _selectedFolder = widget.user.rootPath;
    _useCustomFolder = widget.user.rootPath != '/storage/emulated/0';
    _loadAvailableFolders();
    _loadCustomRoles();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isLoadingCustomRoles) _loadCustomRoles();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailableFolders() async {
    setState(() => _isLoadingFolders = true);
    try {
      List<String> folders = [];
      final externalStorageDir = await getExternalStorageDirectory();
      if (externalStorageDir != null) {
        final mainStoragePath = externalStorageDir.path.split(
          '/Android/data',
        )[0];
        folders.add(mainStoragePath);
        for (final folder in [
          'DCIM',
          'Download',
          'Documents',
          'Movies',
          'Music',
          'Pictures',
          'WhatsApp',
          'Telegram',
        ]) {
          folders.add('$mainStoragePath/$folder');
        }
      } else {
        folders = [
          '/storage/emulated/0',
          '/storage/emulated/0/DCIM',
          '/storage/emulated/0/Download',
          '/storage/emulated/0/Documents',
          '/storage/emulated/0/Music',
          '/storage/emulated/0/Pictures',
        ];
      }
      final externalDirs = await getExternalStorageDirectories();
      if (externalDirs != null) {
        for (final dir in externalDirs) {
          final path = dir.path;
          if (path.contains('/storage/') && !path.contains('/Android/data')) {
            final parts = path.split('/');
            if (parts.length >= 3) {
              final storageRoot = '/${parts[1]}/${parts[2]}';
              if (!folders.contains(storageRoot)) folders.add(storageRoot);
            }
          }
        }
      }
      folders = folders.toSet().toList();
      setState(() {
        _availableFolders = folders;
        if (_selectedFolder != null && !folders.contains(_selectedFolder)) {
          _availableFolders.insert(0, _selectedFolder!);
        }
        _isLoadingFolders = false;
      });
    } catch (e) {
      setState(() => _isLoadingFolders = false);
    }
  }

  Future<void> _loadCustomRoles() async {
    setState(() => _isLoadingCustomRoles = true);
    try {
      await _customRoleService.initialize();
      setState(() {
        _customRoles = _customRoleService.activeRoles;
        _isLoadingCustomRoles = false;

        if (widget.user.customRoleId != null) {
          try {
            _selectedCustomRole = _customRoles.firstWhere(
              (r) => r.id == widget.user.customRoleId,
            );
          } catch (_) {
            _selectedCustomRole = _customRoles.isNotEmpty
                ? _customRoles.first
                : null;
          }
        }
      });
    } catch (e) {
      setState(() => _isLoadingCustomRoles = false);
    }
  }

  Future<void> _updateUser() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCustomRole == null) {
      _showSnackBar(
        AppLocalizations.of(context)!.pleaseSelectCustomRole,
        isError: true,
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final updatedUser = widget.user.copyWith(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        customRoleId: _selectedCustomRole?.id,
        permissions: _selectedCustomRole?.permissions,
        rootPath: _selectedFolder,
        password: _changePassword
            ? _passwordController.text
            : widget.user.password,
      );

      await _userService.updateUser(updatedUser);
      if (mounted) {
        _showSnackBar(AppLocalizations.of(context)!.userUpdatedSuccessfully);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorUpdatingUser(e.toString()),
          isError: true,
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editUser),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _isLoading ? null : _updateUser,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      l10n.save,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionLabel(l10n.basicInformation, cs.primary),
            const SizedBox(height: 8),
            _buildInfoCard(theme, cs, l10n),

            const SizedBox(height: 24),
            _sectionLabel(l10n.folderAccess, cs.primary),
            const SizedBox(height: 8),
            _buildFolderCard(theme, cs, l10n),

            const SizedBox(height: 24),
            _sectionLabel(l10n.userRole, cs.primary),
            const SizedBox(height: 8),
            _buildRoleCard(theme, cs, l10n),

            const SizedBox(height: 32),
            // Bottom action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _updateUser,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.save,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text, Color primaryColor) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: primaryColor,
      ),
    );
  }

  Widget _buildInfoCard(
    ThemeData theme,
    ColorScheme cs,
    AppLocalizations l10n,
  ) {
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Column(
        children: [
          _formField(
            controller: _usernameController,
            label: l10n.username,
            hint: l10n.enterUsername,
            icon: Icons.person_outline_rounded,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return l10n.usernameRequired;
              if (v.trim().length < 3) return l10n.usernameMin3Characters;
              return null;
            },
          ),
          Divider(height: 1, color: cs.outlineVariant),
          _formField(
            controller: _emailController,
            label: '${l10n.email} (${l10n.optional})',
            hint: 'user@example.com',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v != null && v.trim().isNotEmpty) {
                final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!regex.hasMatch(v.trim())) return l10n.validationError;
              }
              return null;
            },
          ),
          Divider(height: 1, color: cs.outlineVariant),
          ListTile(
            title: Text(
              l10n.changePassword,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Switch(
              value: _changePassword,
              onChanged: (v) => setState(() => _changePassword = v),
              activeColor: cs.primary,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 2,
            ),
            visualDensity: VisualDensity.compact,
          ),
          if (_changePassword) ...[
            Divider(height: 1, color: cs.outlineVariant),
            _passwordField(cs, l10n),
          ],
        ],
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 20),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _passwordField(ColorScheme cs, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        decoration: InputDecoration(
          labelText: l10n.newPassword,
          hintText: l10n.passwordMin6Characters,
          prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
              color: cs.onSurfaceVariant,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
        validator: _changePassword
            ? (v) {
                if (v == null || v.isEmpty) return l10n.passwordRequired;
                if (v.length < 6) return l10n.passwordMin6Characters;
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildFolderCard(
    ThemeData theme,
    ColorScheme cs,
    AppLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        children: [
          // Default / Custom toggle
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: _folderOptionButton(
                    theme: theme,
                    cs: cs,
                    icon: Icons.home_rounded,
                    label: l10n.useDefault,
                    sublabel: l10n.mainStorage,
                    selected: !_useCustomFolder,
                    onTap: () => setState(() {
                      _useCustomFolder = false;
                      _selectedFolder = '/storage/emulated/0';
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _folderOptionButton(
                    theme: theme,
                    cs: cs,
                    icon: Icons.folder_open_rounded,
                    label: l10n.useCustom,
                    sublabel: l10n.selectFolder,
                    selected: _useCustomFolder,
                    onTap: () => setState(() => _useCustomFolder = true),
                  ),
                ),
              ],
            ),
          ),

          // Custom folder picker
          if (_useCustomFolder) ...[
            Divider(height: 1, color: cs.outlineVariant),
            InkWell(
              onTap: _showFolderBottomSheet,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(Icons.folder_rounded, size: 20, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedFolder != null
                            ? _getFolderDisplayName(_selectedFolder!)
                            : l10n.selectCustomFolder,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _selectedFolder != null
                              ? cs.onSurface
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurfaceVariant,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ],

          Divider(height: 1, color: cs.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _useCustomFolder
                        ? l10n.userWillHaveAccessToSelectedFolder
                        : l10n.userWillHaveAccessToMainStorageFolder,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.primary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _folderOptionButton({
    required ThemeData theme,
    required ColorScheme cs,
    required IconData icon,
    required String label,
    required String sublabel,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.08)
              : cs.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? cs.primary : cs.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 26,
              color: selected ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? cs.primary : cs.onSurface,
              ),
            ),
            Text(
              sublabel,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    ThemeData theme,
    ColorScheme cs,
    AppLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: _isLoadingCustomRoles
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          : _customRoles.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 36,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.noCustomRolesAvailable,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () async {
                      await Navigator.of(context).pushNamed('/create-role');
                      _loadCustomRoles();
                    },
                    child: Text(AppLocalizations.of(context)!.createRoleFirst),
                  ),
                ],
              ),
            )
          : InkWell(
              onTap: _showRoleBottomSheet,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _selectedCustomRole != null
                            ? Color(
                                int.parse(
                                  _selectedCustomRole!.color.replaceFirst(
                                    '#',
                                    '0xff',
                                  ),
                                ),
                              ).withValues(alpha: 0.15)
                            : cs.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: _selectedCustomRole != null
                          ? Center(
                              child: Text(
                                _selectedCustomRole!.name[0].toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(
                                    int.parse(
                                      _selectedCustomRole!.color.replaceFirst(
                                        '#',
                                        '0xff',
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Icon(
                              Icons.workspace_premium_outlined,
                              size: 18,
                              color: cs.onSurfaceVariant,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedCustomRole?.name ?? l10n.selectCustomRole,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: _selectedCustomRole != null
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: _selectedCustomRole != null
                                  ? cs.onSurface
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                          if (_selectedCustomRole != null)
                            Text(
                              '${_selectedCustomRole!.permissions.length} permissions',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurfaceVariant,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _showRoleBottomSheet() {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Text(
                    AppLocalizations.of(context)!.selectCustomRole,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await Navigator.of(context).pushNamed('/create-role');
                      _loadCustomRoles();
                    },
                    child: Text(AppLocalizations.of(context)!.plusNewRole),
                  ),
                ],
              ),
            ),
            ..._customRoles.map((role) {
              final isSelected = role.id == _selectedCustomRole?.id;
              Color roleColor;
              try {
                roleColor = Color(
                  int.parse(role.color.replaceFirst('#', '0xff')),
                );
              } catch (_) {
                roleColor = cs.primary;
              }
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: Material(
                  color: isSelected
                      ? cs.primary.withValues(alpha: 0.06)
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isSelected
                          ? cs.primary.withValues(alpha: 0.3)
                          : Colors.transparent,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: roleColor.withValues(alpha: 0.15),
                      child: Text(
                        role.name[0].toUpperCase(),
                        style: TextStyle(
                          color: roleColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    title: Text(
                      role.name,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      l10n.permissionsCountAndDesc(
                        role.permissions.length.toString(),
                        role.description,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle_rounded, color: cs.primary)
                        : null,
                    onTap: () {
                      setState(() => _selectedCustomRole = role);
                      Navigator.pop(ctx);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  void _showFolderBottomSheet() {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                AppLocalizations.of(context)!.selectFolder,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_isLoadingFolders)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: _availableFolders.length,
                  itemBuilder: (ctx, i) {
                    final folder = _availableFolders[i];
                    final isSelected = folder == _selectedFolder;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Material(
                        color: isSelected
                            ? cs.primary.withValues(alpha: 0.06)
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected
                                ? cs.primary.withValues(alpha: 0.3)
                                : Colors.transparent,
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            i == 0
                                ? Icons.phone_android_rounded
                                : Icons.folder_rounded,
                            color: isSelected
                                ? cs.primary
                                : cs.onSurfaceVariant,
                          ),
                          title: Text(
                            _getFolderDisplayName(folder),
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            folder,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: cs.primary,
                                )
                              : null,
                          onTap: () {
                            setState(() => _selectedFolder = folder);
                            Navigator.pop(ctx);
                          },
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    );
  }

  String _getFolderDisplayName(String folder) {
    if (folder == '/storage/emulated/0') return 'Internal Storage';
    if (folder.contains('/storage/emulated/0/')) {
      return folder.replaceFirst('/storage/emulated/0/', '');
    }
    if (folder.contains('/storage/')) {
      final parts = folder.split('/');
      if (parts.length >= 3) {
        return parts[2] == 'emulated' ? 'Internal Storage' : 'SD Card';
      }
    }
    final parts = folder.split('/');
    return parts.isNotEmpty && parts.last.isNotEmpty ? parts.last : 'Folder';
  }
}
