import 'dart:convert';
import 'dart:typed_data';

import 'package:eid_icao/eid_icao.dart';
// Not exported by the package, so pubspec.yaml pins its exact version.
// ignore_for_file: implementation_imports
import 'package:eid_icao/src/bac.dart';
import 'package:eid_icao/src/tlv.dart';
import 'package:flutter/foundation.dart';

import 'id_card_reader.dart';

/// The two files of the chip that the sale needs: DG1, the printed lines, and DG11, the Arabic name.
typedef ChipFiles = ({Uint8List printed, Uint8List personal});

/// Opens the chip and reads its files.
///
/// Iraqi cards are known to answer when a file is read by its short number, without selecting it first, so that comes first.
/// The way of the standard, which also knows the newer key agreement (PACE), is the second try; [onSecondWay] gets the reason.
///
/// The signature of the chip is not checked: the certificate of the issuer is not public, and without it a check proves
/// nothing. The server therefore keeps the result as reported by the phone.
Future<ChipFiles> readChipFiles(CardTransport chip, IcaoAccessKey key, {required ValueChanged<double> onProgress, ValueChanged<Object>? onSecondWay}) async {
  if (key is IcaoMrzKey) {
    try {
      return await _readByShortNumber(chip, key, onProgress);
    } on IcaoAccessException catch (error) {
      if (error.reason == IcaoAccessFailure.wrongKey) rethrow;
      onSecondWay?.call(error);
    } on CardException catch (error) {
      onSecondWay?.call(error);
    } on IcaoSecureMessagingException catch (error) {
      onSecondWay?.call(error);
    } on FormatException catch (error) {
      onSecondWay?.call(error);
    }
  }
  final document = await IcaoReader(chip).read(
    access: key,
    parts: const {IcaoPart.personalDetails},
    acceptExpired: true,
    verifySignatures: false,
    showPrivateData: true,
    onProgress: onProgress,
  );
  return (printed: document.dataGroups[IcaoDataGroup.dg1]!, personal: document.dataGroups[IcaoDataGroup.dg11] ?? Uint8List(0));
}

Future<ChipFiles> _readByShortNumber(CardTransport transport, IcaoMrzKey key, ValueChanged<double> onProgress) async {
  final open = CardChannel(transport);
  await open.expect(CommandApdu(0x00, 0xA4, 0x04, 0x0C, data: IcaoReader.applicationAid), 'SELECT APPLICATION');
  onProgress(0.1);
  final secured = CardChannel(await performBac(open, key));
  onProgress(0.4);
  final printed = await _file(secured, 0x01, (part) => onProgress(0.4 + part * 0.25));
  final personal = await _file(secured, 0x0B, (part) => onProgress(0.65 + part * 0.35));
  return (printed: printed, personal: personal);
}

Future<Uint8List> _file(CardChannel chip, int shortNumber, ValueChanged<double> onProgress) async {
  // The top bit of the first byte says that the rest of it is the number of the file.
  final head = await chip.expect(CommandApdu(0x00, 0xB0, 0x80 | shortNumber, 0x00, le: 8), 'READ FILE $shortNumber');
  final size = Tlv.encodedSize(head);
  if (size == null || size > 0x7FFF) throw const FormatException('Unexpected file size');
  final content = BytesBuilder(copy: false)..add(head);
  while (content.length < size) {
    final (offset, left) = (content.length, size - content.length);
    // The largest part whose protected answer still fits a short command.
    final part = await chip.readBinary(offset: offset, length: left < 0xDF ? left : 0xDF);
    if (part.isEmpty) throw const FormatException('The file is cut short');
    content.add(part);
    onProgress(content.length / size);
  }
  return Uint8List.sublistView(content.takeBytes(), 0, size);
}

final _arabicWords = RegExp(r'[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF]+(?: +[\u0600-\u06FF\uFB50-\uFDFF\uFE70-\uFEFF]+)*');
final _twelveDigits = RegExp(r'(?<!\d)\d{12}(?!\d)');

/// The Arabic name and the twelve digits of the national number, or null when one of them is missing.
IdCard? idCardOf(ChipFiles files) {
  final texts = _texts(files.personal);
  String? name;
  String? number;
  try {
    final details = IcaoPersonalDetails.parse(files.personal);
    // The standard writes the family name first, then two fillers; people are named the other way round.
    name = [details.firstNames, details.lastName].nonNulls.where((part) => part.isNotEmpty).join(' ');
    number = details.personalNumber;
  } on FormatException {
    // The fields are then searched one by one, as for a card that does not use the tags of the standard.
  }
  if (name == null || !_arabicWords.hasMatch(name)) name = texts.map((text) => _arabicWords.firstMatch(text)?[0]).nonNulls.firstOrNull;
  final numbers = [?number, ...texts, ..._printedExtras(files.printed)].map((text) => _twelveDigits.firstMatch(text)?[0]).nonNulls;
  if (name == null || numbers.isEmpty) return null;
  return IdCard(fullName: name.trim().replaceAll(RegExp(r'\s+'), ' '), nationalId: numbers.first);
}

/// The tags and sizes of what the chip holds, without what is written there.
String fieldsOf(ChipFiles files) {
  String fields(Uint8List file) {
    try {
      return Tlv.parse(file).children.map((field) => '${field.tag.toRadixString(16)}(${field.value.length})').join(' ');
    } on FormatException {
      return 'not readable';
    }
  }

  return 'DG1 ${files.printed.length} bytes: ${fields(files.printed)}\nDG11 ${files.personal.length} bytes: ${fields(files.personal)}';
}

/// The value of every field of DG11 as text, whatever its tag is.
List<String> _texts(Uint8List file) {
  String text(List<int> bytes) => utf8.decode(bytes, allowMalformed: true).replaceAll('<', ' ');
  try {
    return [for (final field in Tlv.parse(file).children) text(field.value)];
  } on FormatException {
    return [text(file)];
  }
}

/// The free parts of the printed lines, where some states write the national number.
List<String> _printedExtras(Uint8List file) {
  try {
    final lines = Tlv.parse(file).child(0x5F1F);
    if (lines == null) return const [];
    final mrz = IcaoMrz.parse(ascii.decode(lines.value));
    return [mrz.optionalData, mrz.optionalData2];
  } on FormatException {
    return const [];
  }
}
