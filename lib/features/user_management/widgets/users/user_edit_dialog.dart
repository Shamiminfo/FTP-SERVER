import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/user_management_service.dart';
import '../../services/custom_role_service_sqlite.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import '../../models/custom_role_model.dart' as custom_role;

class SimpleEditUserDialog extends StatefulWidget {
  final UserModel user;
  final Function(UserModel) onUserUpdated;

  const SimpleEditUserDialog({
    super.key,
    required this.user,
    required this.onUserUpdated,
  });

  @override
  State<SimpleEditUserDialog> createState() => _SimpleEditUserDialogState();
}

class _SimpleEditUserDialogState extends State<SimpleEditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final UserManagementService _userService = UserManagementService();
  final CustomRoleServiceSQLite _roleService = CustomRoleServiceSQLite();
  custom_role.CustomRole? _selectedRole;
  List<custom_role.CustomRole> _availableRoles = [];
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _changePassword = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.user.username;
    _emailController.text = widget.user.email;
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    try {
      await _roleService.initialize();
      setState(() {
        _availableRoles = _roleService.activeRoles;
        if (widget.user.customRoleId != null) {
          _selectedRole = _availableRoles.firstWhere(
            (role) => role.id == widget.user.customRoleId,
            orElse: () => _availableRoles.first,
          );
        } else if (_availableRoles.isNotEmpty) {
          _selectedRole = _availableRoles.first;
        }
      });
    } catch (e) {
      print('Error loading roles: $e');
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppLocalizations.of(context)!.editUser),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Username is required';
                  }
                  if (value.trim().length < 3) {
                    return 'Username must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value)) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<custom_role.CustomRole>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'User Role',
                  prefixIcon: Icon(Icons.admin_panel_settings),
                  border: OutlineInputBorder(),
                ),
                items: _availableRoles.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _getRoleColor(role),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(role.name),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (role) => setState(() => _selectedRole = role),
              ),
              const SizedBox(height: 16),
              CheckboxListTile(
                title: Text(AppLocalizations.of(context)!.changePassword),
                value: _changePassword,
                onChanged: (value) =>
                    setState(() => _changePassword = value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (_changePassword) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  obscureText: _obscurePassword,
                  validator: _changePassword
                      ? (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password is required';
                          }
                          if (value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        }
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updateUser,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(AppLocalizations.of(context)!.updateUser),
        ),
      ],
    );
  }

  Color _getRoleColor(custom_role.CustomRole? role) {
    if (role == null) return Colors.grey;
    try {
      return Color(int.parse(role.color.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.blue;
    }
  }

  Future<void> _updateUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final updatedUser = widget.user.copyWith(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        customRoleId: _selectedRole?.id,
        password: _changePassword
            ? _passwordController.text
            : widget.user.password,
      );

      await _userService.updateUser(updatedUser);

      if (mounted) {
        widget.onUserUpdated(updatedUser);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'User "${updatedUser.username}" updated successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.errorUpdatingUser(e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
