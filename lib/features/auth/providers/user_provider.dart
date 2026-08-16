import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';

/// Decoded user info from the stored JWT token.
class UserInfo {
  const UserInfo({
    required this.id,
    required this.name,
    required this.email,
  });

  final String id;
  final String name;
  final String email;
}

/// Reads the JWT from secure storage and decodes the payload.
/// Returns null if no token is stored or decoding fails.
final userInfoProvider = FutureProvider<UserInfo?>((ref) async {
  final storage = ref.watch(secureStorageProvider);
  final token = await storage.safeRead(key: kTokenKey);
  if (token == null || token.isEmpty) return null;

  try {
    // JWT = header.payload.signature — decode the middle part
    final parts = token.split('.');
    if (parts.length != 3) return null;

    // Base64url → base64 padding fix
    String normalizeBase64(String s) {
      final rem = s.length % 4;
      if (rem == 2) return '$s==';
      if (rem == 3) return '$s=';
      return s;
    }

    final payload = jsonDecode(
      utf8.decode(base64Url.decode(normalizeBase64(parts[1]))),
    ) as Map<String, dynamic>;

    final email = payload['email']?.toString() ?? '';
    final rawName = payload['name']?.toString() ?? payload['username']?.toString();
    String name = (rawName != null && rawName.isNotEmpty) ? rawName : '';
    if ((name.isEmpty || name == 'Pengguna') && email.contains('@')) {
      name = email.split('@').first;
    }
    if (name.isEmpty) name = 'Pengguna';

    return UserInfo(
      id: payload['user_id']?.toString() ?? payload['sub']?.toString() ?? '',
      name: name,
      email: email,
    );
  } catch (_) {
    return null;
  }
});
