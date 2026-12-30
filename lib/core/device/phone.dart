import 'package:flutter/services.dart';

/// Small things that Flutter does not reach. On Android MainActivity does them; elsewhere nothing happens.
abstract final class Phone {
  static const _channel = MethodChannel('iq.hyundai.hyundai_track/phone');
  static int _awake = 0;

  /// Keeps the screen on until [letSleep]. A phone that sleeps ends the reading of a card and the filming of a car.
  /// Every call needs its own [letSleep], so a page that closes does not end what another one asked for.
  static void keepAwake() {
    if (_awake++ == 0) _call('keepScreenOn', true);
  }

  static void letSleep() {
    if (--_awake == 0) _call('keepScreenOn', false);
  }

  static Future<void> openNfcSettings() => _call('openNfcSettings');

  static Future<void> _call(String method, [Object? argument]) async {
    try {
      await _channel.invokeMethod<void>(method, argument);
    } on MissingPluginException {
      // Not on Android.
    }
  }
}
