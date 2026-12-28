import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/api_client.dart';
import 'package:hyundai_track/core/api/api_exception.dart';
import 'package:hyundai_track/core/auth/session_store.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late MemoryStore store;
  late ApiClient client;

  setUp(() async {
    server = FakeServer();
    store = MemoryStore(const Tokens(access: 'old', refresh: 'refresh-old'));
    client = clientFor(server, store);
    await client.restore();
  });

  /// The old access token has expired; the one from the renewal works.
  void expireOldToken() {
    server.on('GET dealer/home', (request) => request.headers['Authorization'] == 'Bearer new'
        ? (status: 200, body: {'ok': true})
        : (status: 401, body: {'code': 'auth.session_expired', 'title': 'انتهت الجلسة'}));
  }

  test('an expired access token is renewed and the call is sent again', () async {
    expireOldToken();
    server.reply('POST auth/refresh', session('new'));

    expect(await client.get('dealer/home'), {'ok': true});
    expect(server.last('POST auth/refresh').data, {'refreshToken': 'refresh-old'});
    expect((store.tokens!.access, store.tokens!.refresh), ('new', 'refresh-new'));
  });

  test('calls that fail together renew the session only once, because a refresh token works once', () async {
    expireOldToken();
    server.on('POST auth/refresh', (_) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return (status: 200, body: session('new'));
    });

    await Future.wait([for (var i = 0; i < 5; i++) client.get('dealer/home')]);
    expect(server.countOf('POST auth/refresh'), 1);
  });

  test('a refused renewal ends the session and says why', () async {
    expireOldToken();
    server.fail('POST auth/refresh', 401, 'auth.refresh_reused', 'تم إنهاء الجلسة لأسباب أمنية');
    ApiException? reason;
    client.onSessionEnded = (error) => reason = error;

    await expectLater(client.get('dealer/home'), throwsA(isA<ApiException>()));
    expect(reason!.code, 'auth.refresh_reused');
    expect(store.tokens, isNull);
  });

  test('losing the connection during the renewal keeps the session', () async {
    expireOldToken(); // and no handler for the renewal
    await expectLater(client.get('dealer/home'), throwsA(isA<ApiException>().having((e) => e.isOffline, 'offline', true)));
    expect(store.tokens!.refresh, 'refresh-old');
  });

  test('a server error keeps its code, Arabic text and field messages', () async {
    server.reply('POST dealer/sales', {
      'code': 'validation.failed',
      'title': 'البيانات المرسلة غير صحيحة',
      'correlationId': 'abc',
      'errors': {'BuyerName': ['اسم المشتري يجب أن يكون ثلاثياً على الأقل']},
    }, status: 400);

    final error = await client.post('dealer/sales', {}).then<ApiException?>((_) => null, onError: (Object e) => e as ApiException);
    expect((error!.code, error.status, error.correlationId), ('validation.failed', 400, 'abc'));
    expect(error.fields, {'buyerName': 'اسم المشتري يجب أن يكون ثلاثياً على الأقل'});
  });

  test('an answer that is not from the API is still a readable error', () async {
    server.reply('GET dealer/home', 'gateway', status: 502);
    await expectLater(client.get('dealer/home'), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('غير متوقع'))));
  });
}
