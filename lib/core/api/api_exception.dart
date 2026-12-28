import 'package:dio/dio.dart';

import 'json.dart';

/// What every failed call becomes. [message] is Arabic and can be shown as it is.
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.status, this.correlationId, this.fields = const {}});

  factory ApiException.from(DioException error) {
    final response = error.response;
    if (response == null) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout =>
          const ApiException(timeout, 'الخادم تأخر بالرد، حاول مرة ثانية'),
        DioExceptionType.cancel => const ApiException(cancelled, 'تم إلغاء العملية'),
        _ => const ApiException(offline, 'لا يوجد اتصال بالإنترنت'),
      };
    }

    final body = response.data;
    if (body is Json) {
      final errors = body['errors'];
      return ApiException(
        body['code'] as String? ?? unexpected,
        body['detail'] as String? ?? body['title'] as String? ?? _unexpectedMessage,
        status: response.statusCode,
        correlationId: body['correlationId'] as String?,
        fields: {
          if (errors is Map)
            for (final MapEntry(:key, :value) in errors.entries)
              if (value is List && value.isNotEmpty) _fieldName('$key'): '${value.first}',
        },
      );
    }
    return ApiException(unexpected, _unexpectedMessage, status: response.statusCode);
  }

  static const offline = 'app.offline';
  static const timeout = 'app.timeout';
  static const cancelled = 'app.cancelled';
  static const wrongAccountType = 'app.wrong_account_type';
  static const unexpected = 'common.unexpected';
  static const _unexpectedMessage = 'حدث خطأ غير متوقع، حاول لاحقاً';

  final String code;
  final String message;
  final int? status;
  final String? correlationId;

  /// Validation messages by request field, `buyerName` style.
  final Map<String, String> fields;

  bool get isOffline => code == offline || code == timeout;
  bool get isSessionOver => status == 401;

  static String _fieldName(String key) => key.isEmpty ? key : key[0].toLowerCase() + key.substring(1);

  @override
  String toString() => 'ApiException($code, status: $status, correlationId: $correlationId)';
}
