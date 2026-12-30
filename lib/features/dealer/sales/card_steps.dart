import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/device/id_card/id_card_reader.dart';
import '../../../core/device/phone.dart';
import '../../../core/media/card_camera_page.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/form_parts.dart';

/// Reads the national card of the buyer: what to do, the camera, the chip, and what helps when it is not read.
class CardSteps extends StatefulWidget {
  const CardSteps({super.key, required this.reader, required this.title, required this.header, required this.onRead, this.onByHand, this.failureDetails});

  final IdCardReader reader;
  final String title;

  /// Stays above every step.
  final Widget header;
  final void Function(IdCard card, CardBack back) onRead;

  /// The person types the data, with the photo when there is one. Null where there is nothing to type.
  final ValueChanged<CardBack?>? onByHand;

  /// Something more to show under a failure.
  final Widget Function(IdCardReadingFailed failure)? failureDetails;

  @override
  State<CardSteps> createState() => _CardStepsState();
}

enum _Step { instructions, reading, failed }

class _CardStepsState extends State<CardSteps> {
  _Step _step = _Step.instructions;
  CardBack? _back;
  double _progress = 0;
  IdCardReadingFailed _failure = const IdCardReadingFailed();

  /// Grows with every new reading, so the end of a cancelled one is ignored.
  int _reading = 0;

  /// The place of the NFC differs between phones, so a card that is not found gets another hint.
  static const _patience = Duration(seconds: 8);
  Timer? _waiting;
  bool _notFound = false;

  late final AppLifecycleListener _life = AppLifecycleListener(onResume: _afterSettings);

  @override
  void initState() {
    super.initState();
    _life;
  }

  @override
  void dispose() {
    _life.dispose();
    _waiting?.cancel();
    // A reading left behind would hold the NFC of the phone.
    if (_step == _Step.reading) widget.reader.cancel();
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
    final nfc = await widget.reader.state();
    if (!mounted || reading != _reading) return;
    if (nfc == NfcState.missing) {
      return widget.onByHand == null ? _fail(const IdCardReadingFailed(IdCardProblem.missing)) : widget.onByHand!(_back);
    }
    if (nfc == NfcState.switchedOff) return _fail(const IdCardReadingFailed(IdCardProblem.switchedOff));
    setState(() => _step = _Step.reading);
    _show(0);
    try {
      final card = await widget.reader.read(_back!, onProgress: (value) => mounted && reading == _reading ? _show(value) : null);
      if (mounted && reading == _reading) widget.onRead(card, _back!);
    } on IdCardReadingFailed catch (failure) {
      if (mounted && reading == _reading) _fail(failure);
    }
  }

  void _show(double progress) {
    setState(() {
      _progress = progress;
      _notFound = false;
    });
    _waiting?.cancel();
    if (progress == 0) _waiting = Timer(_patience, () => setState(() => _notFound = true));
  }

  void _fail(IdCardReadingFailed failure) {
    _waiting?.cancel();
    setState(() {
      _failure = failure;
      _step = _Step.failed;
    });
  }

  Future<void> _cancel() async {
    _reading++;
    _waiting?.cancel();
    setState(() => _step = _Step.instructions);
    await widget.reader.cancel();
  }

  /// Back from the settings with NFC switched on, the reading goes on by itself.
  Future<void> _afterSettings() async {
    bool waiting() => mounted && _step == _Step.failed && _failure.problem == IdCardProblem.switchedOff;
    if (waiting() && await widget.reader.state() == NfcState.ready && waiting()) await _read();
  }

  @override
  Widget build(BuildContext context) {
    // Each step has its own buttons. Without the keys «إلغاء» would take over the busy state of the button that started the reading.
    final key = ValueKey(_step);
    return switch (_step) {
      _Step.instructions => AppPage(
          key: key,
          title: widget.title,
          bottom: [AppButton('فتح الكاميرا', icon: AppIcon.scan, onPressed: _openCamera)],
          children: [
            widget.header,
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
          title: widget.title,
          bottom: [AppButton('إلغاء', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: _cancel)],
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(children: [
              widget.header,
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
                      Text(_notFound ? 'لم يجد الهاتف البطاقة بعد. حرّكها ببطء من أعلى ظهر الهاتف إلى وسطه.' : 'أبقِ البطاقة ثابتة على ظهر الهاتف.',
                          textAlign: TextAlign.center, style: AppText.sm.on(AppColors.muted)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      _Step.failed => AppPage(
          key: key,
          title: widget.title,
          bottom: [
            switch (_failure.problem) {
              IdCardProblem.codes => AppButton('إعادة التصوير', icon: AppIcon.scan, onPressed: _openCamera),
              IdCardProblem.switchedOff => const AppButton('فتح إعدادات NFC', onPressed: Phone.openNfcSettings),
              _ => AppButton('إعادة المحاولة', icon: AppIcon.refreshRight, onPressed: _read),
            },
            if (widget.onByHand case final byHand?) AppButton('إدخال البيانات يدوياً', kind: ButtonKind.secondary, onPressed: () async => byHand(_back)),
          ],
          children: [
            widget.header,
            const SizedBox(height: 24),
            CenteredMessage.plain(icon: AppIcon.danger, tone: Tone.danger, title: _failure.problem.title, body: _failure.problem.body),
            if (_failure.problem.checks case final checks when checks.isNotEmpty) NumberedSteps(checks),
            if (widget.failureDetails case final details?) details(_failure),
          ],
        ),
    };
  }
}

/// What the person can do about a card that was not read.
extension on IdCardProblem {
  String get title => switch (this) {
        IdCardProblem.missing => 'لا يوجد NFC في هذا الهاتف',
        IdCardProblem.switchedOff => 'NFC مطفأ في الهاتف',
        IdCardProblem.codes => 'رموز البطاقة غير واضحة',
        IdCardProblem.chip => 'تعذّرت قراءة البطاقة',
        IdCardProblem.noData => 'لا يوجد اسم عربي في الشريحة',
      };

  String get body => switch (this) {
        IdCardProblem.missing => 'استخدم هاتفاً فيه NFC لقراءة شريحة البطاقة.',
        IdCardProblem.switchedOff => 'شغّله حتى تُقرأ شريحة البطاقة:',
        IdCardProblem.codes => 'صوّر ظهر البطاقة مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.chip => 'جرّب مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.noData => 'أدخل البيانات يدوياً، أو تأكد من التالي:',
      };

  List<String> get checks => switch (this) {
        IdCardProblem.missing => const [],
        IdCardProblem.switchedOff => const ['اضغط «فتح إعدادات NFC»', 'شغّل NFC', 'ارجع إلى التطبيق، وتبدأ القراءة وحدها'],
        IdCardProblem.codes => const ['الأسطر الثلاثة أسفل البطاقة كلها داخل الإطار', 'الإضاءة كافية ولا يوجد لمعان على البطاقة', 'الصورة والبطاقة لنفس الشخص'],
        IdCardProblem.chip => const ['NFC مفعّل في الهاتف', 'البطاقة في منتصف أعلى ظهر الهاتف', 'لا يوجد غطاء سميك على الهاتف'],
        IdCardProblem.noData => const ['البطاقة هي البطاقة الوطنية الموحدة', 'البطاقة ليست قريبة من بطاقة أخرى'],
      };
}
