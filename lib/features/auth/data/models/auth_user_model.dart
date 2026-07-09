import '../../domain/entities/auth_user.dart';

/// Parses the `user` object returned by the auth endpoints (Lucid
/// `user.serialize()` — camelCase, no password).
class AuthUserModel {
  AuthUserModel._();

  static AuthUser fromJson(Map<String, dynamic> json) => AuthUser(
    id: (json['id'] as num).toInt(),
    email: json['email']?.toString() ?? '',
    fullName: json['fullName']?.toString(),
    defaultCurrency: json['defaultCurrency']?.toString() ?? 'USD',
  );
}
