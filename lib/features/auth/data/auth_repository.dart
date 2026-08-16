import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

/// Parsed response from POST /api/login.
class LoginResponse {
  const LoginResponse({required this.token});

  final String token;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    // Envelope: { meta: {...}, data: { token: "..." } }
    return LoginResponse(token: json['data']['token'] as String);
  }
}

/// Parsed response from POST /api/register.
class RegisterResponse {
  const RegisterResponse({
    required this.id,
    required this.name,
    required this.email,
  });

  final String id;
  final String name;
  final String email;

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;
    return RegisterResponse(
      id: data['id'] as String,
      name: data['name'] as String,
      email: data['email'] as String,
    );
  }
}

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

/// Handles all authentication-related API calls.
class AuthRepository {
  const AuthRepository({required this.dio});

  final Dio dio;

  /// POST /api/login — returns a [LoginResponse] containing the JWT token.
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await dio.post(
      '/api/login',
      data: {'email': email, 'password': password},
    );
    return LoginResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// POST /api/register — creates a new user account.
  Future<RegisterResponse> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await dio.post(
      '/api/register',
      data: {'name': name, 'email': email, 'password': password},
    );
    return RegisterResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// POST /api/forgot-password — requests a password reset token.
  Future<String?> forgotPassword(String email) async {
    final response = await dio.post(
      '/api/forgot-password',
      data: {'email': email},
    );
    final data = response.data['data'];
    if (data is Map<String, dynamic> && data['token'] != null) {
      return data['token'] as String;
    }
    return null;
  }

  /// POST /api/reset-password — resets password using token.
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await dio.post(
      '/api/reset-password',
      data: {
        'token': token,
        'new_password': newPassword,
      },
    );
  }

  /// POST /api/change-password — changes password for authenticated user.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await dio.post(
      '/api/change-password',
      data: {
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(dio: ref.watch(dioProvider));
});
