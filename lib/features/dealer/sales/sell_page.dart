import 'package:camera/camera.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/id_card_reader.dart';
import '../../../core/media/camera_page.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/loading.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../dealer_providers.dart';
import 'sale_form.dart';

/// Sells a car to a buyer. An invoice car starts with the national card, a consignment car with the scans of the identity.
class SellPage extends ConsumerWidget {
  const SellPage(this.carId, {super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(carProvider(carId));
    if (details.value case final value?) {
      if (value.car.status == CarStatus.atDealer) return _Sale(value.car);
      return AppPage(title: 'تسجيل بيع', body: CenteredMessage(title: 'لا يمكن بيع هذه السيارة الآن', body: value.car.status.label));
    }
    return AppPage(title: 'تسجيل بيع', body: AsyncView(details, onRetry: () => ref.invalidate(carProvider(carId)), builder: (_) => const SizedBox.shrink()));
  }
}

enum _Step { instructions, reading, failed, form }

class _Sale extends ConsumerStatefulWidget {
  const _Sale(this.car);

  final Car car;

  @override
  ConsumerState<_Sale> createState() => _SaleState();
}

class _SaleState extends ConsumerState<_Sale> {
  late _Step _step = widget.car.onConsignment ? _Step.form : _Step.instructions;
  XFile? _back;
  IdCard? _card;
  double _progress = 0;

  /// Grows with every new reading, so the end of a cancelled one is ignored.
  int _reading = 0;

  Future<void> _openCamera() async {
    final photo = await takePhoto(context, title: 'تصوير ظهر البطاقة', hint: 'ضع ظهر البطاقة داخل الإطار', cardFrame: true);
    if (photo == null || !mounted) return;
    _back = photo;
    await _read();
  }

  Future<void> _read() async {
    final reader = ref.read(idCardReaderProvider);
    final reading = ++_reading;
    if (!await reader.isAvailable()) {
      if (mounted) setState(() => _step = _Step.form);
      return;
    }
    if (!mounted) return;
    setState(() {
      _progress = 0;
      _step = _Step.reading;
    });
    try {
      final card = await reader.read(_back!, onProgress: (value) => mounted && reading == _reading ? setState(() => _progress = value) : null);
      if (mounted && reading == _reading) {
        setState(() {
          _card = card;
          _step = _Step.form;
        });
      }
    } on IdCardReadingFailed {
      if (mounted && reading == _reading) setState(() => _step = _Step.failed);
    }
  }

  Future<void> _cancel() async {
    _reading++;
    await ref.read(idCardReaderProvider).cancel();
    if (mounted) setState(() => _step = _Step.instructions);
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final strip = CarStrip(title: 'بيع ${car.title}', chassis: car.chassisNumber);
    return switch (_step) {
      _Step.instructions => AppPage(
          title: 'تسجيل بيع',
          bottom: [AppButton('فتح الكاميرا', icon: AppIcon.scan, onPressed: _openCamera)],
          children: [
            strip,
            Container(
              height: 220,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.all(AppRadius.card)),
              child: const Row(mainAxisSize: MainAxisSize.min, spacing: 16, children: [AppIconView(AppIcon.iphone, size: 72), AppIconView(AppIcon.scan, size: 48)]),
            ),
            const Text('اقرأ البطاقة الوطنية للمشتري', textAlign: TextAlign.center, style: AppText.title),
            Text('صوّر ظهر البطاقة ثم قرّبها من الهاتف، وستُعبّأ بيانات المشتري تلقائياً',
                textAlign: TextAlign.center, style: AppText.sm.on(AppColors.muted)),
            const NumberedSteps(['صوّر ظهر البطاقة بالكاميرا', 'قرّب البطاقة من أعلى ظهر الهاتف (NFC)', 'لا تحرّك البطاقة حتى تكتمل القراءة']),
          ],
        ),
      _Step.reading => AppPage(
          title: 'تسجيل بيع',
          bottom: [AppButton('إلغاء', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: _cancel)],
          children: [
            strip,
            const SizedBox(height: 120),
            Center(
              child: SizedBox.square(
                dimension: 168,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(value: _progress, strokeWidth: 10, backgroundColor: AppColors.soft, strokeCap: StrokeCap.round),
                  Center(child: Text('${(_progress * 100).round()}%', style: AppText.figure.on(AppColors.primary))),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            const Text('جارٍ قراءة البطاقة…', textAlign: TextAlign.center, style: AppText.title),
            Text('أبقِ البطاقة ثابتة على ظهر الهاتف.', textAlign: TextAlign.center, style: AppText.sm.on(AppColors.muted)),
          ],
        ),
      _Step.failed => AppPage(
          title: 'تسجيل بيع',
          bottom: [
            AppButton('إعادة المحاولة', icon: AppIcon.refreshRight, onPressed: _read),
            AppButton('إدخال البيانات يدوياً', kind: ButtonKind.secondary, onPressed: () async => setState(() => _step = _Step.form)),
          ],
          children: [
            strip,
            const CenteredMessage(icon: AppIcon.danger, tone: Tone.danger, title: 'تعذّرت قراءة البطاقة', body: 'جرّب مرة ثانية بعد التأكد من التالي:'),
            const NumberedSteps(['NFC مفعّل في الهاتف', 'البطاقة في منتصف أعلى ظهر الهاتف', 'لا يوجد غطاء سميك على الهاتف']),
          ],
        ),
      _Step.form => SaleForm(
          key: ValueKey(_reading),
          carId: car.id,
          title: car.title,
          chassis: car.chassisNumber,
          onConsignment: car.onConsignment,
          card: _card,
          back: _back,
          onReadAgain: car.onConsignment ? null : () => setState(() => _step = _Step.instructions),
          onSaved: (id) => context.homeThen('/sales/$id'),
        ),
    };
  }
}

/// Changes a sale that the sales department sent back.
class CorrectSalePage extends ConsumerWidget {
  const CorrectSalePage(this.saleId, {super.key});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sale = ref.watch(saleProvider(saleId));
    if (sale.value case final value?) {
      return SaleForm(
        carId: value.carId,
        title: value.title,
        chassis: value.chassisNumber,
        onConsignment: value.isConsignment,
        previous: value,
        onSaved: (_) => context.pop(),
      );
    }
    return AppPage(title: 'تعديل الطلب', body: AsyncView(sale, onRetry: () => ref.invalidate(saleProvider(saleId)), builder: (_) => const SizedBox.shrink()));
  }
}
