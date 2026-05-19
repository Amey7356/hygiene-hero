import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'config/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/login_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/citizen_shell_screen.dart';
import 'screens/driver_dashboard_screen.dart';
import 'screens/map_screen.dart';
import 'screens/register_screen.dart';
import 'screens/report_garbage_screen.dart';
import 'screens/special_pickup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/track_requests_screen.dart';
import 'screens/contact_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/terms_screen.dart';
import 'services/firebase_service.dart';

class HygieneHeroApp extends StatelessWidget {
  const HygieneHeroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        StreamProvider<User?>.value(
          value: FirebaseService.instance.authStateChanges(),
          initialData: FirebaseService.instance.currentUser,
          catchError: (_, error) {
            debugPrint('Auth stream error: $error');
            return null;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Hygiene Hero',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
        ],
        home: const _AppLoader(),
        routes: {
          LandingScreen.routeName: (_) => const LandingScreen(),
          LoginScreen.routeName: (_) => const LoginScreen(),
          RegisterScreen.routeName: (_) => const RegisterScreen(),
          HomeScreen.routeName: (_) => const HomeScreen(),
          CitizenShellScreen.routeName: (_) => const CitizenShellScreen(),
          AdminDashboardScreen.routeName: (_) => const AdminDashboardScreen(),
          DriverDashboardScreen.routeName: (_) => const DriverDashboardScreen(),
          MapScreen.routeName: (_) => const MapScreen(),
          ReportGarbageScreen.routeName: (_) => const ReportGarbageScreen(),
          SpecialPickupScreen.routeName: (_) => const SpecialPickupScreen(),
          TrackRequestsScreen.routeName: (_) => const TrackRequestsScreen(),
          ContactScreen.routeName: (_) => const ContactScreen(),
          PrivacyPolicyScreen.routeName: (_) => const PrivacyPolicyScreen(),
          TermsScreen.routeName: (_) => const TermsScreen(),
        },
      ),
    );
  }
}

class _RouterGate extends StatelessWidget {
  const _RouterGate();

  @override
  Widget build(BuildContext context) {
    // StreamProvider will provide User? directly, or null if not available
    final user = context.watch<User?>();

    // If user is null, show landing screen (first-time users)
    if (user == null) {
      return const LandingScreen();
    }

    // If user exists, fetch role and route accordingly (with timeout so we never stick on loading)
    return FutureBuilder<String?>(
      future: FirebaseService.instance.getUserRole().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('getUserRole timed out; routing as citizen.');
          return null;
        },
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading your dashboard...'),
                ],
              ),
            ),
          );
        }

        final role = snapshot.hasError ? null : snapshot.data;

        if (role == 'admin') {
          return const AdminDashboardScreen();
        }

        if (role == 'driver') {
          return const _DriverDashboardGate();
        }

        if (role == 'citizen' || role == null) {
          return const CitizenShellScreen();
        }

        // Invalid role - show error with sign-out
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Unable to determine access role for this account.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      FirebaseService.instance.clearCachedRole();
                      await FirebaseAuth.instance.signOut();
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppLoader extends StatefulWidget {
  const _AppLoader();

  @override
  State<_AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<_AppLoader> {
  bool _showApp = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _showApp = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_showApp) return const SplashScreen();
    return const _RouterGate();
  }
}

class _DriverDashboardGate extends StatelessWidget {
  const _DriverDashboardGate();

  @override
  Widget build(BuildContext context) {
    return const DriverDashboardScreen();
  }
}
