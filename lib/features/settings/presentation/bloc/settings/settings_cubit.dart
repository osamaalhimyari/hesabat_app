import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/constants/app_constants.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/logic/storage/key_value_storage.dart';
import '/logic/storage/shared_prefs_storage.dart';
import '../../../domain/usecases/update_default_currency_usecase.dart';
import 'settings_state.dart';

/// Owns the default-currency setting. Language and theme are **not** owned here —
/// the screen talks to `LocaleCubit` / `ThemeCubit` directly (they persist
/// themselves). On a successful change this writes the local cache *and* pushes
/// the fresh user into [AuthCubit] so `state.user` reflects it.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._updateCurrency, this._storage, this._auth)
    : super(SettingsState(defaultCurrency: _resolveInitial(_auth, _storage)));

  final UpdateDefaultCurrencyUseCase _updateCurrency;
  final KeyValueStorage _storage;
  final AuthCubit _auth;

  static String _resolveInitial(AuthCubit auth, KeyValueStorage storage) =>
      auth.state.user?.defaultCurrency ??
      storage.getString(StorageKeys.defaultCurrency) ??
      AppConstants.defaultCurrency;

  Future<void> setDefaultCurrency(String code) async {
    final next = code.toUpperCase();
    if (next == state.defaultCurrency || state.isSaving) return;

    emit(state.copyWith(status: SettingsStatus.saving, clearError: true));
    final res = await _updateCurrency(next);
    await res.fold(
      (f) async => emit(state.copyWith(status: SettingsStatus.failure, errorKey: f.message)),
      (user) async {
        // Keep the old value on nothing to change; only persist on success.
        await _storage.setString(StorageKeys.defaultCurrency, user.defaultCurrency);
        _auth.updateUser(user);
        emit(state.copyWith(
          status: SettingsStatus.idle,
          defaultCurrency: user.defaultCurrency,
          clearError: true,
        ));
      },
    );
  }
}
