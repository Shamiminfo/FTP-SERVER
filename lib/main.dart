import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/language_provider.dart';
import 'core/providers/server_provider.dart';
import 'core/services/user_management_service.dart';
import 'core/services/authentication_service.dart';
import 'features/user_management/services/custom_role_service_sqlite.dart';
import 'core/services/background_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/ftp_settings_service.dart';
import 'core/services/ftp_service.dart';
import 'core/bloc/blocs/user_bloc.dart';
import 'core/bloc/blocs/server_bloc.dart';
import 'core/bloc/blocs/settings_bloc.dart';
import 'core/viewmodels/user_management_viewmodel.dart';
import 'core/viewmodels/server_viewmodel.dart';
import 'core/viewmodels/settings_viewmodel.dart';
import 'features/home/home_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/settings/screens/ftp_settings_screen.dart';
import 'features/user_management/screens/main/user_management_home_screen.dart';
import 'features/user_management/screens/users/add_user_screen.dart';
import 'features/user_management/screens/users/edit_user_screen.dart';
import 'features/user_management/screens/setup/initial_admin_setup_screen.dart';
import 'features/user_management/screens/roles/create_role_screen.dart';
import 'features/user_management/screens/roles/edit_role_screen.dart';
import 'features/user_management/models/custom_role_model.dart';
import 'features/activity_log/screens/activity_log_screen.dart';
import 'core/models/user_model.dart';
import 'generated/l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  await _initializeServices();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style — transparent so themes control it
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        // Legacy Provider support (keeping for compatibility)
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ServerProvider()),

        // BLoC Providers
        BlocProvider<UserBloc>(
          create: (context) => UserBloc(UserManagementService()),
        ),
        BlocProvider<ServerBloc>(
          create: (context) => ServerBloc(FtpService(), FtpSettingsService()),
        ),
        BlocProvider<SettingsBloc>(
          create: (context) => SettingsBloc(
            context.read<ThemeProvider>(),
            context.read<LanguageProvider>(),
            FtpSettingsService(),
          ),
        ),

        // ViewModel Providers
        ChangeNotifierProvider<UserManagementViewModel>(
          create: (context) =>
              UserManagementViewModel(context.read<UserBloc>()),
        ),
        ChangeNotifierProvider<ServerViewModel>(
          create: (context) => ServerViewModel(context.read<ServerBloc>()),
        ),
        ChangeNotifierProvider<SettingsViewModel>(
          create: (context) => SettingsViewModel(context.read<SettingsBloc>()),
        ),
      ],
      child: const LocalFtpServerApp(),
    ),
  );
}

/// Initialize all services
Future<void> _initializeServices() async {
  try {
    print('🚀 Initializing services...');

    // Initialize User Management Service
    await UserManagementService().initialize();
    print('✅ User Management Service initialized');

    // Initialize Authentication Service
    await AuthenticationService().initialize();
    print('✅ Authentication Service initialized');

    // Initialize Custom Role Service (SQLite) - singleton instance
    final roleService = CustomRoleServiceSQLite();
    await roleService.initialize();
    print('✅ Custom Role Service (SQLite) initialized');

    // Initialize Background Service
    await BackgroundService().initialize();
    print('✅ Background Service initialized');

    // Initialize Notification Service
    await NotificationService().initialize();
    print('✅ Notification Service initialized');

    // Initialize FTP Settings Service
    await FtpSettingsService().initialize();
    print('✅ FTP Settings Service initialized');

    print('🎉 All services initialized successfully!');
  } catch (e) {
    print('❌ Error initializing services: $e');
  }
}

class LocalFtpServerApp extends StatefulWidget {
  const LocalFtpServerApp({super.key});

  @override
  State<LocalFtpServerApp> createState() => _LocalFtpServerAppState();
}

class _LocalFtpServerAppState extends State<LocalFtpServerApp> {
  late bool _needsAdminSetup;

  @override
  void initState() {
    super.initState();
    _needsAdminSetup = UserManagementService().needsInitialAdminSetup;
  }

  void _completeAdminSetup() {
    setState(() {
      _needsAdminSetup = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ThemeProvider, LanguageProvider>(
      builder: (context, themeProvider, languageProvider, child) {
        return MaterialApp(
          key: ValueKey(languageProvider.locale.languageCode),
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,

          // Theme configuration
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,

          // Localization configuration
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: languageProvider.locale,

          // Home screen (enforce first-run administrator setup if no users exist)
          home: _needsAdminSetup
              ? InitialAdminSetupScreen(onSetupComplete: _completeAdminSetup)
              : const HomeScreen(),

          // Route generation
          onGenerateRoute: _generateRoute,

          // Error handling
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(
                  MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
                ),
              ),
              child: child!,
            );
          },
        );
      },
    );
  }

  Route<dynamic>? _generateRoute(RouteSettings settings) {
    if (_needsAdminSetup) {
      return MaterialPageRoute(
        builder: (context) =>
            InitialAdminSetupScreen(onSetupComplete: _completeAdminSetup),
      );
    }
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (context) => const HomeScreen());
      case '/settings':
        return MaterialPageRoute(builder: (context) => const SettingsScreen());
      case '/ftp-settings':
        return MaterialPageRoute(
          builder: (context) => const FtpSettingsScreen(),
        );
      case '/users':
        return MaterialPageRoute(
          builder: (context) => const UserManagementHomeScreen(),
        );
      case '/add-user':
        return MaterialPageRoute(builder: (context) => const AddUserScreen());
      case '/edit-user':
        final user = settings.arguments as UserModel;
        return MaterialPageRoute(
          builder: (context) => EditUserScreen(user: user),
        );
      case '/create-role':
        return MaterialPageRoute(
          builder: (context) => const CreateRoleScreen(),
        );
      case '/edit-role':
        final role = settings.arguments as CustomRole;
        return MaterialPageRoute(
          builder: (context) => EditRoleScreen(role: role),
        );
      case '/logs':
        return MaterialPageRoute(
          builder: (context) => const ActivityLogScreen(),
        );
      default:
        return MaterialPageRoute(builder: (context) => const HomeScreen());
    }
  }
}
