import 'package:flutter/material.dart';
import '../../../core/models/ftp_settings_model.dart';
import '../../../core/services/ftp_settings_service.dart';
import 'package:ftp_09_14_20225/generated/l10n/app_localizations.dart';

class FtpSettingsScreen extends StatefulWidget {
  const FtpSettingsScreen({super.key});

  @override
  State<FtpSettingsScreen> createState() => _FtpSettingsScreenState();
}

class _FtpSettingsScreenState extends State<FtpSettingsScreen> {
  final FtpSettingsService _settingsService = FtpSettingsService();
  late FtpSettingsModel _settings;
  bool _isLoading = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    await _settingsService.initialize();
    setState(() {
      _settings = _settingsService.settings;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    if (!_hasChanges) return;

    setState(() => _isLoading = true);

    try {
      // Validate settings
      final errors = _settingsService.validateSettings(_settings);
      if (errors.isNotEmpty) {
        _showErrorDialog('Validation Error', errors.join('\n'));
        return;
      }

      // Save settings
      await _settingsService.updateSettings(_settings);

      setState(() {
        _hasChanges = false;
        _isLoading = false;
      });

      _showSuccessSnackBar(
        AppLocalizations.of(context)!.settingsSavedSuccessfully,
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorDialog('Error', 'Failed to save settings: $e');
    }
  }

  void _updateSetting(String key, dynamic value) {
    setState(() {
      _settings = _settings.copyWith(
        // Server Configuration
        port: key == 'port' ? value : null,
        rootPath: key == 'rootPath' ? value : null,
        maxConnections: key == 'maxConnections' ? value : null,
        connectionTimeout: key == 'connectionTimeout' ? value : null,
        enablePassiveMode: key == 'enablePassiveMode' ? value : null,
        enableActiveMode: key == 'enableActiveMode' ? value : null,

        // Security Settings
        enableAuthentication: key == 'enableAuthentication' ? value : null,
        enableBruteForceProtection: key == 'enableBruteForceProtection'
            ? value
            : null,
        maxFailedAttempts: key == 'maxFailedAttempts' ? value : null,
        lockoutDuration: key == 'lockoutDuration' ? value : null,
        enableFileFiltering: key == 'enableFileFiltering' ? value : null,
        allowAnonymousAccess: key == 'allowAnonymousAccess' ? value : null,

        // Logging Settings
        enableLogging: key == 'enableLogging' ? value : null,
        logLevel: key == 'logLevel' ? value : null,
        maxLogFiles: key == 'maxLogFiles' ? value : null,
        maxLogSize: key == 'maxLogSize' ? value : null,

        // Advanced Settings
        enableSSL: key == 'enableSSL' ? value : null,
        sslCertificatePath: key == 'sslCertificatePath' ? value : null,
        sslPrivateKeyPath: key == 'sslPrivateKeyPath' ? value : null,
        enableCompression: key == 'enableCompression' ? value : null,
        enableEncryption: key == 'enableEncryption' ? value : null,
        encryptionKey: key == 'encryptionKey' ? value : null,
      );
      _hasChanges = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: Text(
          l10n.ftpSettings,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 0,
        centerTitle: true,
        actions: [
          if (_hasChanges)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _saveSettings,
                icon: _isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save, size: 18),
                label: Text(_isLoading ? l10n.processing : l10n.save),
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading && !_hasChanges
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.loadingSettings,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(l10n),
                  const SizedBox(height: 24),
                  _buildQuickSettingsSection(),
                  const SizedBox(height: 24),
                  _buildServerConfigurationSection(),
                  const SizedBox(height: 24),
                  _buildSecuritySection(),
                  const SizedBox(height: 24),
                  _buildLoggingSection(),
                  const SizedBox(height: 24),
                  _buildAdvancedSection(),
                  const SizedBox(height: 32),
                  _buildActionButtons(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderCard(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.settings_ethernet,
            color: Theme.of(context).colorScheme.primary,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.ftpServerSettings,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.configureServerPreferences,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSettingsSection() {
    return _buildSectionCard(
      title: 'Quick Settings',
      icon: Icons.tune_outlined,
      children: [
        _buildSimpleSwitchTile(
          title: 'Enable Authentication',
          subtitle: 'Require username and password',
          value: _settings.enableAuthentication,
          onChanged: (value) => _updateSetting('enableAuthentication', value),
        ),
        const SizedBox(height: 16),
        _buildSimpleSwitchTile(
          title: 'File Filtering',
          subtitle: 'Hide system files',
          value: _settings.enableFileFiltering,
          onChanged: (value) => _updateSetting('enableFileFiltering', value),
        ),
      ],
    );
  }

  Widget _buildSimpleSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _buildServerConfigurationSection() {
    return _buildSectionCard(
      title: 'Server Configuration',
      icon: Icons.settings_ethernet_outlined,
      children: [
        _buildTextField(
          label: 'Port',
          value: _settings.port.toString(),
          onChanged: (value) {
            final port = int.tryParse(value);
            if (port != null && port >= 1 && port <= 65535) {
              _updateSetting('port', port);
            }
          },
          description: 'FTP server port',
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'Root Path',
          value: _settings.rootPath,
          onChanged: (value) => _updateSetting('rootPath', value),
          description: 'FTP root directory path',
        ),
        const SizedBox(height: 16),
        _buildNumberField(
          label: 'Max Connections',
          value: _settings.maxConnections,
          onChanged: (value) => _updateSetting('maxConnections', value),
          min: 1,
          max: 100,
          description: 'Maximum concurrent connections',
        ),
      ],
    );
  }

  Widget _buildSecuritySection() {
    return _buildSectionCard(
      title: 'Security Settings',
      icon: Icons.security_outlined,
      children: [
        _buildSimpleSwitchTile(
          title: 'Brute Force Protection',
          subtitle: 'Block IPs after failed attempts',
          value: _settings.enableBruteForceProtection,
          onChanged: (value) =>
              _updateSetting('enableBruteForceProtection', value),
        ),
        const SizedBox(height: 16),
        _buildSimpleSwitchTile(
          title: 'Allow Anonymous Access',
          subtitle: 'Allow access without authentication',
          value: _settings.allowAnonymousAccess,
          onChanged: (value) => _updateSetting('allowAnonymousAccess', value),
        ),
      ],
    );
  }

  Widget _buildLoggingSection() {
    return _buildSectionCard(
      title: 'Logging Settings',
      icon: Icons.article_outlined,
      children: [
        _buildSimpleSwitchTile(
          title: 'Enable Logging',
          subtitle: 'Log server activities',
          value: _settings.enableLogging,
          onChanged: (value) => _updateSetting('enableLogging', value),
        ),
      ],
    );
  }

  Widget _buildAdvancedSection() {
    return _buildSectionCard(
      title: 'Advanced Settings',
      icon: Icons.tune_outlined,
      children: [
        _buildSimpleSwitchTile(
          title: 'Enable SSL/TLS',
          subtitle: 'Secure FTP connections',
          value: _settings.enableSSL,
          onChanged: (value) => _updateSetting('enableSSL', value),
        ),
        const SizedBox(height: 16),
        _buildSimpleSwitchTile(
          title: 'Enable Compression',
          subtitle: 'Compress data during transfer',
          value: _settings.enableCompression,
          onChanged: (value) => _updateSetting('enableCompression', value),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _isLoading ? null : _resetToDefaults,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(AppLocalizations.of(context)!.reset),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: FilledButton(
            onPressed: _isLoading ? null : _saveSettings,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(AppLocalizations.of(context)!.saveSettings),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
    String? description,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: TextEditingController(text: value),
          onChanged: onChanged,
          obscureText: obscureText,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withOpacity(0.3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
    String? description,
    int? min,
    int? max,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: 4),
          Text(
            description,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: TextEditingController(text: value.toString()),
          onChanged: (text) {
            final newValue = int.tryParse(text);
            if (newValue != null) {
              if (min != null && newValue < min) return;
              if (max != null && newValue > max) return;
              onChanged(newValue);
            }
          },
          keyboardType: TextInputType.number,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withOpacity(0.3),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: SizedBox(
                width: 60,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (min != null)
                      GestureDetector(
                        onTap: value > min ? () => onChanged(value - 1) : null,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: value > min
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.1)
                                : Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.remove,
                            size: 16,
                            color: value > min
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (min != null && max != null) const SizedBox(width: 4),
                    if (max != null)
                      GestureDetector(
                        onTap: value < max ? () => onChanged(value + 1) : null,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: value < max
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.1)
                                : Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.add,
                            size: 16,
                            color: value < max
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _resetToDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.resetToDefaults),
        content: const Text(
          'Are you sure you want to reset all settings to their default values? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.reset),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _settings = FtpSettingsModel();
        _hasChanges = true;
      });
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }
}
