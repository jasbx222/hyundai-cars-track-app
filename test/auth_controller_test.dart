import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/api_exception.dart';
import 'package:hyundai_track/core/auth/session_store.dart';
import 'package:hyundai_track/features/auth/auth_controller.dart';
import 'package:hyundai_track/models/session.dart';
import 'package:hyundai_track/providers.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;

  Future<(ProviderContainer, MemoryStore)> open([Tokens? kept]) async {
    final store = MemoryStore(kept);
    final container = ProviderContainer(overrides: [
      sessionStoreProvider.overrideWithValue(store),
      apiClientProvider.overrideWithValue(clientFor(server, store)),
    ]);
    addTearDown(container.dispose);
    container.listen(authControllerProvider, (_, _) {});
    await pumpEventQueue();
    return (container, store);
  }

  setUp(() => server = FakeServer());

  test('a dealer signs in as a dealer and the choice is remembered', () async {
    server.reply('POST auth/login', session('a'));
    final (container, store) = await open();
    expect(container.read(authControllerProvider), isA<SignedOut>());

    await container.read(authControllerProvider.notifier).login(AccountType.dealer, '1001', 'secret');
    expect((container.read(authControllerProvider) as SignedIn).me.dealerNumber, '1001');
    expect((store.tokens!.access, store.accountType), ('a', 'dealer'));
  });

  for (final (type, role, text) in [
    (AccountType.warehouse, 'Dealer', 'تاجر'),
    (AccountType.dealer, 'WarehouseKeeper', 'أمين مخزن'),
    (AccountType.dealer, 'Finance', 'لوحة التحكم'),
  ]) {
    test('a $role account cannot enter as ${type.name}, and nothing of the session is kept', () async {
      server
        ..reply('POST auth/login', session('a', role: role))
        ..reply('POST auth/logout', null, status: 204);
      final (container, store) = await open();

      await expectLater(container.read(authControllerProvider.notifier).login(type, 'x', 'y'),
          throwsA(isA<ApiException>().having((e) => e.message, 'message', contains(text))));
      expect(container.read(authControllerProvider), isA<SignedOut>());
      expect(store.tokens, isNull);
      expect(server.last('POST auth/logout').data, {'refreshToken': 'refresh-a'});
    });
  }

  test('a kept session opens the app without a password', () async {
    server.reply('GET auth/me', me());
    final (container, _) = await open(const Tokens(access: 'a', refresh: 'b'));
    expect(container.read(authControllerProvider), isA<SignedIn>());
  });

  test('without a connection the kept session waits instead of signing out', () async {
    final (container, store) = await open(const Tokens(access: 'a', refresh: 'b'));
    expect((container.read(authControllerProvider) as Starting).problem, isNotNull);
    expect(store.tokens, isNotNull);
  });

  test('stopping the account on the server signs the person out with the reason', () async {
    server
      ..fail('GET auth/me', 401, 'auth.session_expired', 'انتهت الجلسة')
      ..fail('POST auth/refresh', 403, 'auth.user_inactive', 'الحساب موقوف، راجع مدير النظام');
    final (container, store) = await open(const Tokens(access: 'a', refresh: 'b'));
    expect((container.read(authControllerProvider) as SignedOut).reason, contains('موقوف'));
    expect(store.tokens, isNull);
  });

  test('changing the first password signs in again, because the server ended the old session', () async {
    server
      ..reply('POST auth/login', session('a', mustChangePassword: true))
      ..reply('POST auth/change-password', null, status: 204);
    final (container, store) = await open();
    final controller = container.read(authControllerProvider.notifier);
    await controller.login(AccountType.dealer, '1001', 'first');
    expect((container.read(authControllerProvider) as SignedIn).me.mustChangePassword, isTrue);

    server.reply('POST auth/login', session('b'));
    await controller.changePassword('first', 'second1');
    expect((container.read(authControllerProvider) as SignedIn).me.mustChangePassword, isFalse);
    expect((store.tokens!.access, (server.last('POST auth/login').data as Map)['password']), ('b', 'second1'));
  });
}
