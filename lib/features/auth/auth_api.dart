import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/json.dart';
import '../../core/auth/session_store.dart';
import '../../models/session.dart';

class AuthApi {
  const AuthApi(this._client);

  final ApiClient _client;

  /// Signs in and checks that the account is of the type picked on the login page.
  Future<Me> login(AccountType type, String userName, String password) async {
    final response = (await _client.post('auth/login', {'userName': userName, 'password': password}))!;
    final me = response.object('user', Me.fromJson);
    await _client.open(Tokens(access: response.str('accessToken'), refresh: response.str('refreshToken')));
    if (me.accountType == type) return me;

    await logout();
    throw ApiException(
      ApiException.wrongAccountType,
      switch (me.accountType) {
        final other? => 'هذا الحساب ليس حساب ${type.label}، اختر «${other.label}» ثم سجّل الدخول',
        null => 'هذا الحساب يعمل من لوحة التحكم وليس من التطبيق',
      },
    );
  }

  Future<Me> me() async => Me.fromJson(await _client.get('auth/me'));

  /// The phone forgets the session even when the server cannot be reached. [pushToken] ends the notifications of this phone.
  Future<void> logout({String? pushToken}) async {
    try {
      if (_client.refreshToken case final token?) await _client.post('auth/logout', {'refreshToken': token, 'pushToken': ?pushToken});
    } on ApiException {
      // The token stops working on its own when it expires.
    } finally {
      await _client.close();
    }
  }

  /// The server sends the notifications of this account to this phone.
  Future<void> registerPhone(String pushToken, String platform) =>
      _client.post('auth/devices', {'pushToken': pushToken, 'platform': platform});

  Future<void> changePassword(String current, String replacement) =>
      _client.post('auth/change-password', {'currentPassword': current, 'newPassword': replacement});

  Future<Me> updateProfile(String fullName, String? phone) async =>
      Me.fromJson((await _client.put('auth/me', {'fullName': fullName, 'phone': phone}))!);
}
