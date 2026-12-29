import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/features/dealer/inventory/record_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';
import 'support/made_up_camera.dart';

void main() {
  late MadeUpCamera camera;
  Recording? film;

  setUp(() {
    CameraPlatform.instance = camera = MadeUpCamera('test/support/id_card_back.jpg');
    film = null;
  });

  Future<void> open(WidgetTester tester) async {
    await showPage(
      tester,
      FakeServer(),
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => film = await Navigator.push<Recording>(
                context, MaterialPageRoute(builder: (_) => const RecordPage(chassis: 'KMHJ3814GRU482913', code: 'PJ7Z', latitude: 33.3, longitude: 44.4))),
            child: const Text('افتح'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('وجّه الكاميرا على رقم الشاصي'), findsOneWidget);
  }

  testWidgets('the film ends only after the three parts', (tester) async {
    await open(tester);
    await tester.tap(find.text('إيقاف التصوير'));
    await tester.pump();
    expect(find.text('بقي تصوير: حول السيارة، الرمز'), findsOneWidget);
    expect(find.text('امشِ حول السيارة ببطء'), findsOneWidget);

    await tester.tap(find.text('الرمز'));
    await tester.pump();
    expect(find.text('PJ7Z'), findsOneWidget);
    await tester.tap(find.text('إيقاف التصوير'));
    await tester.pumpAndSettle();
    expect((film?.latitude, camera.films), (33.3, 1));
  });

  group('after two minutes', () {
    testWidgets('a film with every part is kept', (tester) async {
      await open(tester);
      await tester.tap(find.text('حول السيارة'));
      await tester.tap(find.text('الرمز'));
      await tester.pump(const Duration(seconds: 100));
      expect(find.byType(RecordPage), findsOneWidget);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(film?.seconds, 120);
    });

    testWidgets('a film without the code is not sent', (tester) async {
      await open(tester);
      await tester.tap(find.text('حول السيارة'));
      await tester.pump(const Duration(seconds: 121));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('انتهى وقت الفيديو وبقي تصوير: الرمز. صوّر من جديد'), findsOneWidget);
      expect((film, find.byType(RecordPage).evaluate().length), (null, 0));
    });
  });
}
