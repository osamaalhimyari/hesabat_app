import 'package:equatable/equatable.dart';

import '../../../domain/entities/ledger.dart';

enum ContactDetailStatus { initial, loading, ready, failure }

class ContactDetailState extends Equatable {
  const ContactDetailState({
    this.status = ContactDetailStatus.initial,
    this.currentLedger,
    this.archived = const [],
    this.errorKey,
    this.actionBusy = false,
  });

  final ContactDetailStatus status;
  final Ledger? currentLedger;
  final List<Ledger> archived;
  final String? errorKey;
  final bool actionBusy;

  ContactDetailState copyWith({
    ContactDetailStatus? status,
    Ledger? currentLedger,
    List<Ledger>? archived,
    String? errorKey,
    bool clearError = false,
    bool? actionBusy,
  }) {
    return ContactDetailState(
      status: status ?? this.status,
      currentLedger: currentLedger ?? this.currentLedger,
      archived: archived ?? this.archived,
      errorKey: clearError ? null : (errorKey ?? this.errorKey),
      actionBusy: actionBusy ?? this.actionBusy,
    );
  }

  @override
  List<Object?> get props => [status, currentLedger, archived, errorKey, actionBusy];
}
