import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/widgets/app_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';

void main() {
  testWidgets('a part of the phone that fails is told to the person', (tester) async {
    bool? done;
    await showPage(
      tester,
      FakeServer(),
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
              onPressed: () async => done = await attempt(context, () async => throw PlatformException(code: 'explorer_not_found')), child: const Text('احفظ')),
        ),
      ),
    );
    await tester.tap(find.text('احفظ'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<PlatformException>());
    expect((done, find.text('حدث خطأ غير متوقع، حاول لاحقاً').evaluate().length), (false, 1));
  });
}
