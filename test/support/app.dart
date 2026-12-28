import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/theme/app_theme.dart';
import 'package:hyundai_track/providers.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

/// Shows one page the way the app does: Arabic, right to left, on a phone, with [server] behind it.
Future<void> showPage(WidgetTester tester, FakeServer server, Widget page) async {
  tester.view
    ..physicalSize = const Size(393, 1400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryStore();
  await tester.pumpWidget(ProviderScope(
    // A failed call is shown at once, not tried again.
    retry: (_, _) => null,
    overrides: [sessionStoreProvider.overrideWithValue(store), apiClientProvider.overrideWithValue(clientFor(server, store))],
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
