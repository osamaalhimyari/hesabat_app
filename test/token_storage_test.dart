import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/logic/auth/token_storage.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  group('TokenStorage resilience', () {
    late _MockSecureStorage secure;

    setUp(() {
      secure = _MockSecureStorage();
      when(() => secure.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    });

    test('read() returns null (not throws) when secure storage fails to decrypt', () async {
      // Simulates the Keystore key-rotation failure after a reinstall/rebuild.
      when(() => secure.read(key: any(named: 'key'))).thenThrow(Exception('bad decrypt'));

      final storage = TokenStorage(secure);

      // The bug: this used to throw and hang the splash. It must now resolve.
      await expectLater(storage.read(), completion(isNull));
      // And it drops the corrupt entry so future launches are clean.
      verify(() => secure.delete(key: any(named: 'key'))).called(1);
    });

    test('read() still returns a stored token on the happy path', () async {
      when(() => secure.read(key: any(named: 'key'))).thenAnswer((_) async => 'hst_token');

      final storage = TokenStorage(secure);

      expect(await storage.read(), 'hst_token');
    });

    test('clear() never throws even if delete fails', () async {
      when(() => secure.delete(key: any(named: 'key'))).thenThrow(Exception('io'));

      final storage = TokenStorage(secure);

      await expectLater(storage.clear(), completes);
    });
  });
}
