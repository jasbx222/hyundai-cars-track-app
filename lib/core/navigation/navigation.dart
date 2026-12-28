import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

extension AppNavigation on BuildContext {
  /// Opens a page with only the home page behind it, so the finished form cannot be sent twice by going back.
  void homeThen(String location) {
    final router = GoRouter.of(this)..go('/home');
    router.push(location);
  }
}
