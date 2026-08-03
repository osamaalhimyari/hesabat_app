import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  final int id;
  final String email;
  final String? fullName;
  final String defaultCurrency;

  const AuthUser({
    required this.id,
    required this.email,
    this.fullName,
    this.defaultCurrency = 'USD',
  });

  /// Mirrors the API's `user` shape so the persisted profile can be restored
  /// with [AuthUserModel.fromJson].
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'fullName': fullName,
    'defaultCurrency': defaultCurrency,
  };

  @override
  List<Object?> get props => [id, email, fullName, defaultCurrency];
}
