import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/navigation/router.dart';
import 'package:hyundai_track/features/auth/auth_controller.dart';
import 'package:hyundai_track/models/session.dart';

import 'support/fake_server.dart';

void main() {
  AuthState signedIn(String role, {bool mustChangePassword = false}) => SignedIn(Me.fromJson(me(role: role, mustChangePassword: mustChangePassword)));
  String? redirect(AuthState auth, String at, {bool splashSeen = true}) => redirectFor(auth, splashSeen: splashSeen, at: at);

  test('nothing opens before the kept session is checked', () {
    expect(redirect(const Starting(), '/home'), '/start');
    expect(redirect(signedIn('Dealer'), '/home', splashSeen: false), '/start');
  });

  test('a signed out person sees only the login page', () {
    expect(redirect(const SignedOut(), '/cars/1'), '/login');
    expect(redirect(const SignedOut(), '/login'), isNull);
  });

  test('a temporary password is changed before anything else', () {
    expect(redirect(signedIn('Dealer', mustChangePassword: true), '/home'), '/new-password');
    expect(redirect(signedIn('Dealer', mustChangePassword: true), '/new-password'), isNull);
  });

  test('each account type stays in its own pages', () {
    expect(redirect(signedIn('Dealer'), '/login'), '/home');
    expect(redirect(signedIn('Dealer'), '/warehouse'), '/home');
    expect(redirect(signedIn('Dealer'), '/cars/1'), isNull);
    for (final role in ['WarehouseKeeper', 'WarehouseManager']) {
      expect(redirect(signedIn(role), '/login'), '/warehouse');
      expect(redirect(signedIn(role), '/account/statement'), '/warehouse');
      expect(redirect(signedIn(role), '/warehouse'), isNull);
      expect(redirect(signedIn(role), '/password'), isNull);
    }
  });
}
