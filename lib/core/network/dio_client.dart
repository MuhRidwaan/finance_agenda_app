import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

/// Base URL dibaca dari file .env (fallback ke production Vercel URL).
String get kBaseUrl =>
    dotenv.env['BASE_URL'] ?? 'https://keuangan-go-api.vercel.app';

/// Key used to store/retrieve the JWT token in FlutterSecureStorage.
const String kTokenKey = 'auth_token';

/// Paths that do NOT require an Authorization header.
const List<String> _publicPaths = [
  '/api/login',
  '/api/register',
  '/api/forgot-password',
  '/api/reset-password',
];

// ---------------------------------------------------------------------------
// Secure Storage Provider
// ---------------------------------------------------------------------------

/// Provides a singleton FlutterSecureStorage instance across the app.
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

// ---------------------------------------------------------------------------
// Dio Provider
// ---------------------------------------------------------------------------

/// Provides a configured Dio instance with the auth interceptor attached.
final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(secureStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: kBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(AuthInterceptor(storage: storage, dio: dio));

  return dio;
});

// ---------------------------------------------------------------------------
// Auth Interceptor
// ---------------------------------------------------------------------------

/// Intercepts every request to inject the Bearer token, and handles 401s
/// by clearing the stored token so the router can redirect to /login.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.dio});

  final FlutterSecureStorage storage;
  final Dio dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip auth header for public endpoints.
    final isPublic = _publicPaths.any((p) => options.path.endsWith(p));
    if (!isPublic) {
      final token = await storage.read(key: kTokenKey);
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // On 401 Unauthorized: clear the stored token so the router redirects
    // the user back to the login screen on the next navigation event.
    if (err.response?.statusCode == 401) {
      await storage.delete(key: kTokenKey);
    }
    handler.next(err);
  }
}
