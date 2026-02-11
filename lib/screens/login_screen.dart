import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_sizes.dart';
import '../config/app_colors.dart';
import '../services/firebase_service.dart';
import '../widgets/primary_button.dart';
import 'register_screen.dart';
import 'home_screen.dart';
import 'admin_dashboard_screen.dart';
import 'driver_dashboard_screen.dart';

// TODO: Ensure the user’s image files are copied into assets/images/... with the correct filenames.

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static const routeName = '/login';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSubmitting = false;
  String _selectedRole = 'citizen';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    // Check if Firebase is configured
    if (!FirebaseService.isInitialized) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Firebase Not Configured'),
          content: const SingleChildScrollView(
            child: Text(
              'Firebase is not set up. The app is running in demo mode.\n\n'
              'To enable authentication:\n'
              '1. Install FlutterFire CLI: dart pub global activate flutterfire_cli\n'
              '2. Run: flutterfire configure\n'
              '3. Select your Firebase project\n'
              '4. Restart the app\n\n'
              'For demo purposes, you can continue to explore the UI.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await FirebaseService.instance.signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (!mounted) return;

      // After sign-in, verify the Firestore role matches the selected role.
      final actualRole = await FirebaseService.instance.getUserRole();
      if (actualRole == null || actualRole != _selectedRole) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              actualRole == null
                  ? 'This account does not have a role assigned yet. Please contact support.'
                  : 'This account is registered as "$actualRole" and cannot be used for "${_selectedRole.toUpperCase()}" login.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            duration: const Duration(seconds: 5),
          ),
        );
        return;
      }

      // Navigate based on role; RouterGate will also enforce this on app start.
      switch (actualRole) {
        case 'admin':
          Navigator.of(context).pushNamedAndRemoveUntil(
            AdminDashboardScreen.routeName,
            (route) => false,
          );
          break;
        case 'driver':
          Navigator.of(context).pushNamedAndRemoveUntil(
            DriverDashboardScreen.routeName,
            (route) => false,
          );
          break;
        case 'citizen':
        default:
          Navigator.of(context).pushNamedAndRemoveUntil(
            HomeScreen.routeName,
            (route) => false,
          );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final heroHeight = media.size.height * 0.3;

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/backgrounds/bg2.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.white.withOpacity(0.92),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: SizedBox(
                      height: heroHeight,
                      child: Image.asset(
                        'assets/images/landing/SignIn.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome back',
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Sign in with your registered email to continue keeping the city clean.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Choose how you want to sign in',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final entry in const [
                                  ('citizen', Icons.person_outline, 'Citizen Login'),
                                  ('admin', Icons.admin_panel_settings_outlined, 'Admin Login'),
                                  ('driver', Icons.local_shipping_outlined, 'Driver Login'),
                                ])
                                  ChoiceChip(
                                    label: Text(entry.$3),
                                    avatar: Icon(
                                      entry.$2,
                                      size: 18,
                                      color: _selectedRole == entry.$1
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                    selected: _selectedRole == entry.$1,
                                    onSelected: (selected) {
                                      if (!selected) return;
                                      setState(() => _selectedRole = entry.$1);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Enter your email';
                                }
                                if (!value.contains('@')) {
                                  return 'Enter a valid email';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _passwordController,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                              ),
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            PrimaryButton(
                              label: 'Sign in',
                              icon: Icons.login_rounded,
                              isLoading: _isSubmitting,
                              onPressed: _handleLogin,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  Navigator.of(context).pushNamed(RegisterScreen.routeName);
                                },
                                child: const Text("Don't have an account? Register"),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Text(
                      // TODO(auth): Add SHA fingerprints in Firebase console for Android builds.
                      'Need access? Contact municipal admin to issue credentials.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
