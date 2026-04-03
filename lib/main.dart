// lib/main.dart
// FinTrack — Smart Expense & Budget Tracker
// Entry point: initializes Firebase, Hive, Notifications, and starts the app

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'utils/theme.dart';

Future<void> main() async {
  // Ensure Flutter binding is ready before calling platform channels
  WidgetsFlutterBinding.ensureInitialized();

  // Lock app to portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize Hive (local offline database)
  await DatabaseService.initialize();

  // Initialize Firebase
  // ⚠️ If Firebase is not configured, the app will run in offline-only mode
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Firebase not configured — offline mode only
    debugPrint('Firebase not initialized — running offline: $e');
  }

  // Initialize local notifications
  await NotificationService.instance.initialize();

  // Request notification permission (Android 13+)
  await NotificationService.instance.requestPermission();

  runApp(
    // ProviderScope is required for Riverpod to work
    const ProviderScope(
      child: FinTrackApp(),
    ),
  );
}

class FinTrackApp extends ConsumerWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch dark mode state from Hive-persisted provider
    final isDark = ref.watch(themeProvider);

    return MaterialApp(
      title: 'FinTrack — Smart Expense Tracker',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const _AuthGate(),
    );
  }
}

/// Routes to Login or Dashboard based on Firebase auth state
class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      // Loading state — show a branded splash screen
      loading: () => const _SplashScreen(),

      // Error state — show login screen as fallback
      error: (_, __) => const LoginScreen(),

      // Data state — route based on user presence
      data: (user) {
        if (user == null) {
          // Not logged in → Login screen
          return const LoginScreen();
        } else {
          // Logged in → start auto-sync and go to dashboard
          // Auto-sync happens inside auth notifier, but we also start it here
          // for the case when the app restarts while user is still logged in
          final firestoreService = ref.read(firestoreServiceProvider);
          firestoreService.listenAndAutoSync(user.uid);
          return const DashboardScreen();
        }
      },
    );
  }
}

/// Branded splash screen shown while checking auth state
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6C5CE7).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'FinTrack',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6C5CE7),
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Smart Expense & Budget Tracker',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
              color: Color(0xFF6C5CE7),
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}
