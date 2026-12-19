import 'package:hydrated_bloc/hydrated_bloc.dart';

import '/core/cache/cache_scope.dart';
import '/core/statements/statement_scope.dart';
import '../../../domain/entities/contact.dart';
import '../../../domain/usecases/get_contacts_usecase.dart';
import 'contacts_list_state.dart';

/// Owns the home contacts list. Shows all of the user's contacts, each
/// annotated with its outstanding balance. Persisted via [HydratedCubit] so the
/// list shows instantly on launch/offline while [load] refreshes it.
class ContactsListCubit extends HydratedCubit<ContactsListState> {
  ContactsListCubit(this._getContacts) : super(const ContactsListState());

  final GetContactsUseCase _getContacts;

  Future<void> load() async {
    emit(state.copyWith(status: ContactsListStatus.loading, clearError: true));
    final res = await _getContacts(
      GetContactsParams(search: state.query.isEmpty ? null : state.query),
    );
    res.fold(
      (f) => emit(state.copyWith(status: ContactsListStatus.failure, errorKey: f.message)),
      (contacts) => emit(state.copyWith(
        status: ContactsListStatus.success,
        contacts: contacts,
        clearError: true,
      )),
    );
  }

  Future<void> refresh() => load();

  void setQuery(String query) {
    emit(state.copyWith(query: query));
    load();
  }

  @override
  ContactsListState? fromJson(Map<String, dynamic> json) {
    if (!CacheScope.ownedByCurrentUser(json)) return null;
    final list = json['contacts'];
    if (list is! List) return null;
    return ContactsListState(
      status: ContactsListStatus.success,
      contacts: list
          .whereType<Map>()
          .map((m) => Contact.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }

  @override
  Map<String, dynamic>? toJson(ContactsListState state) {
    // Only cache a genuinely loaded list (skip loading/failure snapshots), and
    // only the unfiltered view so a stale search query isn't restored.
    if (state.status != ContactsListStatus.success || state.query.isNotEmpty) return null;
    // The cached copy is the current year's; an archived view must not replace it.
    if (!StatementScope.I.isCurrent) return null;
    return CacheScope.stamp({'contacts': state.contacts.map((c) => c.toJson()).toList()});
  }
}
