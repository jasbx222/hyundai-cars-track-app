import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../models/session.dart';
import '../../providers.dart';

sealed class AuthState {
  const AuthState();
}

/// The app is starting and the kept session is being checked.
class Starting extends AuthState {
  const Starting([this.problem]);

  /// Set when the server cannot be reached. The session is kept and can be checked again.
  final String? problem;
}

class SignedOut extends AuthState {
  const SignedOut([this.reason]);

  /// Why the session ended, when the person did not end it.
  final String? reason;
}

class SignedIn extends AuthState {
  const SignedIn(this.me);

  final Me me;
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    ref.watch(apiClientProvider).onSessionEnded = (reason) => state = SignedOut(reason.message);
    Future.microtask(start);
    return const Starting();
  }

  Future<void> start() async {
    state = const Starting();
    if (!await ref.read(apiClientProvider).restore()) {
      state = const SignedOut();
      return;
    }
    try {
      final me = await ref.read(authApiProvider).me();
      if (me.accountType == null) return await logout();
      state = SignedIn(me);
    } on ApiException catch (error) {
      // When the server ended the session, onSessionEnded has already moved the state on.
      if (state is Starting) state = error.isSessionOver ? SignedOut(error.message) : Starting(error.message);
    }
  }

  Future<void> login(AccountType type, String userName, String password) async {
    final me = await ref.read(authApiProvider).login(type, userName, password);
    await ref.read(sessionStoreProvider).writeAccountType(type.name);
    state = SignedIn(me);
  }

  Future<void> changePassword(String current, String replacement) async {
    final me = (state as SignedIn).me;
    final api = ref.read(authApiProvider);
    await api.changePassword(current, replacement);
    // The server ends every session of the account when its password changes, so sign in again with the new one.
    state = SignedIn(await api.login(me.accountType!, me.userName, replacement));
  }

  Future<void> updateProfile(String fullName, String? phone) async =>
      state = SignedIn(await ref.read(authApiProvider).updateProfile(fullName, phone));

  Future<void> logout() async {
    await ref.read(authApiProvider).logout();
    state = const SignedOut();
  }
}
