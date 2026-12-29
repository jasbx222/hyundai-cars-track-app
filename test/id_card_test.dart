import 'dart:ui' as ui;

import 'package:camera/camera.dart' show XFile;
import 'package:eid_icao/eid_icao.dart' show IcaoDocumentType;
import 'package:eid_icao/testing.dart';
import 'package:eid_nfc/eid_nfc.dart' show NfcAvailability;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/device/id_card/card_codes.dart';
import 'package:hyundai_track/core/device/id_card/chip_files.dart';
import 'package:hyundai_track/core/device/id_card/id_card_reader.dart';
import 'package:hyundai_track/core/device/id_card/nfc_id_card_reader.dart';

import 'support/made_up_card.dart';

/// The whole way of the national card with a made-up photo and a made-up chip: printed lines, opening, files, name and number.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final photo = XFile('test/support/id_card_back.jpg');
  final clear = CardBack(photo, codes: madeUpCodes);

  NfcIdCardReader reader(MadeUpPhone phone) => NfcIdCardReader(driver: phone, pause: Duration.zero);
  Matcher failsWith(IdCardProblem problem) => throwsA(isA<IdCardReadingFailed>().having((failure) => failure.problem, 'problem', problem));

  test('the printed lines are read from the photo', () async => expect(await cardCodesInPhoto(photo), madeUpCodes));

  test('a damaged photo is asked for again', () async {
    final damaged = CardBack(XFile.fromData(Uint8List.fromList([1, 2, 3])));
    await expectLater(reader(MadeUpPhone([])).read(damaged, onProgress: (_) {}), failsWith(IdCardProblem.codes));
  });

  test('a photo without a card has no lines', () async => expect(await cardCodesInPhoto(XFile('assets/cars/tucson.webp')), isNull));

  test('the printed lines are read from the frames of the camera, as Android and iOS give them', () async {
    final codec = await ui.instantiateImageCodec(await photo.readAsBytes());
    final image = (await codec.getNextFrame()).image;
    final (width, height) = (image.width, image.height);
    final pixels = (await image.toByteData())!.buffer.asUint8List();
    final upright = Uint8List.fromList([for (var i = 0; i < pixels.length; i += 4) pixels[i + 1]]);
    // The sensor of an Android phone lies on its side, so the picture has to be turned clockwise to stand.
    final lying = Uint8List(upright.length);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        lying[(width - 1 - x) * height + y] = upright[y * width + x];
      }
    }
    final fromIphone = await findCardCodes(cardImage(width: width, height: height, brightness: upright, bytesPerRow: width, sensorOrientation: 90));
    final fromAndroid = await findCardCodes(cardImage(width: height, height: width, brightness: lying, bytesPerRow: height, sensorOrientation: 90));
    // No check digit covers the name in the third line, and the chip does not need it.
    String opening(String? lines) => lines!.substring(0, 61);
    expect(opening(fromIphone?.text), opening(madeUpCodes));
    expect(opening(fromAndroid?.text), opening(madeUpCodes));
    expect((fromIphone!.isValid, fromAndroid!.isValid), (true, true));
  });

  test('the chip gives the Arabic name and the number', () async {
    final phone = MadeUpPhone([MadeUpCard()]);
    final steps = <double>[];
    final card = await reader(phone).read(clear, onProgress: steps.add);
    expect((card.fullName, card.nationalId), ('علي حسن كاظم', '199012345678'));
    expect(steps, orderedEquals([...steps]..sort()));
    expect(steps.last, 1);
    expect(phone.endings, ['تمت قراءة البطاقة']);
  });

  test('a photo taken by hand is enough', () async {
    final card = await reader(MadeUpPhone([MadeUpCard()])).read(CardBack(photo), onProgress: (_) {});
    expect(card.nationalId, '199012345678');
  });

  test('a chip with tags of its own is understood', () async {
    final card = await reader(MadeUpPhone([MadeUpCard(details: iraqiDetails())])).read(clear, onProgress: (_) {});
    expect((card.fullName, card.nationalId), ('علي حسن كاظم', '199012345678'));
  });

  test('the number comes from the printed lines when the personal file has none', () async {
    final card = await reader(MadeUpPhone([MadeUpCard(details: standardDetails(number: null))])).read(clear, onProgress: (_) {});
    expect(card.nationalId, '199012345678');
  });

  test('a card that moves is waited for again', () async {
    final phone = MadeUpPhone([MadeUpCard()..staysFor = 5, MadeUpCard()]);
    final card = await reader(phone).read(clear, onProgress: (_) {});
    expect(card.fullName, 'علي حسن كاظم');
    expect(phone.waits, 2);
  });

  test('a card that never stays, or never comes, ends the reading', () async {
    final moving = MadeUpPhone([MadeUpCard()..staysFor = 5]);
    await expectLater(reader(moving).read(clear, onProgress: (_) {}), failsWith(IdCardProblem.chip));
    expect(moving.waits, 3);
    await expectLater(reader(MadeUpPhone([])).read(clear, onProgress: (_) {}), failsWith(IdCardProblem.chip));
  });

  test('a cancelled reading does not wait for the card again', () async {
    final phone = MadeUpPhone([MadeUpCard()]);
    final cards = reader(phone);
    await expectLater(cards.read(clear, onProgress: (_) => cards.cancel()), failsWith(IdCardProblem.chip));
    expect(phone.waits, 1);
  });

  test('the photo of another card does not open the chip', () async {
    final other = MadeUpCard(codes: 'IDIRQB123456781199012345678<<<\n9001011M3301018IRQ<<<<<<<<<<<3\nKADHIM<<ALI<HASAN<<<<<<<<<<<<<');
    await expectLater(reader(MadeUpPhone([other])).read(clear, onProgress: (_) {}), failsWith(IdCardProblem.codes));
  });

  test('a chip without an Arabic name is told apart', () async {
    final silent = MadeUpCard(details: standardDetails(name: 'KADHIM<<ALI<HASAN'));
    await expectLater(reader(MadeUpPhone([silent])).read(clear, onProgress: (_) {}), failsWith(IdCardProblem.noData));
  });

  test('a card that follows the standard alone is read too', () async {
    // The simulated card of the package: it opens by PACE or BAC and only gives files that were selected.
    final chip = SimulatedIcaoChip(type: IcaoDocumentType.identityCard, personalNumber: '19901234567');
    final files = await readChipFiles(chip, chip.mrzKey, onProgress: (_) {});
    expect(files.printed, isNotEmpty);
    expect(files.personal, isNotEmpty);
  });

  test('the state of NFC is told', () async {
    expect(await reader(MadeUpPhone([])).state(), NfcState.ready);
    expect(await reader(MadeUpPhone([], nfc: NfcAvailability.disabled)).state(), NfcState.switchedOff);
    expect(await reader(MadeUpPhone([], nfc: NfcAvailability.notSupported)).state(), NfcState.missing);
  });
}
