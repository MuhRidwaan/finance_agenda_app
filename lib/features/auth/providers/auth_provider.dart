import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/services/local_cache_service.dart';
import '../../agendas/providers/agenda_provider.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../savings/providers/saving_provider.dart';
import '../../transactions/data/category_repository.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../data/auth_repository.dart';
import 'user_provider.dart';

// ---------------------------------------------------------------------------
// Auth State
// ---------------------------------------------------------------------------

/// Represents the current authentication state of the app.
sealed class AuthState {
  const AuthState();
}

/// Initial / idle state — no action in progress.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// A login or register request is in flight.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Authentication succeeded. [token] is the stored JWT.
class AuthSuccess extends AuthState {
  const AuthSuccess({required this.token});
  final String token;
}

/// Authentication failed. [message] is a user-facing error string.
class AuthError extends AuthState {
  const AuthError({required this.message});
  final String message;
}

// ---------------------------------------------------------------------------
// AuthNotifier
// ---------------------------------------------------------------------------

/// Manages login / register flows and persists the JWT token securely.
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required this.repository,
    required this.storage,
    required this.ref,
  }) : super(const AuthInitial());

  final AuthRepository repository;
  final FlutterSecureStorage storage;
  final Ref ref;

  // ── Login ────────────────────────────────────────────────────────────────

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = const AuthLoading();
    try {
      final result = await repository.login(email: email, password: password);
      // Persist token securely.
      await storage.write(key: kTokenKey, value: result.token);
      
      // Invalidate & refresh cached user profile and all feature data
      _refreshAllUserData();

      state = AuthSuccess(token: result.token);
    } on DioException catch (e) {
      state = AuthError(message: _parseDioError(e));
    } catch (e) {
      state = AuthError(message: 'Error: ${e.toString()}');
    }
  }

  // ── Register ─────────────────────────────────────────────────────────────

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AuthLoading();
    try {
      await repository.register(name: name, email: email, password: password);
      // After successful registration, automatically log the user in.
      await login(email: email, password: password);
    } on DioException catch (e) {
      state = AuthError(message: _parseDioError(e));
    } catch (e) {
      state = AuthError(message: 'Error: ${e.toString()}');
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await storage.delete(key: kTokenKey);
    // Clear all local disk cache on logout
    await ref.read(localCacheServiceProvider).clearAllCache();
    // Invalidate cached user profile & clear all data in providers
    _refreshAllUserData();
    state = const AuthInitial();
  }

  void _refreshAllUserData() {
    ref.invalidate(userInfoProvider);
    ref.invalidate(categoriesProvider);
    ref.read(transactionNotifierProvider.notifier).fetchTransactions();
    ref.read(agendaNotifierProvider.notifier).fetchAgendas();
    ref.read(savingNotifierProvider.notifier).fetchGoals();
    ref.read(notificationNotifierProvider.notifier).fetchNotifications();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// Extracts a user-friendly message from a DioException.
  String _parseDioError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final meta = data['meta'];
      if (meta is Map<String, dynamic> && meta['message'] != null) {
        return meta['message'] as String;
      }
    }
    switch (e.response?.statusCode) {
      case 400:
        return 'Data tidak valid. Periksa kembali isian Anda.';
      case 401:
        return 'Email atau kata sandi salah.';
      case 409:
        return 'Email sudah terdaftar.';
      default:
        return 'Gagal terhubung ke server.';
    }
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    repository: ref.watch(authRepositoryProvider),
    storage: ref.watch(secureStorageProvider),
    ref: ref,
  );
});

/// Async provider that checks whether a valid token exists in secure storage.
/// Used by the router to decide the initial route on app launch.
final authTokenProvider = FutureProvider<String?>((ref) async {
  final storage = ref.watch(secureStorageProvider);
  return storage.safeRead(key: kTokenKey);
});
