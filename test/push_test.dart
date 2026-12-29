import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/app.dart';
import 'package:hyundai_track/core/auth/session_store.dart';
import 'package:hyundai_track/core/device/push/push_service.dart';
import 'package:hyundai_track/core/navigation/router.dart';
import 'package:hyundai_track/features/auth/auth_controller.dart';
import 'package:hyundai_track/models/session.dart';
import 'package:hyundai_track/providers.dart';

import 'support/fake_push.dart';
import 'support/fake_server.dart';

void main() {
  const sale = PushMessage(title: 'تمت الموافقة على البيع', body: 'توسان 2026', entityType: 'Sale', entityId: 's1');
  const signedIn = Tokens(access: 'a', refresh: 'b');
  late FakeServer server;

  setUp(() => server = FakeServer()
    ..reply('POST auth/login', session('a'))
    ..reply('GET auth/me', me())
    ..reply('POST auth/devices', null, status: 204)
    ..reply('POST auth/logout', null, status: 204));

  ProviderContainer containerFor(FakePush push, [Tokens? kept]) {
    final store = MemoryStore(kept);
    final container = ProviderContainer(retry: (_, _) => null, overrides: [
      sessionStoreProvider.overrideWithValue(store),
      apiClientProvider.overrideWithValue(clientFor(server, store)),
      pushServiceProvider.overrideWithValue(push),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  group('the phone and the session', () {
    late FakePush push;
    late AuthController auth;

    Future<void> open() async {
      final container = containerFor(push);
      container.listen(authControllerProvider, (_, _) {});
      auth = container.read(authControllerProvider.notifier);
      await pumpEventQueue();
    }

    setUp(() => push = FakePush());

    test('signing in registers the phone, and signing out forgets it', () async {
      await open();
      expect(push.calls, isEmpty);
      await auth.login(AccountType.dealer, '1001', 'secret');
      await pumpEventQueue();
      expect(server.last('POST auth/devices').data, {'pushToken': 'phone-1', 'platform': 'android'});
      expect(server.countOf('POST auth/devices'), 1);

      await auth.logout();
      expect(server.last('POST auth/logout').data, {'refreshToken': 'refresh-a', 'pushToken': 'phone-1'});
      expect(push.calls, ['start', 'stop']);
      push.moveTo('phone-2');
      await pumpEventQueue();
      expect(server.countOf('POST auth/devices'), 1);
    });

    test('a new address is sent at once', () async {
      await open();
      await auth.login(AccountType.dealer, '1001', 'secret');
      push.moveTo('phone-2');
      await pumpEventQueue();
      expect((server.last('POST auth/devices').data as Map)['pushToken'], 'phone-2');
    });

    test('a temporary password is changed first, and the phone is registered again after a new password', () async {
      server
        ..reply('POST auth/login', session('a', mustChangePassword: true))
        ..reply('POST auth/change-password', null, status: 204);
      await open();
      await auth.login(AccountType.dealer, '1001', 'first');
      await pumpEventQueue();
      expect(push.calls, isEmpty);

      server.reply('POST auth/login', session('b'));
      await auth.changePassword('first', 'second1');
      await auth.changePassword('second1', 'third1');
      await pumpEventQueue();
      expect(push.calls, ['stop', 'start', 'stop', 'start']);
      expect(server.countOf('POST auth/devices'), 2);
    });

    test('a phone that cannot be registered does not disturb the person', () async {
      server.fail('POST auth/devices', 500, 'common.unexpected', 'خطأ');
      await open();
      await auth.login(AccountType.dealer, '1001', 'secret');
      await pumpEventQueue();
      expect(server.countOf('POST auth/devices'), 1);
      await auth.logout();
      expect(server.last('POST auth/logout').data, {'refreshToken': 'refresh-a'});
    });
  });

  group('the app', () {
    late ProviderContainer container;
    String page() => container.read(routerProvider).routerDelegate.currentConfiguration.last.matchedLocation;

    Future<void> start(WidgetTester tester, FakePush push, {Tokens? kept = signedIn}) async {
      container = containerFor(push, kept);
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const HyundaiTrackApp()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
    }

    testWidgets('a tapped notification starts the app on its page, with the home page behind it', (tester) async {
      await start(tester, FakePush(startedBy: sale));
      expect(page(), '/sales/s1');
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(page(), '/home');
    });

    testWidgets('a notification that comes while the app is open is shown and can be opened', (tester) async {
      final push = FakePush();
      await start(tester, push);
      expect(page(), '/home');
      push.messages.add(sale);
      await tester.pumpAndSettle();
      expect(find.text('تمت الموافقة على البيع'), findsOneWidget);
      await tester.tap(find.text('عرض'));
      await tester.pumpAndSettle();
      expect(page(), '/sales/s1');
    });

    testWidgets('a notification without a page of its own opens the list', (tester) async {
      server.reply('GET auth/me', me(role: 'WarehouseKeeper'));
      final push = FakePush();
      await start(tester, push);
      push.taps.add(sale); // sales have no page for a keeper
      await tester.pumpAndSettle();
      expect(page(), '/warehouse/notifications');
    });

    testWidgets('a signed out person sees nothing of it', (tester) async {
      final push = FakePush(startedBy: sale);
      await start(tester, push, kept: null);
      push.messages.add(sale);
      await tester.pumpAndSettle();
      expect(page(), '/login');
      expect(find.text('تمت الموافقة على البيع'), findsNothing);
    });
  });
}
