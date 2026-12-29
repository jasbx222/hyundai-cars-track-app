import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../models/session.dart';
import '../../../providers.dart';
import '../auth_controller.dart';

/// The account type used last on this phone.
final lastAccountTypeProvider = FutureProvider<AccountType?>((ref) async {
  final name = await ref.watch(sessionStoreProvider).readAccountType();
  return AccountType.values.where((type) => type.name == name).firstOrNull;
});

/// Turns true when the opening picture has been seen. Until then the router stays on the splash page.
class SplashSeen extends Notifier<bool> {
  @override
  bool build() => false;

  void done() => state = true;
}

final splashSeenProvider = NotifierProvider<SplashSeen, bool>(SplashSeen.new);

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  late final _dot = Tween(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _motion, curve: const Interval(0.1, 0.2)));
  late final _logo = CurvedAnimation(parent: _motion, curve: const Interval(0.1, 0.35, curve: Curves.easeOutCubic));
  late final _words = CurvedAnimation(parent: _motion, curve: const Interval(0.35, 0.55, curve: Curves.easeOut));
  late final _picture = CurvedAnimation(parent: _motion, curve: const Interval(0.55, 0.8, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    _motion.addStatusListener((status) {
      if (status.isCompleted && mounted) ref.read(splashSeenProvider.notifier).done();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context) || ref.read(splashSeenProvider)) {
        _motion.value = 1;
        ref.read(splashSeenProvider.notifier).done();
      } else {
        _motion.forward();
      }
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = ref.watch(lastAccountTypeProvider).value;
    final problem = switch (ref.watch(authControllerProvider)) { Starting(:final problem) => problem, _ => null };
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(alignment: Alignment.center, children: [
                  FadeTransition(
                    opacity: _dot,
                    child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.onPrimary, shape: BoxShape.circle)),
                  ),
                  FadeTransition(
                    opacity: _logo,
                    child: ScaleTransition(
                      scale: Tween(begin: 260 / 220, end: 1.0).animate(_words),
                      child: Image.asset('assets/images/logo.png', width: 220, semanticLabel: 'هيونداي'),
                    ),
                  ),
                ]),
                _Appearing(
                  motion: _words,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(spacing: 4, children: [
                      Text(type?.appName ?? 'هيونداي العراق', textAlign: TextAlign.center, style: AppText.title.on(AppColors.onPrimary)),
                      Text(type?.slogan ?? 'للتجار وأمناء المخازن', textAlign: TextAlign.center, style: AppText.sm.on(AppColors.onPrimary)),
                    ]),
                  ),
                ),
                _Appearing(
                  motion: _picture,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: AspectRatio(
                      aspectRatio: 342 / 228,
                      child: LayoutBuilder(builder: (_, box) => CarPicture('Santa Fe', width: box.maxWidth, height: box.maxHeight, radius: 16)),
                    ),
                  ),
                ),
                if (problem != null) ...[
                  const SizedBox(height: 24),
                  Text(problem, textAlign: TextAlign.center, style: AppText.sm.on(AppColors.onPrimary)),
                  const SizedBox(height: 12),
                  AppButton('إعادة المحاولة',
                      kind: ButtonKind.secondary,
                      icon: AppIcon.refreshRight,
                      expand: false,
                      onPressed: () => ref.read(authControllerProvider.notifier).start()),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens its space while it fades in, so what is above it moves up smoothly.
class _Appearing extends StatelessWidget {
  const _Appearing({required this.motion, required this.child});

  final Animation<double> motion;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SizeTransition(sizeFactor: motion, alignment: Alignment.topCenter, child: FadeTransition(opacity: motion, child: child));
}
