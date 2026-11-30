import 'package:flutter/material.dart';
import '../../services/custom_role_service_sqlite.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';
import '../../models/custom_role_model.dart';

class EditRoleScreen extends StatefulWidget {
  final CustomRole role;

  const EditRoleScreen({super.key, required this.role});

  @override
  State<EditRoleScreen> createState() => _EditRoleScreenState();
}

class _EditRoleScreenState extends State<EditRoleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _customRoleService = CustomRoleServiceSQLite();

  List<String> _selectedPermissions = [];
  double _priority = 5.0;
  String _selectedColor = '#2196F3';
  bool _isLoading = false;

  final List<String> _availablePermissions = [
    'View Directory',
    'Download',
    'Upload',
    'Create Folder',
    'Rename',
    'Delete',
  ];

  final List<String> _colorOptions = [
    '#F44336',
    '#E91E63',
    '#9C27B0',
    '#673AB7',
    '#3F51B5',
    '#2196F3',
    '#03A9F4',
    '#00BCD4',
    '#009688',
    '#4CAF50',
    '#8BC34A',
    '#CDDC39',
    '#FFEB3B',
    '#FFC107',
    '#FF9800',
    '#FF5722',
  ];

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.role.name;
    _descriptionController.text = widget.role.description;
    _selectedPermissions = List.from(widget.role.permissions);
    _priority = widget.role.priority.toDouble().clamp(1.0, 10.0);
    _selectedColor = widget.role.color;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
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

  Future<void> _updateRole() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPermissions.isEmpty) {
      _showSnackBar(
        AppLocalizations.of(context)!.pleaseSelectPermission,
        isError: true,
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final updatedRole = widget.role.copyWith(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        permissions: _selectedPermissions,
        color: _selectedColor,
        priority: _priority.toInt(),
      );
      await _customRoleService.updateRole(updatedRole);
      if (mounted) {
        _showSnackBar(AppLocalizations.of(context)!.roleUpdatedSuccessfully);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted)
        _showSnackBar(
          AppLocalizations.of(context)!.errorUpdatingRole(e.toString()),
          isError: true,
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.editRole),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _isLoading ? null : _updateRole,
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
                      AppLocalizations.of(context)!.save,
                      style: TextStyle(fontWeight: FontWeight.w700),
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
            _sectionLabel(AppLocalizations.of(context)!.roleDetails, cs),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                children: [
                  _formField(
                    controller: _nameController,
                    label: AppLocalizations.of(context)!.roleName,
                    hint: AppLocalizations.of(context)!.enterRoleNameHint,
                    icon: Icons.badge_outlined,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty)
                        return AppLocalizations.of(context)!.roleNameRequired;
                      if (v.trim().length < 3)
                        return AppLocalizations.of(context)!.atLeast3Characters;
                      if (v.trim().length > 50)
                        return AppLocalizations.of(
                          context,
                        )!.maximum50Characters;
                      return null;
                    },
                  ),
                  Divider(height: 1, color: cs.outlineVariant),
                  _formField(
                    controller: _descriptionController,
                    label: AppLocalizations.of(context)!.descriptionOptional,
                    hint: AppLocalizations.of(context)!.whatThisRoleIsFor,
                    icon: Icons.description_outlined,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _sectionLabel(AppLocalizations.of(context)!.appearance, cs),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: _colorOptions.map((color) {
                  final isSelected = _selectedColor == color;
                  final c = Color(int.parse(color.replaceFirst('#', '0xff')));
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: cs.onSurface, width: 3)
                            : Border.all(color: Colors.transparent, width: 0),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: c.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ]
                            : [],
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            _sectionLabel(AppLocalizations.of(context)!.permissions, cs),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availablePermissions.map((permission) {
                  final isSelected = _selectedPermissions.contains(permission);
                  return FilterChip(
                    label: Text(permission),
                    selected: isSelected,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      color: isSelected ? cs.primary : cs.onSurfaceVariant,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    backgroundColor: cs.surfaceVariant.withValues(alpha: 0.5),
                    selectedColor: cs.primary.withValues(alpha: 0.15),
                    side: BorderSide(
                      color: isSelected
                          ? cs.primary.withValues(alpha: 0.5)
                          : Colors.transparent,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    onSelected: (selected) {
                      setState(() {
                        if (selected)
                          _selectedPermissions.add(permission);
                        else
                          _selectedPermissions.remove(permission);
                      });
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            _sectionLabel(
              AppLocalizations.of(
                context,
              )!.priorityLabel(_priority.toInt().toString()),
              cs,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Slider(
                value: _priority,
                min: 1,
                max: 10,
                divisions: 9,
                activeColor: cs.primary,
                inactiveColor: cs.surfaceVariant,
                label: _priority.toInt().toString(),
                onChanged: (v) => setState(() => _priority = v),
              ),
            ),
            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(AppLocalizations.of(context)!.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _updateRole,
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
                            AppLocalizations.of(context)!.saveChanges,
                            style: TextStyle(fontWeight: FontWeight.w600),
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

  Widget _sectionLabel(String text, ColorScheme cs) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: cs.primary,
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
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
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
