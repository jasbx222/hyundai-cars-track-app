import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);

  final String message;
}

/// Where the phone says it is. The server keeps it as reported by the phone, not as proven.
abstract interface class Locator {
  /// Throws [LocationUnavailable].
  Future<({double latitude, double longitude})> current();
}

class PhoneLocator implements Locator {
  const PhoneLocator();

  @override
  Future<({double latitude, double longitude})> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw const LocationUnavailable('شغّل خدمة الموقع في الهاتف ثم أعد المحاولة');
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      throw const LocationUnavailable('اسمح للتطبيق باستخدام الموقع من إعدادات الهاتف ثم أعد المحاولة');
    }
    try {
      final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)));
      return (latitude: position.latitude, longitude: position.longitude);
    } on Exception {
      throw const LocationUnavailable('تعذّر تحديد الموقع، جرّب في مكان مكشوف');
    }
  }
}

final locatorProvider = Provider<Locator>((ref) => const PhoneLocator());
