import 'package:equatable/equatable.dart';

enum ContactFormStatus { initial, submitting, success, failure }

class ContactFormState extends Equatable {
  const ContactFormState({this.status = ContactFormStatus.initial, this.errorKey});

  final ContactFormStatus status;
  final String? errorKey;

  bool get submitting => status == ContactFormStatus.submitting;

  ContactFormState copyWith({ContactFormStatus? status, String? errorKey, bool clearError = false}) {
    return ContactFormState(
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
    );
  }

  @override
  List<Object?> get props => [status, errorKey];
}
