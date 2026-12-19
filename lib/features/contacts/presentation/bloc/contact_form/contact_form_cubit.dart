import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/create_contact_usecase.dart';
import '../../../domain/usecases/update_contact_usecase.dart';
import 'contact_form_state.dart';

class ContactFormCubit extends Cubit<ContactFormState> {
  ContactFormCubit(this._createContact, this._updateContact) : super(const ContactFormState());

  final CreateContactUseCase _createContact;
  final UpdateContactUseCase _updateContact;

  /// Creates a contact, or updates the one with [id] when given.
  Future<void> submit({int? id, required String name, String? phone}) async {
    emit(state.copyWith(status: ContactFormStatus.submitting, clearError: true));
    final res = id == null
        ? await _createContact(CreateContactParams(name: name, phone: phone))
        : await _updateContact(UpdateContactParams(id: id, name: name, phone: phone));
    res.fold(
      (f) => emit(state.copyWith(status: ContactFormStatus.failure, errorKey: f.message)),
      (c) => emit(state.copyWith(status: ContactFormStatus.success, saved: c, clearError: true)),
    );
  }
}
