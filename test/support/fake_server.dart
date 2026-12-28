import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:hyundai_track/core/api/api_client.dart';
import 'package:hyundai_track/core/auth/session_store.dart';

typedef Reply = ({int status, Object? body});
typedef Handler = FutureOr<Reply> Function(RequestOptions request);

/// Answers HTTP calls without a network and remembers what was asked.
class FakeServer implements HttpClientAdapter {
  final _handlers = <String, Handler>{};
  final requests = <RequestOptions>[];

  /// [route] is a method and a path below `/api/v1/`, for example `GET dealer/home`.
  void on(String route, Handler handler) => _handlers[route] = handler;
  void reply(String route, Object? body, {int status = 200}) => on(route, (_) => (status: status, body: body));
  void fail(String route, int status, String code, String title) =>
      reply(route, {'title': title, 'status': status, 'code': code, 'correlationId': 'test'}, status: status);

  int countOf(String route) => requests.where((request) => _route(request) == route).length;
  RequestOptions last(String route) => requests.lastWhere((request) => _route(request) == route);

  static String _route(RequestOptions request) => '${request.method} ${request.path.replaceFirst('/api/v1/', '')}';

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final handler = _handlers[_route(options)];
    if (handler == null) throw DioException.connectionError(requestOptions: options, reason: 'no handler for ${_route(options)}');
    final reply = await handler(options);
    if (reply.body case final List<int> bytes) return ResponseBody.fromBytes(bytes, reply.status);
    return ResponseBody.fromString(reply.body == null ? '' : jsonEncode(reply.body), reply.status, headers: {
      Headers.contentTypeHeader: [reply.status < 400 ? 'application/json; charset=utf-8' : 'application/problem+json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

class MemoryStore implements SessionStore {
  MemoryStore([this.tokens]);

  Tokens? tokens;
  String? accountType;

  @override
  Future<Tokens?> read() async => tokens;
  @override
  Future<void> write(Tokens tokens) async => this.tokens = tokens;
  @override
  Future<void> clear() async => tokens = null;
  @override
  Future<String?> readAccountType() async => accountType;
  @override
  Future<void> writeAccountType(String type) async => accountType = type;
}

ApiClient clientFor(FakeServer server, SessionStore store) =>
    ApiClient(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server, store);

Map<String, Object?> session(String token, {String role = 'Dealer', bool mustChangePassword = false}) => {
      'accessToken': token,
      'accessTokenExpiresAtUtc': '2026-12-28T10:00:00Z',
      'refreshToken': 'refresh-$token',
      'refreshTokenExpiresAtUtc': '2027-01-28T10:00:00Z',
      'user': me(role: role, mustChangePassword: mustChangePassword),
    };

Map<String, Object?> me({String role = 'Dealer', bool mustChangePassword = false}) => {
      'id': '1',
      'userName': '1001',
      'fullName': 'معرض تجريبي',
      'phone': '07701234567',
      'role': role,
      'dealerNumber': role == 'Dealer' ? '1001' : null,
      'dealerName': role == 'Dealer' ? 'معرض تجريبي' : null,
      'warehouseId': role == 'Dealer' ? null : 'w1',
      'warehouseName': role == 'Dealer' ? null : 'مخزن تجريبي',
      'mustChangePassword': mustChangePassword,
      'permissions': <String>[],
    };
