import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/UseCase/usecase.dart';
import '/logic/auth/session_signal.dart';
import '/logic/auth/token_storage.dart';
import '../../../domain/entities/auth_user.dart';
import '../../../domain/usecases/get_me_usecase.dart';
import '../../../domain/usecases/login_usecase.dart';
import '../../../domain/usecases/logout_usecase.dart';
import '../../../domain/usecases/register_usecase.dart';
import 'auth_state.dart';

/// App-lifetime cubit that owns the authentication state and drives the router
/// redirect. A 401 anywhere (via [SessionSignal]) forces it back to logged-out.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._login,
    this._register,
    this._getMe,
    this._logout,
    this._tokens,
    this._session,
  ) : super(const AuthState()) {
    _session.onUnauthorized = _onUnauthorized;
  }

  final LoginUseCase _login;
  final RegisterUseCase _register;
  final GetMeUseCase _getMe;
  final LogoutUseCase _logout;
  final TokenStorage _tokens;
  final SessionSignal _session;

  /// Resolve the stored token on launch: validate it via `me`, else logged-out.
  ///
  /// Runs fire-and-forget from `main`, so it must ALWAYS reach a terminal
  /// status — otherwise the router stays on the splash screen forever. Any
  /// unexpected failure (e.g. secure-storage read throwing) falls back to
  /// unauthenticated so the app lands on login instead of hanging.
  Future<void> bootstrap() async {
    try {
      final token = await _tokens.read();
      if (token == null) {
        emit(state.copyWith(status: AuthStatus.unauthenticated));
        return;
      }
      final res = await _getMe(const NoParams());
      await res.fold(
        (_) async {
          await _tokens.clear();
          emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
        },
        (user) async => emit(state.copyWith(status: AuthStatus.authenticated, user: user)),
      );
    } catch (_) {
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true));
    }
  }

  Future<void> login(String email, String password) async {
    emit(state.copyWith(submitting: true, clearError: true));
    final res = await _login(LoginParams(email: email, password: password));
    res.fold(
      (f) => emit(state.copyWith(submitting: false, errorKey: f.message)),
      (user) => emit(state.copyWith(submitting: false, status: AuthStatus.authenticated, user: user)),
    );
  }

  Future<void> register({
    String? fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(state.copyWith(submitting: true, clearError: true));
    final res = await _register(RegisterParams(
      fullName: fullName,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    ));
    res.fold(
      (f) => emit(state.copyWith(submitting: false, errorKey: f.message)),
      (user) => emit(state.copyWith(submitting: false, status: AuthStatus.authenticated, user: user)),
    );
  }

  Future<void> logout() async {
    await _logout(const NoParams());
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  /// Replace the cached user (e.g. after Settings changes the default currency)
  /// so `state.user` stays the single source of truth.
  void updateUser(AuthUser user) => emit(state.copyWith(user: user));

  void clearError() => emit(state.copyWith(clearError: true));

  void _onUnauthorized() =>
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearUser: true, clearError: true));
}
