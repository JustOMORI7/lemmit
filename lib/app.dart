import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/storage/preferences_store.dart';
import 'core/storage/secure_token_store.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/lemmy_repository.dart';
import 'features/onboarding/instance_setup_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/connectivity_controller.dart';
import 'features/shell/lemmit_app_bar.dart';
import 'features/shell/session_controller.dart';

class LemmitApp extends StatelessWidget {
  const LemmitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>(
          create: (_) => ApiClient(),
          dispose: (_, client) => client.close(),
        ),
        Provider<LemmyRepository>(
          create: (context) => LemmyRepository(context.read<ApiClient>()),
        ),
        Provider<PreferencesStore>(create: (_) => PreferencesStore()),
        Provider<SecureTokenStore>(create: (_) => const SecureTokenStore()),
        ChangeNotifierProvider<SessionController>(
          create: (context) {
            final controller = SessionController(
              repository: context.read<LemmyRepository>(),
              apiClient: context.read<ApiClient>(),
              preferences: context.read<PreferencesStore>(),
              tokenStore: context.read<SecureTokenStore>(),
            );
            controller.bootstrap();
            return controller;
          },
        ),
        ChangeNotifierProvider<ConnectivityController>(
          create: (_) => ConnectivityController(),
        ),
      ],
      child: MaterialApp(
        title: 'lemmit',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    if (session.isInitializing) {
      return const _SplashScreen();
    }
    if (!session.onboardingComplete || session.instanceUrl == null) {
      return const InstanceSetupScreen();
    }
    return const AppShell();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LemmitWordmark(fontSize: 34),
              SizedBox(height: 26),
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
