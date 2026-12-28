import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

extension AppNavigation on BuildContext {
  /// Opens a page on top. It gives no future to wait for: a button would stay busy until the page closes, and forever
  /// when the page is left by going home.
  void open(String location) {
    GoRouter.of(this).push(location);
  }

  /// Opens a page with only the home page behind it, so the finished form cannot be sent twice by going back.
  void homeThen(String location) {
    final router = GoRouter.of(this)..go(location.startsWith('/warehouse') ? '/warehouse' : '/home');
    router.push(location);
  }
}
