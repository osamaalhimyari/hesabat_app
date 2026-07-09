import 'package:equatable/equatable.dart';

enum TxFormStatus { initial, submitting, success, failure }

class TxFormState extends Equatable {
  const TxFormState({this.status = TxFormStatus.initial, this.errorKey});

  final TxFormStatus status;
  final String? errorKey;

  bool get submitting => status == TxFormStatus.submitting;

  TxFormState copyWith({TxFormStatus? status, String? errorKey, bool clearError = false}) {
    return TxFormState(
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, errorKey];
}
