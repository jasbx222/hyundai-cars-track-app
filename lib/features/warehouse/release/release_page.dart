import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../providers.dart';
import 'pick_cars_step.dart';
import 'pick_dealer_step.dart';
import 'invoice_step.dart';
import 'photos_step.dart';
import 'release_draft.dart';

/// Cars leave the warehouse for a dealer: the dealer, the cars, the invoice, then the photos of each car.
class ReleasePage extends ConsumerStatefulWidget {
  const ReleasePage({super.key, this.chassis});

  /// A car that is picked already, when the release starts from its page.
  final String? chassis;

  @override
  ConsumerState<ReleasePage> createState() => _ReleasePageState();
}

class _ReleasePageState extends ConsumerState<ReleasePage> {
  final _draft = ReleaseDraft();

  /// 0 dealer, 1 cars, 2 invoice, then one step of photos for each car.
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _draft.addListener(() => setState(() {}));
    if (widget.chassis case final chassis?) _pick(chassis);
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _pick(String chassis) async {
    try {
      final found = await ref.read(warehouseApiProvider).stock(search: chassis);
      if (mounted && found.items.length == 1 && !_draft.has(found.items.first.id)) _draft.toggle(found.items.first);
    } on ApiException {
      // The keeper can still pick the car in the second step.
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    setState(() => _step++);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() => _step--);
  }

  Future<void> _nextPhotos() async {
    final car = _draft.cars[_step - 3];
    if (car.photos.length < ReleaseDraft.shots.length) {
      final missing = ReleaseDraft.shots.where((shot) => !car.photos.containsKey(shot)).map((shot) => shot.label).join('، ');
      final goOn = await confirm(context,
          title: 'صور ناقصة', body: 'لم تصوّر: $missing. الصور تثبت حالة السيارة قبل خروجها.', action: 'المتابعة بدونها');
      if (!goOn || !mounted) return;
    }
    if (_step - 2 < _draft.cars.length) return _next();
    await _send();
  }

  Future<void> _send() async {
    final (api, files) = (ref.read(warehouseApiProvider), ref.read(filesApiProvider));
    try {
      await _draft.send(api, files);
    } on ApiException catch (error) {
      if (!mounted) return;
      // Without an answer nobody knows whether the cars are out. Sending again is safe: the server releases a car once.
      return showMessage(context, error.isOffline ? '${error.message}. تأكد من «بانتظار التسليم» قبل إعادة المحاولة' : error.message,
          tone: Tone.danger);
    }
    if (!mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    try {
      await _draft.linkPhotos(api);
    } on ApiException {
      // The result page says so and offers to send them again.
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_draft.release != null) return _Released(_draft);
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (popped, _) => popped ? null : _back(),
      child: switch (_step) {
        0 => PickDealerStep(_draft, onNext: _next),
        1 => PickCarsStep(_draft, onNext: _next),
        2 => InvoiceStep(_draft, onNext: _next),
        _ => PhotosStep(_draft, index: _step - 3, key: ValueKey(_step), onNext: _nextPhotos),
      },
    );
  }
}

class _Released extends ConsumerStatefulWidget {
  const _Released(this.draft);

  final ReleaseDraft draft;

  @override
  ConsumerState<_Released> createState() => _ReleasedState();
}

class _ReleasedState extends ConsumerState<_Released> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final release = draft.release!;
    final one = draft.cars.length == 1;
    return AppPage(
      title: '',
      showBack: false,
      bottom: [
        AppButton('عرض مستند النقل', icon: AppIcon.document, onPressed: () async => context.homeThen('/warehouse/documents/${release.documentId}')),
        AppButton('العودة للرئيسية', kind: ButtonKind.secondary, onPressed: () async => context.go('/warehouse')),
      ],
      body: Center(
        child: SingleChildScrollView(
          child: CenteredMessage(
            icon: AppIcon.checkCircle,
            tone: Tone.success,
            title: one ? 'السيارة في الطريق' : 'السيارات في الطريق',
            body: '${carCount(draft.cars.length)} إلى ${draft.dealer!.name}',
            children: [
              if (!draft.photosLinked)
                Column(spacing: 8, children: [
                  const Notice('لم تُحفظ كل الصور', body: 'خرجت السيارات، لكن انقطع الاتصال قبل حفظ صورها'),
                  AppButton('إعادة إرسال الصور', kind: ButtonKind.secondary, icon: AppIcon.refreshRight, onPressed: () async {
                    if (await attempt(context, () => draft.linkPhotos(ref.read(warehouseApiProvider))) && mounted) setState(() {});
                  }),
                ]),
              FactCard(facts: [
                Fact('مستند النقل', release.documentNumber, ltr: true),
                if (draft.carrier case final carrier?) Fact('شركة النقل', carrier.name),
                Fact('السائق', draft.driverName.text.trim()),
                Fact('الفاتورة', draft.invoiceNumber.text.trim(), ltr: true),
                Fact('المجموع', dinarsWithUnit(draft.total)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
