import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/providers/theme_provider.dart';
import '../../core/providers/language_provider.dart';
import '../../generated/l10n/app_localizations.dart';
import '../../shared/widgets/app_bottom_nav_bar.dart';

class SettingsScreen extends StatefulWidget {
  final bool isEmbedded;
  const SettingsScreen({super.key, this.isEmbedded = false});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        automaticallyImplyLeading: !widget.isEmbedded,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Appearance ─────────────────────────────────────
            _buildSectionLabel(context, 'Appearance'),
            const SizedBox(height: 8),
            _buildCard(context, [
              _buildThemeTile(context, theme, l10n),
              _buildDivider(theme),
              _buildLanguageTile(context, theme, l10n),
            ]),

            const SizedBox(height: 24),

            // ── Server Configuration ────────────────────────────
            _buildSectionLabel(context, l10n.ftpSettings),
            const SizedBox(height: 8),
            _buildCard(context, [_buildFtpSettingsTile(context, theme, l10n)]),

            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: widget.isEmbedded
          ? null
          : const AppBottomNavBar(
              currentIndex: 3,
              enableDefaultNavigation: true,
            ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, List<Widget> children) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _buildDivider(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 1, color: theme.colorScheme.outlineVariant),
    );
  }

  Widget _buildThemeTile(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.palette_outlined,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          title: Text(
            l10n.theme,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            _getThemeModeName(themeProvider.themeMode, l10n),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 20,
          ),
          onTap: () => _showThemeModal(context, themeProvider, l10n),
        );
      },
    );
  }

  Widget _buildLanguageTile(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.language_outlined,
              color: theme.colorScheme.secondary,
              size: 20,
            ),
          ),
          title: Text(
            l10n.language,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            languageProvider.languageName,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 20,
          ),
          onTap: () => _showLanguageModal(context, languageProvider, l10n),
        );
      },
    );
  }

  Widget _buildFtpSettingsTile(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: theme.colorScheme.tertiary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          Icons.settings_ethernet_outlined,
          color: theme.colorScheme.tertiary,
          size: 20,
        ),
      ),
      title: Text(
        l10n.ftpSettings,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        '${l10n.port}: 2121 · ${l10n.username}: ftpuser',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onTap: () => Navigator.pushNamed(context, '/ftp-settings'),
    );
  }

  // ── Bottom Sheet Modals ──────────────────────────────────────

  void _showThemeModal(
    BuildContext context,
    ThemeProvider themeProvider,
    AppLocalizations l10n,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => _BottomSheetContainer(
        title: l10n.selectTheme,
        child: _buildThemeModalOptions(context, themeProvider, l10n),
      ),
    );
  }

  Widget _buildThemeModalOptions(
    BuildContext context,
    ThemeProvider themeProvider,
    AppLocalizations l10n,
  ) {
    final themes = [
      {
        'mode': ThemeMode.light,
        'name': l10n.lightMode,
        'icon': Icons.light_mode_outlined,
        'description': l10n.cleanAndBrightInterface,
      },
      {
        'mode': ThemeMode.dark,
        'name': l10n.darkMode,
        'icon': Icons.dark_mode_outlined,
        'description': l10n.easyOnTheEyes,
      },
      {
        'mode': ThemeMode.system,
        'name': l10n.systemDefault,
        'icon': Icons.settings_suggest_outlined,
        'description': l10n.followsDeviceSetting,
      },
    ];

    return Column(
      children: themes.map((theme) {
        final isSelected = themeProvider.themeMode == theme['mode'];
        return _SelectionTile(
          icon: theme['icon'] as IconData,
          title: theme['name'] as String,
          subtitle: theme['description'] as String,
          isSelected: isSelected,
          onTap: () {
            themeProvider.setThemeMode(theme['mode'] as ThemeMode);
            Navigator.pop(context);
          },
        );
      }).toList(),
    );
  }

  void _showLanguageModal(
    BuildContext context,
    LanguageProvider languageProvider,
    AppLocalizations l10n,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) => _BottomSheetContainer(
        title: l10n.selectLanguage,
        child: _buildLanguageModalOptions(context, languageProvider, l10n),
      ),
    );
  }

  Widget _buildLanguageModalOptions(
    BuildContext context,
    LanguageProvider languageProvider,
    AppLocalizations l10n,
  ) {
    final languages = [
      {
        'code': 'en',
        'name': 'English',
        'nativeName': 'English',
        'flag': '🇺🇸',
        'description': l10n.globalLanguage,
      },
      {
        'code': 'bn',
        'name': 'Bengali',
        'nativeName': 'বাংলা',
        'flag': '🇧🇩',
        'description': l10n.nativeLanguage,
      },
    ];

    return Column(
      children: languages.map((language) {
        final isSelected =
            languageProvider.locale.languageCode == language['code'];
        return _SelectionTile(
          leading: Text(
            language['flag'] as String,
            style: const TextStyle(fontSize: 22),
          ),
          title: language['nativeName'] as String,
          subtitle: language['description'] as String,
          isSelected: isSelected,
          onTap: () {
            languageProvider.setLanguage(language['code'] as String);
            Navigator.pop(context);
          },
        );
      }).toList(),
    );
  }

  String _getThemeModeName(ThemeMode mode, AppLocalizations l10n) {
    switch (mode) {
      case ThemeMode.light:
        return l10n.lightMode;
      case ThemeMode.dark:
        return l10n.darkMode;
      case ThemeMode.system:
        return l10n.systemDefault;
    }
  }
}

// ── Shared Widgets ───────────────────────────────────────────────

class _BottomSheetContainer extends StatelessWidget {
  final String title;
  final Widget child;

  const _BottomSheetContainer({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                child,
              ],
            ),
          ),
          // Safe area padding
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

class _SelectionTile extends StatelessWidget {
  final IconData? icon;
  final Widget? leading;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionTile({
    this.icon,
    this.leading,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected
            ? primary.withValues(alpha: 0.06)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isSelected
                ? primary.withValues(alpha: 0.3)
                : Colors.transparent,
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          leading:
              leading ??
              Icon(
                icon,
                color: isSelected
                    ? primary
                    : theme.colorScheme.onSurfaceVariant,
                size: 22,
              ),
          title: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? primary : theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: isSelected
              ? Icon(Icons.check_circle_rounded, color: primary, size: 20)
              : null,
          onTap: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
