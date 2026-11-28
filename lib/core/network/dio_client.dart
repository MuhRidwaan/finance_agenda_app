import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/local_cache_service.dart';

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

// Production Server Vercel URL (di-comment untuk debugging local):
// const String kProductionUrl = 'https://keuangan-go-api.vercel.app';

/// Base URL dibaca dari file .env (fallback pintar 10.0.2.2:8080 untuk Android Emulator).
String get kBaseUrl {
  final envUrl = dotenv.env['BASE_URL'];
  if (envUrl != null && envUrl.isNotEmpty) {
    return envUrl;
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://127.0.0.1:8080';
}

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
// Secure Storage Provider & Helper
// ---------------------------------------------------------------------------

/// Safe extension for FlutterSecureStorage to handle decryption/Keystore errors gracefully.
extension SafeFlutterSecureStorage on FlutterSecureStorage {
  Future<String?> safeRead({required String key}) async {
    try {
      return await read(key: key);
    } catch (_) {
      try {
        await delete(key: key);
      } catch (_) {}
      return null;
    }
  }
}

/// Provides a singleton FlutterSecureStorage instance across the app.
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

// ---------------------------------------------------------------------------
// Dio Provider
// ---------------------------------------------------------------------------

/// Provides a configured Dio instance with the auth interceptor and offline cache attached.
final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final cacheService = ref.watch(localCacheServiceProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: kBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(AuthInterceptor(storage: storage, dio: dio));
  dio.interceptors.add(OfflineCacheInterceptor(cacheService: cacheService));
  dio.interceptors.add(_ApiErrorInterceptor());
  dio.interceptors.add(
    LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: true,
      responseHeader: false,
      responseBody: true,
      error: true,
      logPrint: (obj) => debugPrint('[DIO] $obj'),
    ),
  );

  return dio;
});

// ---------------------------------------------------------------------------
// API Error Interceptor — extract message dari response JSON
// ---------------------------------------------------------------------------

/// Intercepts 4xx/5xx responses dan extract error message dari backend response.
/// Backend Go selalu return: {"meta": {"code": ..., "status": ..., "message": "..."}}
/// Format error untuk debugging: [METHOD] [PATH] — [HTTP CODE] [MESSAGE]
class _ApiErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    String? serverMessage;

    if (response != null && response.data is Map) {
      final meta = response.data['meta'] as Map?;
      serverMessage = meta?['message'] as String?;
    }

    // Build detailed error message dengan endpoint info
    final method = err.requestOptions.method;
    final path = err.requestOptions.path;
    final statusCode =
        response?.statusCode ?? err.response?.statusCode ?? 'unknown';

    final errorMsg = serverMessage != null
        ? '[$method] $path — $statusCode: $serverMessage'
        : '[$method] $path — $statusCode: ${err.message ?? "Unknown error"}';

    debugPrint('[DIO_ERROR] $errorMsg');

    // Re-wrap dengan pesan yang lebih jelas
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: serverMessage ?? err.error,
        message: errorMsg,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Offline Cache Interceptor
// ---------------------------------------------------------------------------

/// Intercepts GET requests to save responses locally and serve cached data when offline.
class OfflineCacheInterceptor extends Interceptor {
  OfflineCacheInterceptor({required this.cacheService});

  final LocalCacheService cacheService;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (response.requestOptions.method == 'GET' &&
        response.statusCode == 200 &&
        response.data != null) {
      final cacheKey = response.requestOptions.uri.toString();
      cacheService.saveCache(cacheKey, response.data);
    }
    handler.next(response);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    // If request was a GET and experienced connection error / server offline
    if (err.requestOptions.method == 'GET') {
      final cacheKey = err.requestOptions.uri.toString();
      final cachedData = cacheService.getCache(cacheKey);

      if (cachedData != null) {
        // Serve offline cached data seamlessly!
        return handler.resolve(
          Response(
            requestOptions: err.requestOptions,
            data: cachedData,
            statusCode: 200,
            statusMessage: 'OK (Offline Cache)',
          ),
        );
      }
    }
    handler.next(err);
  }
}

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
      final token = await storage.safeRead(key: kTokenKey);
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
