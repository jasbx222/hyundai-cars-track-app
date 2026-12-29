// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:eid_icao/eid_icao.dart';
import 'package:eid_icao/src/bytes.dart';
import 'package:eid_icao/src/crypto/cipher.dart';
import 'package:eid_icao/src/tlv.dart';
import 'package:eid_nfc/eid_nfc.dart';

/// The printed lines of id_card_back.jpg, a card that does not exist.
const madeUpCodes = 'IDIRQA123456784199012345678<<<\n9001011M3301018IRQ<<<<<<<<<<<7\nKADHIM<<ALI<HASAN<<<<<<<<<<<<<';

Uint8List _utf8(String text) => Uint8List.fromList(utf8.encode(text));

/// DG11 as the standard describes it.
Uint8List standardDetails({String name = 'كاظم<<علي<حسن', String? number = '199012345678'}) => tlv(0x6B, [
      ...tlv(0x5C, const [0x5F, 0x0E, 0x5F, 0x10]),
      ...tlv(0x5F0E, _utf8(name)),
      if (number != null) ...tlv(0x5F10, _utf8(number)),
    ]);

/// DG11 with tags of its own, as some Iraqi cards were seen to have.
Uint8List iraqiDetails() => tlv(0x6B, [...tlv(0x44, _utf8('علي<حسن<كاظم')), ...tlv(0x2E, _utf8('199012345678')), ...tlv(0x38, _utf8('بغداد'))]);

/// The chip of a card, in memory, opened by its printed lines as real ones are (BAC). It checks every command it gets.
class MadeUpCard {
  MadeUpCard({Uint8List? details, this.codes = madeUpCodes, this.selectsFiles = false})
      : _files = {0x01: tlv(0x61, tlv(0x5F1F, ascii.encode(codes.replaceAll('\n', '')))), 0x0B: details ?? standardDetails()};

  final String codes;

  /// Iraqi cards give a file by its short number and may refuse to select it first.
  final bool selectsFiles;
  final Map<int, Uint8List> _files;

  /// Answers left before the card moves away; null when it stays.
  int? staysFor;

  static const _cipher = SymmetricCipher.tripleDes;
  Uint8List? _challenge;
  Uint8List? _file;
  Uint8List? _encryptionKey;
  Uint8List? _macKey;
  Uint8List _counter = Uint8List(8);

  Future<Uint8List> transmit(Uint8List bytes) async {
    if (staysFor case final left?) {
      if (left == 0) throw const CardTransportException('The card moved');
      staysFor = left - 1;
    }
    final command = CommandApdu.parse(bytes);
    if (command.cla & 0x0C == 0x0C) return _secured(command);
    _encryptionKey = _macKey = _file = null;
    switch (command.ins) {
      case 0xA4 when command.p1 == 0x04 && sameBytes(command.data, IcaoReader.applicationAid):
        return _status(0x9000);
      case 0x84:
        return concat([_challenge = randomBytes(8), _status(0x9000)]);
      case 0x82:
        return _authenticate(command);
      default:
        return _status(0x6A82);
    }
  }

  Uint8List _authenticate(CommandApdu command) {
    final seed = (IcaoAccessKey.fromMrz(codes) as IcaoMrzKey).bacSeed;
    final (key, macKey) = (_cipher.deriveKey(seed, 1), _cipher.deriveKey(seed, 2));
    final cryptogram = command.data.sublist(0, 32);
    if (!sameBytes(_cipher.macPadded(macKey, cryptogram), command.data.sublist(32))) return _status(0x6300);
    final plain = _cipher.decrypt(key, cryptogram);
    if (!sameBytes(plain.sublist(8, 16), _challenge!)) return _status(0x6300);
    final part = randomBytes(16);
    final answer = _cipher.encrypt(key, concat([_challenge!, plain.sublist(0, 8), part]));
    final session = xorBytes(plain.sublist(16), part);
    _encryptionKey = _cipher.deriveKey(session, 1);
    _macKey = _cipher.deriveKey(session, 2);
    _counter = concat([_challenge!.sublist(4), plain.sublist(4, 8)]);
    return concat([answer, _cipher.macPadded(macKey, answer), _status(0x9000)]);
  }

  Uint8List _secured(CommandApdu command) {
    final macKey = _macKey;
    if (macKey == null) return _status(0x6988);
    _count();
    final objects = {for (final object in Tlv.parseAll(command.data)) object.tag: object};
    final signed = concat([_counter, pad([command.cla, command.ins, command.p1, command.p2], 8), for (final tag in [0x87, 0x97]) ?objects[tag]?.encoded]);
    if (!sameBytes(_cipher.macPadded(macKey, signed), objects[0x8E]!.value)) return _status(0x6988);
    final hidden = objects[0x87]?.value;
    final data = hidden == null ? Uint8List(0) : unpad(_cipher.decrypt(_encryptionKey!, hidden.sublist(1)));
    final length = objects[0x97]?.value.single ?? 0;

    var answer = Uint8List(0);
    var status = 0x9000;
    if (command.ins == 0xA4) {
      _file = selectsFiles ? _files[data.last] : null;
      if (_file == null) status = 0x6A82;
    } else {
      var offset = command.p1 << 8 | command.p2;
      if (command.p1 & 0x80 != 0) {
        _file = selectsFiles ? null : _files[command.p1 & 0x1F];
        offset = command.p2;
      }
      final file = _file;
      // As the real ones do, it gives nothing when more is asked for than the file has.
      if (file == null || offset + length > file.length) {
        status = 0x6A82;
      } else {
        answer = file.sublist(offset, offset + length);
      }
    }

    _count();
    final body = concat([
      if (answer.isNotEmpty) tlv(0x87, [0x01, ..._cipher.encrypt(_encryptionKey!, pad(answer, 8))]),
      tlv(0x99, _status(status)),
    ]);
    return concat([body, tlv(0x8E, _cipher.macPadded(macKey, concat([_counter, body]))), _status(status)]);
  }

  void _count() {
    for (var i = _counter.length - 1; i >= 0; i--) {
      _counter[i] = (_counter[i] + 1) & 0xFF;
      if (_counter[i] != 0) return;
    }
  }

  static Uint8List _status(int word) => Uint8List.fromList([word >> 8, word & 0xFF]);
}

/// A phone on whose back the cards of [cards] are put, one at each wait. The last one stays.
class MadeUpPhone implements NfcDriver {
  MadeUpPhone(this.cards, {this.nfc = NfcAvailability.available, this.waitsForever = false});

  final List<MadeUpCard> cards;
  final NfcAvailability nfc;

  /// No card comes until the reading is cancelled.
  final bool waitsForever;
  final _stopped = Completer<NfcTag>();
  int waits = 0;
  final endings = <String?>[];

  MadeUpCard get _card => cards[waits <= cards.length ? waits - 1 : cards.length - 1];

  @override
  Future<NfcAvailability> availability() async => nfc;

  @override
  Future<NfcTag> poll({required Duration timeout, required String iosMessage, Duration? androidPresenceCheckDelay}) async {
    waits++;
    if (waitsForever) return _stopped.future;
    if (cards.isEmpty) throw const CardTransportException('No card came');
    return const NfcTag(id: '08AABBCC', isIsoDep: true);
  }

  @override
  Future<Uint8List> transceive(Uint8List command, Duration timeout) => _card.transmit(command);

  @override
  Future<void> finish({String? iosMessage, String? iosError}) async {
    endings.add(iosError ?? iosMessage);
    if (waitsForever && !_stopped.isCompleted) _stopped.completeError(const CardTransportException('Stopped'));
  }

  @override
  Future<void> setIosMessage(String message) async {}
}
