import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/core/UseCase/usecase.dart';
import 'package:hesabat_app/core/cache/offline_cache.dart';
import 'package:hesabat_app/core/errors/failures.dart';
import 'package:hesabat_app/features/auth/domain/entities/auth_user.dart';
import 'package:hesabat_app/features/auth/domain/usecases/get_me_usecase.dart';
import 'package:hesabat_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:hesabat_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:hesabat_app/features/auth/domain/usecases/register_usecase.dart';
import 'package:hesabat_app/features/auth/presentation/bloc/auth/auth_cubit.dart';
import 'package:hesabat_app/features/auth/presentation/bloc/auth/auth_state.dart';
import 'package:hesabat_app/logic/auth/session_signal.dart';
import 'package:hesabat_app/logic/auth/token_storage.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockLogin extends Mock implements LoginUseCase {}

class _MockRegister extends Mock implements RegisterUseCase {}

class _MockGetMe extends Mock implements GetMeUseCase {}

class _MockLogout extends Mock implements LogoutUseCase {}

class _MockTokens extends Mock implements TokenStorage {}

class _MockCache extends Mock implements OfflineCache {}

/// In-memory [Storage] so the hydrated auth state can be seeded and inspected.
class _MemoryStorage implements Storage {
  final Map<String, dynamic> box = {};

  @override
  dynamic read(String key) => box[key];

  @override
  Future<void> write(String key, dynamic value) async => box[key] = value;

  @override
  Future<void> delete(String key) async => box.remove(key);

  @override
  Future<void> clear() async => box.clear();

  @override
  Future<void> close() async {}
}

const _user = AuthUser(id: 9, email: 'a@b.c', fullName: 'Ali', defaultCurrency: 'EUR');

void main() {
  late _MockLogin login;
  late _MockRegister register;
  late _MockGetMe getMe;
  late _MockLogout logout;
  late _MockTokens tokens;
  late _MockCache cache;
  late SessionSignal session;
  late _MemoryStorage storage;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    storage = _MemoryStorage();
    HydratedBloc.storage = storage;
    login = _MockLogin();
    register = _MockRegister();
    getMe = _MockGetMe();
    logout = _MockLogout();
    tokens = _MockTokens();
    cache = _MockCache();
    session = SessionSignal();
    when(() => tokens.clear()).thenAnswer((_) async {});
    when(() => cache.clear()).thenAnswer((_) async {});
    when(() => logout(any())).thenAnswer((_) async => const Right(unit));
  });

  AuthCubit build() => AuthCubit(login, register, getMe, logout, tokens, session, cache);

  /// Seeds a signed-in session: a token on disk plus the persisted profile.
  void seedSignedIn() {
    when(() => tokens.read()).thenAnswer((_) async => 'hst_token');
    when(() => tokens.cached).thenReturn('hst_token');
    storage.box['AuthCubit'] = {
      'user': {'id': 9, 'email': 'a@b.c', 'fullName': 'Ali', 'defaultCurrency': 'EUR'},
    };
  }

  test('an offline launch keeps the user signed in on the cached profile', () async {
    seedSignedIn();
    // What being offline looks like: the profile call fails on transport.
    when(() => getMe(any())).thenAnswer(
      (_) async => const Left(ServerFailure('error_no_internet')),
    );

    final cubit = build();
    await cubit.bootstrap();
    await pumpEventQueue();

    // The regression this guards: a dead connection used to wipe the token and
    // bounce the app to /login, which also locked every per-user data cache.
    expect(cubit.state.status, AuthStatus.authenticated);
    expect(cubit.state.user, _user);
    verifyNever(() => tokens.clear());
    verifyNever(() => cache.clear());
    await cubit.close();
  });

  test('a timeout on refresh leaves the running session untouched', () async {
    seedSignedIn();
    when(() => getMe(any())).thenAnswer((_) async => const Left(ServerFailure('error_timeout')));

    final cubit = build();
    await cubit.bootstrap();
    await cubit.revalidate();

    expect(cubit.state.status, AuthStatus.authenticated);
    verifyNever(() => tokens.clear());
    await cubit.close();
  });

  test('a 401 ends the session and clears the caches', () async {
    seedSignedIn();
    when(() => getMe(any())).thenAnswer(
      (_) async => const Left(UnauthorizedFailure('unauthorized')),
    );

    final cubit = build();
    await cubit.bootstrap();
    await pumpEventQueue();

    expect(cubit.state.status, AuthStatus.unauthenticated);
    expect(cubit.state.user, isNull);
    verify(() => tokens.clear()).called(1);
    verify(() => cache.clear()).called(1);
    expect(storage.box['AuthCubit'], isNull, reason: 'persisted profile must be dropped');
    await cubit.close();
  });

  test('the 401 interceptor signal ends the session', () async {
    seedSignedIn();
    when(() => getMe(any())).thenAnswer((_) async => const Right(_user));

    final cubit = build();
    await cubit.bootstrap();
    session.notifyUnauthorized();
    await pumpEventQueue();

    expect(cubit.state.status, AuthStatus.unauthenticated);
    verify(() => tokens.clear()).called(1);
    await cubit.close();
  });

  test('no stored token lands on the login screen', () async {
    when(() => tokens.read()).thenAnswer((_) async => null);
    when(() => tokens.cached).thenReturn(null);

    final cubit = build();
    await cubit.bootstrap();

    expect(cubit.state.status, AuthStatus.unauthenticated);
    verifyNever(() => getMe(any()));
    await cubit.close();
  });

  test('a token with no persisted profile survives an offline launch', () async {
    // Upgrade path: signed in on a build that did not persist the profile.
    when(() => tokens.read()).thenAnswer((_) async => 'hst_token');
    when(() => tokens.cached).thenReturn('hst_token');
    when(() => getMe(any())).thenAnswer(
      (_) async => const Left(ServerFailure('error_no_internet')),
    );

    final cubit = build();
    await cubit.bootstrap();

    expect(cubit.state.status, AuthStatus.authenticated);
    verifyNever(() => tokens.clear());
    await cubit.close();
  });

  test('a successful refresh persists the profile for the next launch', () async {
    seedSignedIn();
    when(() => getMe(any())).thenAnswer(
      (_) async => const Right(AuthUser(id: 9, email: 'a@b.c', defaultCurrency: 'IQD')),
    );

    final cubit = build();
    await cubit.bootstrap();
    await pumpEventQueue();

    expect(cubit.state.user?.defaultCurrency, 'IQD');
    final persisted = storage.box['AuthCubit'] as Map<String, dynamic>;
    expect((persisted['user'] as Map)['defaultCurrency'], 'IQD');
    await cubit.close();
  });
}
