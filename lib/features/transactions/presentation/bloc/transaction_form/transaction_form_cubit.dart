import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/save_transaction_usecase.dart';
import 'transaction_form_state.dart';

class TransactionFormCubit extends Cubit<TxFormState> {
  TransactionFormCubit(this._save) : super(const TxFormState());

  final SaveTransactionUseCase _save;

  Future<void> submit(SaveTransactionParams params) async {
    emit(state.copyWith(status: TxFormStatus.submitting, clearError: true));
    final res = await _save(params);
    res.fold(
      (f) => emit(state.copyWith(status: TxFormStatus.failure, errorKey: f.message)),
      (_) => emit(state.copyWith(status: TxFormStatus.success, clearError: true)),
    );
  }
}
