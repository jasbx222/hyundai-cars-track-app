import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/device/push/push_service.dart';
import '../../core/navigation/router.dart';
import '../../core/refresh.dart';
import '../../core/theme/app_theme.dart';
import '../../models/session.dart';
import '../../providers.dart';
import '../auth/auth_controller.dart';
import '../auth/pages/splash_page.dart';
import '../dealer/dealer_notifications_page.dart';
import '../warehouse/warehouse_notifications_page.dart';

/// Shows the notifications that come while the app is open, and opens the page of the one that was tapped.
class PushListener extends ConsumerStatefulWidget {
  const PushListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushListener> createState() => _PushListenerState();
}

class _PushListenerState extends ConsumerState<PushListener> {
  late final StreamSubscription<PushMessage> _arrived;
  late final StreamSubscription<PushMessage> _opened;

  /// Tapped before the session was checked.
  PushMessage? _waiting;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    _arrived = push.arrived.listen(_show);
    _opened = push.opened.listen((message) {
      _waiting = message;
      _openWaiting();
    });
  }

  @override
  void dispose() {
    _arrived.cancel();
    _opened.cancel();
    super.dispose();
  }

  void _show(PushMessage message) {
    if (ref.read(authControllerProvider) is! SignedIn) return;
    ref.read(dataVersionProvider.notifier).changed();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message.title, style: AppText.label.on(AppColors.onPrimary)),
          Text(message.body, style: AppText.caption.on(AppColors.onPrimary)),
        ]),
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.all(16),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(AppRadius.card)),
        action: SnackBarAction(
          label: 'عرض',
          textColor: AppColors.onPrimary,
          onPressed: () {
            _waiting = message;
            _openWaiting();
          },
        ),
      ));
  }

  void _openWaiting() {
    final message = _waiting;
    final auth = ref.read(authControllerProvider);
    if (message == null || auth is Starting || !ref.read(splashSeenProvider)) return;
    _waiting = null;
    // After signing in it may be another person.
    if (auth is! SignedIn || auth.me.mustChangePassword) return;

    final warehouse = auth.me.accountType == AccountType.warehouse;
    final page = (warehouse ? WarehouseNotificationsPage.routeOf : DealerNotificationsPage.routeOf)(message.entityType, message.entityId);
    final router = ref.read(routerProvider);
    if (router.routerDelegate.currentConfiguration.uri.path == '/start') router.go(warehouse ? '/warehouse' : '/home');
    router.push(page ?? (warehouse ? '/warehouse/notifications' : '/notifications'));
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(authControllerProvider, (_, _) => _openWaiting())
      ..listen(splashSeenProvider, (_, _) => _openWaiting());
    return widget.child;
  }
}
