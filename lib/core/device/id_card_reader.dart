import 'package:camera/camera.dart' show XFile;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the chip of the Iraqi national card holds and the sale needs.
class IdCard {
  const IdCard({required this.fullName, required this.nationalId});

  final String fullName;
  final String nationalId;
}

class IdCardReadingFailed implements Exception {
  const IdCardReadingFailed();
}

/// Reads the national card by NFC. The pages know only this, so the reader can change without touching them.
abstract interface class IdCardReader {
  /// False when the phone has no NFC, or it is switched off, or the app has no reader yet.
  Future<bool> isAvailable();

  /// Opens the chip with the codes in the photo of the back of the card. Throws [IdCardReadingFailed].
  Future<IdCard> read(XFile back, {required ValueChanged<double> onProgress});

  Future<void> cancel();
}

/// Until a reader is added, the dealer types the name and the number and the server is told that no card was read.
class NoIdCardReader implements IdCardReader {
  const NoIdCardReader();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<IdCard> read(XFile back, {required ValueChanged<double> onProgress}) => throw const IdCardReadingFailed();

  @override
  Future<void> cancel() async {}
}

final idCardReaderProvider = Provider<IdCardReader>((ref) => const NoIdCardReader());
