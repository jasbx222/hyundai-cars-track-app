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
