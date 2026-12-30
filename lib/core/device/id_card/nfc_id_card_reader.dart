import 'package:eid_icao/eid_icao.dart';
import 'package:eid_nfc/eid_nfc.dart';
import 'package:flutter/foundation.dart';

import '../phone.dart';
import 'card_codes.dart';
import 'chip_files.dart';
import 'id_card_reader.dart';

/// Reads the chip through the NFC of the phone.
class NfcIdCardReader implements IdCardReader {
  NfcIdCardReader({this.driver, this.pause = const Duration(milliseconds: 600)});

  /// Replaced in tests by a phone that holds a made-up card.
  final NfcDriver? driver;

  /// Time to put the card back after it moved.
  final Duration pause;

  /// Grows with every reading and every cancel, so a cancelled reading does not wait for the card again.
  int _reading = 0;

  /// A card that moves is waited for again. The iPhone shows its own page for each wait, so there the person decides.
  static int get _tries => defaultTargetPlatform == TargetPlatform.iOS ? 1 : 3;

  @override
  Future<NfcState> state() async {
    if (kIsWeb) return NfcState.missing;
    return switch (await NfcTransport.availability(driver: driver)) {
      NfcAvailability.available => NfcState.ready,
      NfcAvailability.disabled => NfcState.switchedOff,
      NfcAvailability.notSupported => NfcState.missing,
    };
  }

  @override
  Future<IdCard> read(CardBack back, {required ValueChanged<double> onProgress}) async {
    Phone.keepAwake();
    try {
      return await _read(back, onProgress);
    } finally {
      Phone.letSleep();
    }
  }

  Future<IdCard> _read(CardBack back, ValueChanged<double> onProgress) async {
    final reading = ++_reading;
    final String? codes;
    try {
      codes = back.codes ?? await cardCodesInPhoto(back.photo);
    } on Exception catch (error) {
      throw IdCardReadingFailed(IdCardProblem.codes, 'photo: ${error.runtimeType}');
    }
    if (codes == null) throw const IdCardReadingFailed(IdCardProblem.codes);
    final IcaoAccessKey key;
    try {
      key = IcaoAccessKey.fromMrz(codes);
    } on FormatException {
      throw const IdCardReadingFailed(IdCardProblem.codes);
    }
    for (var left = _tries; ; left--) {
      final NfcTransport chip;
      try {
        chip = await NfcTransport.connect(
          driver: driver,
          pollTimeout: const Duration(seconds: 30),
          iosMessage: 'قرّب البطاقة من أعلى ظهر الهاتف ولا تحرّكها',
        );
      } on Exception catch (error) {
        // Nobody brought a card, or the person gave up.
        throw IdCardReadingFailed(IdCardProblem.chip, 'NFC: ${_reason(error)}');
      }
      try {
        final card = await _readChip(chip, key, onProgress);
        await _finish(chip);
        return card;
      } on IdCardReadingFailed catch (failure) {
        await _finish(chip, failed: true);
        if (failure.problem != IdCardProblem.chip || left <= 1 || reading != _reading) rethrow;
        await Future<void>.delayed(pause);
        if (reading != _reading) rethrow;
        onProgress(0);
      }
    }
  }

  Future<IdCard> _readChip(NfcTransport chip, IcaoAccessKey key, ValueChanged<double> onProgress) async {
    final ChipFiles files;
    var done = 0.0;
    Object? first;
    String detail(Object error) => [
          'stopped at ${(done * 100).round()}%',
          if (first case final first?) 'first way: ${_reason(first)}',
          'last way: ${_reason(error)}',
        ].join('\n');
    try {
      files = await readChipFiles(chip, key, onSecondWay: (error) => first = error, onProgress: (value) {
        if (value <= done) return;
        onProgress(done = value);
        chip.setIosMessage('جارٍ قراءة البطاقة… ${(value * 100).round()}%');
      });
    } on IcaoAccessException catch (error) {
      throw IdCardReadingFailed(error.reason == IcaoAccessFailure.wrongKey ? IdCardProblem.codes : IdCardProblem.chip, detail(error));
    } on Exception catch (error) {
      throw IdCardReadingFailed(IdCardProblem.chip, detail(error));
    }
    return idCardOf(files) ?? (throw IdCardReadingFailed(IdCardProblem.noData, fieldsOf(files)));
  }

  /// The text of a [FormatException] can quote the card, so only its message is taken.
  static String _reason(Object error) => error is FormatException ? 'format: ${error.message}' : '${error.runtimeType}: $error';

  Future<void> _finish(NfcTransport chip, {bool failed = false}) async {
    try {
      await chip.finish(iosMessage: failed ? null : 'تمت قراءة البطاقة', iosError: failed ? 'تعذّرت قراءة البطاقة' : null);
    } on CardTransportException {
      // The phone had already ended the session.
    }
  }

  @override
  Future<void> cancel() async {
    _reading++;
    try {
      await NfcTransport.cancel();
    } on CardTransportException {
      // There was no session to end.
    }
  }
}
