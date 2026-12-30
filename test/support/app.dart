import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/theme/app_theme.dart';
import 'package:hyundai_track/features/warehouse/warehouse_providers.dart';
import 'package:hyundai_track/models/session.dart';
import 'package:hyundai_track/providers.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

/// Shows one page the way the app does: Arabic, right to left, on a phone, with [server] behind it.
/// [role] is the signed-in account, for pages that need one; [overrides] replace other parts of the app.
Future<void> showPage(WidgetTester tester, FakeServer server, Widget page, {String? role, List<Override> overrides = const []}) async {
  tester.view
    ..physicalSize = const Size(393, 1400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await tester.pumpWidget(ProviderScope(
    // A failed call is shown at once, not tried again.
    retry: (_, _) => null,
    overrides: [
      sessionStoreProvider.overrideWithValue(store),
      apiClientProvider.overrideWithValue(clientFor(server, store)),
      if (role != null) keeperProvider.overrideWithValue(Me.fromJson(me(role: role))),
      ...overrides,
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: page,
    ),
  ));
  await tester.pumpAndSettle();
}

/// Lets the camera, the reading of a picture and the chip do their real work until [shown] appears.
Future<void> waitFor(WidgetTester tester, Finder shown) async {
  for (var i = 0; i < 100 && shown.evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(shown, findsOneWidget);
  await tester.pump(const Duration(seconds: 1));
}
