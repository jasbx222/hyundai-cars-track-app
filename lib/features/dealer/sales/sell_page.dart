import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/id_card/id_card_reader.dart';
import '../../../core/media/card_camera_page.dart';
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
import '../../../providers.dart';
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
  CardBack? _back;
  IdCard? _card;
  double _progress = 0;
  IdCardProblem _problem = IdCardProblem.chip;

  /// Grows with every new reading, so the end of a cancelled one is ignored.
  int _reading = 0;

  late final IdCardReader _reader = ref.read(idCardReaderProvider);

  @override
  void dispose() {
    // A reading left behind would hold the NFC of the phone.
    if (_step == _Step.reading) _reader.cancel();
    super.dispose();
  }

  Future<void> _openCamera() async {
    final back = await takeCardBack(context);
    if (back == null || !mounted) return;
    _back = back;
    await _read();
  }

  Future<void> _read() async {
    final reading = ++_reading;
    final nfc = await _reader.state();
    if (!mounted || reading != _reading) return;
    if (nfc == NfcState.missing) return _enterByHand();
    if (nfc == NfcState.switchedOff) return _fail(IdCardProblem.switchedOff);
    setState(() {
      _progress = 0;
      _step = _Step.reading;
    });
    try {
      final card = await _reader.read(_back!, onProgress: (value) => mounted && reading == _reading ? setState(() => _progress = value) : null);
      if (mounted && reading == _reading) {
        setState(() {
          _card = card;
          _step = _Step.form;
        });
      }
    } on IdCardReadingFailed catch (failure) {
      if (mounted && reading == _reading) _fail(failure.problem);
    }
  }

  void _fail(IdCardProblem problem) => setState(() {
        _problem = problem;
        _step = _Step.failed;
      });

  void _enterByHand() => setState(() {
        _card = null;
        _step = _Step.form;
      });

  Future<void> _cancel() async {
    _reading++;
    setState(() => _step = _Step.instructions);
    await _reader.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    final strip = CarStrip(title: 'بيع ${car.title}', chassis: car.chassisNumber);
    // Each step has its own buttons. Without the keys «إلغاء» would take over the busy state of the button that started the reading.
    final key = ValueKey(_step);
    return switch (_step) {
      _Step.instructions => AppPage(
          key: key,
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
          key: key,
          title: 'تسجيل بيع',
          bottom: [AppButton('إلغاء', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: _cancel)],
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(children: [
              strip,
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(spacing: 20, children: [
                      Container(
                        width: 168,
                        height: 168,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.card, shape: BoxShape.circle, border: Border.all(color: AppColors.highlight, width: 10)),
                        child: Text('${(_progress * 100).round()}%', style: AppText.figure.on(AppColors.primary)),
                      ),
                      const Text('جارٍ قراءة البطاقة…', textAlign: TextAlign.center, style: AppText.title),
                      Text('أبقِ البطاقة ثابتة على ظهر الهاتف.', textAlign: TextAlign.center, style: AppText.sm.on(AppColors.muted)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      _Step.failed => AppPage(
          key: key,
          title: 'تسجيل بيع',
          bottom: [
            if (_problem == IdCardProblem.codes)
              AppButton('إعادة التصوير', icon: AppIcon.scan, onPressed: _openCamera)
            else
              AppButton('إعادة المحاولة', icon: AppIcon.refreshRight, onPressed: _read),
            AppButton('إدخال البيانات يدوياً', kind: ButtonKind.secondary, onPressed: () async => _enterByHand()),
          ],
          children: [
            strip,
            const SizedBox(height: 24),
            CenteredMessage.plain(icon: AppIcon.danger, tone: Tone.danger, title: _problem.title, body: _problem.body),
            NumberedSteps(_problem.checks),
          ],
        ),
      _Step.form => SaleForm(
          key: ValueKey(_reading),
          carId: car.id,
          title: car.title,
          chassis: car.chassisNumber,
          onConsignment: car.onConsignment,
          card: _card,
          back: _back?.photo,
          onReadAgain: car.onConsignment ? null : () => setState(() => _step = _Step.instructions),
          onSaved: (id) => context.homeThen('/sales/$id/sent'),
        ),
    };
  }
}

/// What the person can do about a card that was not read.
extension on IdCardProblem {
  String get title => switch (this) {
        IdCardProblem.switchedOff => 'NFC مطفأ في الهاتف',
        IdCardProblem.codes => 'رموز البطاقة غير واضحة',
        IdCardProblem.chip => 'تعذّرت قراءة البطاقة',
        IdCardProblem.noData => 'لا يوجد اسم عربي في الشريحة',
      };

  String get body => switch (this) {
        IdCardProblem.switchedOff => 'شغّله حتى تُقرأ شريحة البطاقة:',
        IdCardProblem.codes => 'صوّر ظهر البطاقة مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.chip => 'جرّب مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.noData => 'أدخل البيانات يدوياً، أو تأكد من التالي:',
      };

  List<String> get checks => switch (this) {
        IdCardProblem.switchedOff => const ['افتح إعدادات الهاتف', 'شغّل NFC', 'ارجع إلى التطبيق واضغط «إعادة المحاولة»'],
        IdCardProblem.codes => const ['الأسطر الثلاثة أسفل البطاقة كلها داخل الإطار', 'الإضاءة كافية ولا يوجد لمعان على البطاقة', 'الصورة والبطاقة لنفس الشخص'],
        IdCardProblem.chip => const ['NFC مفعّل في الهاتف', 'البطاقة في منتصف أعلى ظهر الهاتف', 'لا يوجد غطاء سميك على الهاتف'],
        IdCardProblem.noData => const ['البطاقة هي البطاقة الوطنية الموحدة', 'البطاقة ليست قريبة من بطاقة أخرى'],
      };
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
