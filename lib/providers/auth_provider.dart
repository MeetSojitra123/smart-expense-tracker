// lib/providers/auth_provider.dart
// Riverpod providers for Firebase Authentication state

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/database_service.dart';

/// Provides the AuthService instance
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// Provides the FirestoreService instance
final firestoreServiceProvider =
    Provider<FirestoreService>((ref) => FirestoreService());

/// Stream of auth state — updates UI reactively when user logs in/out
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.read(authServiceProvider).authStateChanges;
});

/// Current user UID (null if not logged in)
final currentUserIdProvider = Provider<String?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(data: (user) => user?.uid);
});

/// Auth actions notifier — handles login/signup/logout logic
class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthNotifier(this._authService, this._firestoreService)
      : super(const AsyncValue.data(null));

  /// Sign up new user with email
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _authService.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      state = const AsyncValue.data(null);
    } on FirebaseAuthException catch (e) {
      state = AsyncValue.error(
        AuthService.getErrorMessage(e),
        StackTrace.current,
      );
    }
  }

  /// Sign in existing user
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final credential = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      // Trigger sync after login
      if (credential.user != null) {
        _firestoreService.listenAndAutoSync(credential.user!.uid);
        await _firestoreService.fetchAndMergeExpenses(credential.user!.uid);
      }
      state = const AsyncValue.data(null);
    } on FirebaseAuthException catch (e) {
      state = AsyncValue.error(
        AuthService.getErrorMessage(e),
        StackTrace.current,
      );
    }
  }

  /// Google Sign-In
  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential?.user != null) {
        _firestoreService.listenAndAutoSync(credential!.user!.uid);
        await _firestoreService.fetchAndMergeExpenses(credential.user!.uid);
      }
      state = const AsyncValue.data(null);
    } on FirebaseAuthException catch (e) {
      state = AsyncValue.error(
        AuthService.getErrorMessage(e),
        StackTrace.current,
      );
    } catch (e) {
      state = AsyncValue.error(e.toString(), StackTrace.current);
    }
  }

  /// Sign out and clear local user data
  Future<void> signOut(String userId) async {
    await DatabaseService.clearUserData(userId);
    await _authService.signOut();
    state = const AsyncValue.data(null);
  }
}

/// Provider for the auth notifier
final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<void>>((ref) {
  return AuthNotifier(
    ref.read(authServiceProvider),
    ref.read(firestoreServiceProvider),
  );
});
