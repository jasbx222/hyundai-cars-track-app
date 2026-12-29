import 'package:flutter/foundation.dart';

/// Build settings. Set them with `--dart-define`, never in code.
abstract final class AppConfig {
  /// Root of the server, without `/api/v1`. The default reaches the developer's machine from an Android emulator.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:5104');

  /// A build for people must not send passwords and identity photos without encryption.
  static void check() {
    if (kReleaseMode && !apiUrl.startsWith('https://')) throw StateError('A release build needs --dart-define=API_URL=https://…');
  }
}

/// The Firebase app of the company, from its Firebase console. Android and iPhone have their own app id and key.
/// These values are not secret, but they belong to the company, so they come with the build.
abstract final class PushConfig {
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');

  static const isSet = projectId != '' && senderId != '' && appId != '' && apiKey != '';
}
