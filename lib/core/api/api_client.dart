import 'package:dio/dio.dart';

import '../auth/session_store.dart';
import 'api_exception.dart';
import 'json.dart';
import 'paged.dart';

/// The only class that talks HTTP. It adds the access token, renews it once when it expires, and turns every failure
/// into an [ApiException].
class ApiClient {
  ApiClient(this._dio, this._store) {
    _dio.options
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 30)
      ..headers['Accept'] = 'application/json';
  }

  final Dio _dio;
  final SessionStore _store;
  Tokens? _tokens;
  Future<bool>? _refreshing;

  /// Called when the server no longer accepts this session: expired, revoked, or the account was stopped.
  void Function(ApiException reason)? onSessionEnded;

  bool get hasSession => _tokens != null;

  Future<bool> restore() async => (_tokens = await _store.read()) != null;

  Future<void> open(Tokens tokens) async {
    _tokens = tokens;
    await _store.write(tokens);
  }

  Future<void> close() async {
    _tokens = null;
    await _store.clear();
  }

  String? get refreshToken => _tokens?.refresh;

  Future<Json> get(String path, [Json? query]) async => (await _send<Json>('GET', path, query: query))!;
  Future<List<dynamic>> getList(String path, [Json? query]) async => (await _send<List<dynamic>>('GET', path, query: query))!;
  Future<Json?> post(String path, [Object? body]) => _send<Json>('POST', path, body: body);
  Future<Json?> put(String path, Object body) => _send<Json>('PUT', path, body: body);

  Future<Paged<T>> getPage<T>(String path, T Function(Json) read, {int page = 1, int pageSize = 20, Json? query}) async =>
      Paged.fromJson(await get(path, {'page': page, 'pageSize': pageSize, ...?query}), read);

  Future<List<int>> download(String path, [Json? query]) async =>
      (await _send<List<int>>('GET', path, query: query, type: ResponseType.bytes))!;

  Future<Json> upload(String path, FormData Function() form, {void Function(int sent, int total)? onProgress}) async =>
      (await _send<Json>('POST', path, form: form, onProgress: onProgress))!;

  Future<T?> _send<T>(String method, String path,
      {Json? query, Object? body, FormData Function()? form, ResponseType? type, void Function(int, int)? onProgress}) async {
    Future<Response<dynamic>> attempt() => _dio.request<dynamic>(
          '/api/v1/$path',
          queryParameters: {
            for (final MapEntry(:key, :value) in (query ?? const {}).entries) key: ?value,
          },
          // A form can be read once, so a second attempt needs a new one.
          data: form?.call() ?? body,
          onSendProgress: onProgress,
          options: Options(
            method: method,
            responseType: type,
            sendTimeout: form == null ? const Duration(seconds: 15) : const Duration(minutes: 5),
            headers: {if (_tokens case final tokens?) 'Authorization': 'Bearer ${tokens.access}'},
          ),
        );

    final usedToken = _tokens?.access;
    try {
      return _body<T>(await attempt());
    } on DioException catch (error) {
      final failure = ApiException.from(error);
      if (failure.status != 401 || usedToken == null) throw failure;

      // Another call may have renewed the token while this one was on its way.
      if (_tokens?.access == usedToken && !await _refresh()) throw failure;
      if (_tokens == null) throw failure;
      try {
        return _body<T>(await attempt());
      } on DioException catch (second) {
        throw ApiException.from(second);
      }
    }
  }

  T? _body<T>(Response<dynamic> response) => response.data is T ? response.data as T : null;

  /// One renewal at a time: a refresh token works once, and using it twice ends the session on the server.
  Future<bool> _refresh() => _refreshing ??= _renew().whenComplete(() => _refreshing = null);

  Future<bool> _renew() async {
    final current = _tokens;
    if (current == null) return false;
    try {
      final response = await _dio.post<Json>('/api/v1/auth/refresh', data: {'refreshToken': current.refresh});
      await open(Tokens(access: response.data!.str('accessToken'), refresh: response.data!.str('refreshToken')));
      return true;
    } on DioException catch (error) {
      final failure = ApiException.from(error);
      // Without a connection the session is still good. Only the server can end it.
      if (failure.status != 401 && failure.status != 403) throw failure;
      await close();
      onSessionEnded?.call(failure);
      return false;
    }
  }
}
