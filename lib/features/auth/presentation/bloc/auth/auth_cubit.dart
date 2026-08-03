import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';

import '/core/cache/offline_cache.dart';
import '/core/errors/failures.dart';
import '/core/UseCase/usecase.dart';
import '/logic/auth/session_signal.dart';
import '/logic/auth/token_storage.dart';
import '../../../data/models/auth_user_model.dart';
import '../../../domain/entities/auth_user.dart';
import '../../../domain/usecases/get_me_usecase.dart';
import '../../../domain/usecases/login_usecase.dart';
import '../../../domain/usecases/logout_usecase.dart';
import '../../../domain/usecases/register_usecase.dart';
import 'auth_state.dart';

/// App-lifetime cubit that owns the authentication state and drives the router
/// redirect.
///
/// The session is deliberately long-lived: the stored token has no expiry, so
/// one login lasts until the user signs out. Only an explicit logout or a real
/// 401 (token revoked server-side, via [SessionSignal]) returns the app to the
/// login screen — **never** a network failure.
///
/// The signed-in profile is persisted ([HydratedCubit]) so the app launches
/// straight into the authenticated area while offline, and so
/// [CacheScope.currentUserId] can unlock the per-user data caches before any
/// request completes.
class AuthCubit extends HydratedCubit<AuthState> {
  AuthCubit(
    this._login,
    this._register,
    this._getMe,
    this._logout,
    this._tokens,
    this._session,
    this._cache,
  ) : super(const AuthState()) {
    _session.onUnauthorized = _onUnauthorized;
  }

  final LoginUseCase _login;
  final RegisterUseCase _register;
  final GetMeUseCase _getMe;
  final LogoutUseCase _logout;
  final TokenStorage _tokens;
  final SessionSignal _session;
  final OfflineCache _cache;

  bool _revalidating = false;

  /// Resolve the stored token on launch.
  ///
  /// Runs fire-and-forget from `main`, so it must ALWAYS reach a terminal
  /// status — otherwise the router stays on the splash screen forever. A token
  /// on disk is enough to enter the app: the profile refresh happens in the
  /// background so a missing connection never blocks (or ends) the session.
  Future<void> bootstrap() async {
    try {
      final token = await _tokens.read();
      if (token == null) {
        await _endSession();
        return;
      }
      if (state.user != null) {
        // Restored profile → straight in, then refresh in the background.
        emit(state.copyWith(status: AuthStatus.authenticated));
        unawaited(revalidate());
        return;
      }
      // No persisted profile (first launch after signing in on an older build).
      // Fetch it once; if we're offline, keep the session anyway — the profile
      // fills in on the next successful refresh.
      await revalidate();
      if (state.status == AuthStatus.unknown) {
        emit(state.copyWith(status: AuthStatus.authenticated));
      }
    } catch (_) {
      // Never hang on the splash screen: fall back to the stored session if we
      // have one, otherwise to the login screen.
      emit(state.copyWith(
        status: _tokens.cached != null ? AuthStatus.authenticated : AuthStatus.unauthenticated,
      ));
    }
  }

  /// Refresh the cached profile using the stored token.
  ///
  /// Offline-tolerant by design: a transport failure is ignored (the session
  /// and its cached data stay put). Only [UnauthorizedFailure] — a token the
  /// server no longer accepts — ends the session.
  Future<void> revalidate() async {
    if (_revalidating || _tokens.cached == null) return;
    _revalidating = true;
    try {
      final res = await _getMe(const NoParams());
      await res.fold(
        (f) async {
          if (f is UnauthorizedFailure) await _endSession();
        },
        (user) async => emit(state.copyWith(status: AuthStatus.authenticated, user: user)),
      );
    } catch (_) {
      // Ignored on purpose — a failed refresh must never sign the user out.
    } finally {
      _revalidating = false;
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
    await _endSession();
  }

  /// Replace the cached user (e.g. after Settings changes the default currency)
  /// so `state.user` stays the single source of truth.
  void updateUser(AuthUser user) => emit(state.copyWith(user: user));

  void clearError() => emit(state.copyWith(clearError: true));

  /// Drop every trace of the session: token, persisted profile and the
  /// offline data caches that were scoped to it.
  Future<void> _endSession() async {
    await _tokens.clear();
    await clear(); // persisted auth state
    emit(const AuthState(status: AuthStatus.unauthenticated));
    await _cache.clear();
  }

  void _onUnauthorized() => unawaited(_endSession());

  @override
  AuthState? fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    if (user is! Map) return null;
    // Status stays `unknown`: only [bootstrap] — which knows whether a token
    // is actually on disk — may declare the session authenticated.
    return AuthState(user: AuthUserModel.fromJson(Map<String, dynamic>.from(user)));
  }

  @override
  Map<String, dynamic>? toJson(AuthState state) {
    final user = state.user;
    if (state.status != AuthStatus.authenticated || user == null) return null;
    return {'user': user.toJson()};
  }
}
