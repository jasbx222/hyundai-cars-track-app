import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/navigation/router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/push_listener.dart';

class HyundaiTrackApp extends ConsumerWidget {
  const HyundaiTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'هيونداي',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: ref.watch(routerProvider),
        builder: (_, child) => SystemBars(child: PushListener(child: child!)),
      );
}

/// Dark icons in the bars of the phone, for the light pages. A dark page asks for light ones itself.
class SystemBars extends StatelessWidget {
  const SystemBars({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: const Color(0x00000000), systemNavigationBarColor: const Color(0x00000000)),
        child: child,
      );
}
