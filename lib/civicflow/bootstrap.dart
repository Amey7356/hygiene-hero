import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../l10n/app_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'civic_service.dart';
import 'models.dart';
import 'latlng_adapter.dart';
import 'screens.dart';
import 'theme.dart';
import 'theme_controller.dart';
import 'splash_screen.dart';
import 'onboarding_screen.dart';

Future<void> launchCivicFlowApp() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SharedPreferences
  final prefs = await SharedPreferences.getInstance();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(LatLngAdapter());
  Hive.registerAdapter(CivicUserAdapter());
  Hive.registerAdapter(CivicReportAdapter());
  Hive.registerAdapter(CivicNotificationAdapter());

  await Hive.openBox('offline_queue');
  await Hive.openBox('task_cache');
  await Hive.openBox('pending_operations');

  await CivicService.instance.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeController(prefs)),
      ],
      child: const CivicFlowApp(),
    ),
  );
}

class CivicFlowApp extends StatelessWidget {
  const CivicFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();

    return MaterialApp(
      title: 'CivicFlow Clean',
      debugShowCheckedModeBanner: false,
      theme: buildCivicTheme(isDark: false),
      darkTheme: buildCivicTheme(isDark: true),
      themeMode: themeController.themeMode,
      locale: const Locale('en'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
      home: const SplashScreen(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, prefsSnapshot) {
        if (!prefsSnapshot.hasData)
          return const LoadingScreen(label: 'Initializing...');

        final prefs = prefsSnapshot.data!;
        final onboardingComplete =
            prefs.getBool('onboarding_complete') ?? false;

        return StreamBuilder<User?>(
          stream: CivicService.instance.authStateChanges(),
          builder: (context, snapshot) {
            final user = snapshot.data;
            if (user == null) {
              return onboardingComplete
                  ? const WelcomeScreen()
                  : const OnboardingScreen();
            }

            return FutureBuilder<CivicUser?>(
              future: CivicService.instance.currentProfile(),
              builder: (context, profileSnapshot) {
                if (profileSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const LoadingScreen(label: 'Loading your workspace');
                }
                final profile = profileSnapshot.data;
                if (profile == null) {
                  return onboardingComplete
                      ? const WelcomeScreen()
                      : const OnboardingScreen();
                }
                return switch (profile.role) {
                  CivicRoles.admin => const AdminHomeScreen(),
                  CivicRoles.driver => const DriverHomeScreen(),
                  _ => const CitizenHomeScreen(),
                };
              },
            );
          },
        );
      },
    );
  }
}
