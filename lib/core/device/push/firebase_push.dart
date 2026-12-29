import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../config.dart';
import 'push_service.dart';

/// Notifications through Firebase Cloud Messaging. Nothing here may stop the app: a phone without Google services, or
/// without a connection at the wrong moment, works without notifications until the next start.
class FirebasePush implements PushService {
  late final _messaging = _connect();

  /// Starting and stopping never run at the same time, so the last one asked for is the one that counts.
  Future<void> _last = Future.value();

  static Future<FirebaseMessaging?> _connect() async {
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: PushConfig.apiKey,
          appId: PushConfig.appId,
          messagingSenderId: PushConfig.senderId,
          projectId: PushConfig.projectId,
        ),
      );
      return FirebaseMessaging.instance;
    } on Exception catch (error) {
      debugPrint('Firebase did not start: $error');
      return null;
    }
  }

  Future<void> _inTurn(Future<void> Function(FirebaseMessaging messaging) work) => _last = _last.then((_) async {
        try {
          if (await _messaging case final messaging?) await work(messaging);
        } on Exception catch (error) {
          debugPrint('Notifications of the phone: $error');
        }
      });

  static bool get _iPhone => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  String get platform => _iPhone ? 'ios' : 'android';

  @override
  Future<void> start() => _inTurn((messaging) async {
        await messaging.requestPermission();
        // Apple gives the iPhone its own address shortly after the first start, and Firebase needs it.
        for (var i = 0; _iPhone && i < 10 && await messaging.getAPNSToken() == null; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        await messaging.register();
      });

  @override
  Future<void> stop() => _inTurn((messaging) => messaging.unregister());

  @override
  Stream<String> get addresses async* {
    if (await _messaging case final messaging?) yield* messaging.onRegistered;
  }

  @override
  Stream<PushMessage> get arrived async* {
    if (await _messaging != null) yield* FirebaseMessaging.onMessage.map(_read);
  }

  @override
  Stream<PushMessage> get opened async* {
    final messaging = await _messaging;
    if (messaging == null) return;
    if (await messaging.getInitialMessage() case final first?) yield _read(first);
    yield* FirebaseMessaging.onMessageOpenedApp.map(_read);
  }

  static PushMessage _read(RemoteMessage message) => PushMessage(
        title: message.notification?.title ?? '',
        body: message.notification?.body ?? '',
        entityType: message.data['entityType'] as String?,
        entityId: message.data['entityId'] as String?,
      );
}
