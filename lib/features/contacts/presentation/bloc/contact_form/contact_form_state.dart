import 'package:equatable/equatable.dart';

import '../../../domain/entities/contact.dart';

enum ContactFormStatus { initial, submitting, success, failure }

class ContactFormState extends Equatable {
  const ContactFormState({this.status = ContactFormStatus.initial, this.errorKey, this.saved});

  final ContactFormStatus status;

  /// The contact as the server stored it, once [status] is success.
  final Contact? saved;
  final String? errorKey;

  bool get submitting => status == ContactFormStatus.submitting;

  ContactFormState copyWith({
    ContactFormStatus? status,
    String? errorKey,
    Contact? saved,
    bool clearError = false,
  }) {
    return ContactFormState(
      status: status ?? this.status,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      saved: saved ?? this.saved,
    );
  }

  @override
  List<Object?> get props => [status, errorKey, saved];
}
