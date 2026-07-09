import 'package:equatable/equatable.dart';

import '../../../domain/entities/contact.dart';

enum ContactsListStatus { initial, loading, success, failure }

class ContactsListState extends Equatable {
  const ContactsListState({
    this.status = ContactsListStatus.initial,
    this.contacts = const [],
    this.errorKey,
    this.query = '',
  });

  final ContactsListStatus status;
  final List<Contact> contacts;
  final String? errorKey;
  final String query;

  bool get isLoading => status == ContactsListStatus.loading;

  ContactsListState copyWith({
    ContactsListStatus? status,
    List<Contact>? contacts,
    String? errorKey,
    bool clearError = false,
    String? query,
  }) {
    return ContactsListState(
      status: status ?? this.status,
      contacts: contacts ?? this.contacts,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [status, contacts, errorKey, query];
}
