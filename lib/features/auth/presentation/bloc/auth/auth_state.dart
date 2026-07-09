import 'package:equatable/equatable.dart';

import '../../../domain/entities/auth_user.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.submitting = false,
    this.errorKey,
  });

  final AuthStatus status;
  final AuthUser? user;
  final bool submitting;
  final String? errorKey;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool? submitting,
    String? errorKey,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      submitting: submitting ?? this.submitting,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, user, submitting, errorKey];
}
