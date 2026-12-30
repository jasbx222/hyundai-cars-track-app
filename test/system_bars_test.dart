import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/app.dart';
import 'package:hyundai_track/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the clock of the phone can be read again after a dark page', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      builder: (_, child) => SystemBars(child: child!),
      home: const Scaffold(),
    ));
    Brightness? icons() => SystemChrome.latestStyle?.statusBarIconBrightness;
    expect(icons(), Brightness.dark);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const AnnotatedRegion(value: SystemUiOverlayStyle.light, child: Scaffold())));
    await tester.pumpAndSettle();
    expect(icons(), Brightness.light);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(icons(), Brightness.dark);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
