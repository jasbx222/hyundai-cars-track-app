import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:eid_nfc/eid_nfc.dart' show NfcAvailability;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/device/id_card/nfc_id_card_reader.dart';
import 'package:hyundai_track/main_card_trial.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/made_up_camera.dart';
import 'support/made_up_card.dart';

/// The small app that only reads a card, with a made-up card on a made-up phone.
void main() {
  late File photo;

  setUp(() {
    // The trial deletes the photo, so it gets a copy.
    photo = File('test/support/id_card_back.jpg').copySync('${Directory.systemTemp.createTempSync('card').path}/back.jpg');
    CameraPlatform.instance = MadeUpCamera(photo.path);
  });
  tearDown(() => photo.parent.deleteSync(recursive: true));

  Future<void> waitFor(WidgetTester tester, Finder shown) async {
    for (var i = 0; i < 100 && shown.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    }
    await tester.pump(const Duration(seconds: 1));
    expect(shown, findsOneWidget);
  }

  Future<void> read(WidgetTester tester, MadeUpPhone phone, Finder shown) async {
    await showPage(tester, FakeServer(), CardTrialPage(NfcIdCardReader(driver: phone, pause: Duration.zero)));
    await tester.tap(find.text('فتح الكاميرا'));
    await waitFor(tester, shown);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  }

  testWidgets('shows what the chip holds and keeps no photo', (tester) async {
    await read(tester, MadeUpPhone([MadeUpCard()]), find.text('علي حسن كاظم'));
    expect(find.text('199012345678'), findsOneWidget);
    expect(photo.existsSync(), isFalse);
  });

  testWidgets('says where a reading stopped, without what is on the card, and reads again without the photo', (tester) async {
    await read(tester, MadeUpPhone([for (var i = 0; i < 3; i++) MadeUpCard()..staysFor = 5, MadeUpCard()]), find.text('نسخ السبب التقني'));
    final report = tester.widget<SelectableText>(find.byType(SelectableText)).data!;
    expect(report, allOf(contains('problem: chip'), contains('stopped at'), isNot(contains('199012345678')), isNot(contains('علي'))));
    await tester.tap(find.text('إعادة القراءة'));
    await waitFor(tester, find.text('علي حسن كاظم'));
  });

  testWidgets('says when the phone has no NFC', (tester) async {
    await read(tester, MadeUpPhone([], nfc: NfcAvailability.notSupported), find.text('هذا الهاتف بلا NFC'));
  });
}
