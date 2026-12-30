import 'package:camera/camera.dart' show XFile;
import 'package:flutter/foundation.dart';

/// What the chip of the Iraqi national card holds and the sale needs.
class IdCard {
  const IdCard({required this.fullName, required this.nationalId});

  final String fullName;
  final String nationalId;
}

/// The photo of the back of the card and the three printed lines at its bottom, which open the chip.
class CardBack {
  const CardBack(this.photo, {this.codes});

  final XFile photo;

  /// Null when the camera could not make them out.
  final String? codes;
}

enum NfcState { ready, switchedOff, missing }

enum IdCardProblem {
  /// The phone has no NFC.
  missing,
  switchedOff,

  /// The printed lines cannot be read in the photo, or they belong to another card.
  codes,

  /// No card came near, or it moved away before the end.
  chip,

  /// The chip was read, but it holds no name or number.
  noData,
}

class IdCardReadingFailed implements Exception {
  const IdCardReadingFailed([this.problem = IdCardProblem.chip, this.detail]);

  final IdCardProblem problem;

  /// The technical reason, for whoever repairs the reader. It holds nothing of what is written on the card.
  final String? detail;
}

/// Reads the national card by NFC. The pages know only this, so the reader can change without touching them.
abstract interface class IdCardReader {
  Future<NfcState> state();

  /// Waits for the card and opens its chip with the printed lines. Throws [IdCardReadingFailed].
  Future<IdCard> read(CardBack back, {required ValueChanged<double> onProgress});

  Future<void> cancel();
}
