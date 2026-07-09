import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/get_contacts_usecase.dart';
import 'contacts_list_state.dart';

/// Owns the home contacts list. Shows all of the user's contacts, each
/// annotated with its outstanding balance.
class ContactsListCubit extends Cubit<ContactsListState> {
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
}
