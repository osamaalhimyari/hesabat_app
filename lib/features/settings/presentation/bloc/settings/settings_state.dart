import 'package:equatable/equatable.dart';

enum SettingsStatus { idle, saving, failure }

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.idle,
    required this.defaultCurrency,
    this.errorKey,
  });

  final SettingsStatus status;
  final String defaultCurrency;
  final String? errorKey;

  bool get isSaving => status == SettingsStatus.saving;

  SettingsState copyWith({
    SettingsStatus? status,
    String? defaultCurrency,
    String? errorKey,
    bool clearError = false,
  }) {
    return SettingsState(
      status: status ?? this.status,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, defaultCurrency, errorKey];
}
