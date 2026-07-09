import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/create_contact_usecase.dart';
import 'contact_form_state.dart';

class ContactFormCubit extends Cubit<ContactFormState> {
  ContactFormCubit(this._createContact) : super(const ContactFormState());

  final CreateContactUseCase _createContact;

  Future<void> submit({required String name, String? phone}) async {
    emit(state.copyWith(status: ContactFormStatus.submitting, clearError: true));
    final res = await _createContact(CreateContactParams(name: name, phone: phone));
    res.fold(
      (f) => emit(state.copyWith(status: ContactFormStatus.failure, errorKey: f.message)),
      (_) => emit(state.copyWith(status: ContactFormStatus.success, clearError: true)),
    );
  }
}
