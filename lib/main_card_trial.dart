import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/device/id_card/card_codes.dart';
import 'core/device/id_card/id_card_reader.dart';
import 'core/device/id_card/nfc_id_card_reader.dart';
import 'core/media/card_camera_page.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_button.dart';
import 'core/widgets/app_icon.dart';
import 'core/widgets/app_page.dart';
import 'core/widgets/form_parts.dart';
import 'core/widgets/surfaces.dart';
import 'features/dealer/sales/card_problem.dart';

/// A small app that only reads a national card, to try real cards and phones before the server is there.
/// It has no server and no sign-in, and keeps nothing.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(MaterialApp(
    title: 'تجربة الهوية',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: CardTrialPage(NfcIdCardReader()),
  ));
}

class CardTrialPage extends StatefulWidget {
  const CardTrialPage(this.reader, {super.key});

  final IdCardReader reader;

  @override
  State<CardTrialPage> createState() => _CardTrialPageState();
}

enum _Step { start, reading, read, failed, missing }

class _CardTrialPageState extends State<CardTrialPage> {
  _Step _step = _Step.start;
  CardBack? _back;
  double _progress = 0;
  IdCard? _card;
  IdCardReadingFailed _failure = const IdCardReadingFailed();
  final _watch = Stopwatch();

  /// Grows with every new reading, so the end of a cancelled one is ignored.
  int _reading = 0;

  Future<void> _openCamera() async {
    final nfc = await widget.reader.state();
    if (!mounted) return;
    if (nfc == NfcState.missing) return setState(() => _step = _Step.missing);
    final back = await takeCardBack(context);
    if (back == null) return;
    String? codes;
    try {
      codes = back.codes ?? await cardCodesInPhoto(back.photo);
    } finally {
      // Only the lines are needed from here on.
      unawaited(File(back.photo.path).delete().then<void>((_) {}, onError: (_) {}));
    }
    if (!mounted) return;
    if (codes == null) return _fail(const IdCardReadingFailed(IdCardProblem.codes));
    _back = CardBack(back.photo, codes: codes);
    await _read();
  }

  Future<void> _read() async {
    final reading = ++_reading;
    bool current() => mounted && reading == _reading;
    final nfc = await widget.reader.state();
    if (!current()) return;
    if (nfc == NfcState.switchedOff) return _fail(const IdCardReadingFailed(IdCardProblem.switchedOff));
    setState(() {
      _progress = 0;
      _step = _Step.reading;
    });
    _watch
      ..reset()
      ..start();
    try {
      final card = await widget.reader.read(_back!, onProgress: (value) {
        if (current()) setState(() => _progress = value);
      });
      if (!current()) return;
      setState(() {
        _card = card;
        _step = _Step.read;
      });
    } on IdCardReadingFailed catch (failure) {
      if (current()) _fail(failure);
    } finally {
      _watch.stop();
    }
  }

  void _fail(IdCardReadingFailed failure) => setState(() {
        _failure = failure;
        _step = _Step.failed;
      });

  Future<void> _cancel() async {
    _reading++;
    setState(() => _step = _Step.start);
    await widget.reader.cancel();
  }

  String get _seconds => (_watch.elapsedMilliseconds / 1000).toStringAsFixed(1);

  /// What to send to whoever repairs the reader. Nothing of the person is in it.
  String get _report => 'problem: ${_failure.problem.name}\ntime: $_seconds s\n${_failure.detail ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(_step);
    AppButton camera(String label, {ButtonKind kind = ButtonKind.primary}) => AppButton(label, kind: kind, icon: AppIcon.scan, onPressed: _openCamera);
    return switch (_step) {
      _Step.start => AppPage(key: key, title: 'تجربة قراءة الهوية', bottom: [camera('فتح الكاميرا')], children: const [
          Notice('للتجربة فقط', body: 'لا يُرسل ولا يُحفظ أي شيء من الهوية', tone: Tone.info, icon: AppIcon.infoCircle),
          NumberedSteps(['شغّل NFC من إعدادات الهاتف', 'صوّر ظهر البطاقة الوطنية', 'قرّب البطاقة من أعلى ظهر الهاتف', 'لا تحرّكها حتى تكتمل القراءة']),
        ]),
      _Step.reading => AppPage(
          key: key,
          title: 'تجربة قراءة الهوية',
          bottom: [AppButton('إلغاء', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: _cancel)],
          children: [
            const SizedBox(height: 80),
            Text('${(_progress * 100).round()}%', textAlign: TextAlign.center, style: AppText.figure.on(AppColors.primary)),
            LinearProgressIndicator(value: _progress),
            const Text('قرّب البطاقة من أعلى ظهر الهاتف', textAlign: TextAlign.center, style: AppText.title),
          ],
        ),
      _Step.read => AppPage(key: key, title: 'قُرئت البطاقة', bottom: [
          camera('تجربة بطاقة ثانية')
        ], children: [
          Notice('اكتملت القراءة خلال $_seconds ثانية', body: 'تأكد أن الاسم والرقم مثل المكتوب على البطاقة', tone: Tone.success, icon: AppIcon.checkCircle),
          Text(_card!.fullName, style: AppText.title),
          Text(_card!.nationalId, textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: AppText.title),
        ]),
      _Step.failed => AppPage(key: key, title: 'لم تُقرأ البطاقة', bottom: [
          if (_failure.problem != IdCardProblem.codes) AppButton('إعادة القراءة', icon: AppIcon.refreshRight, onPressed: _read),
          camera('إعادة التصوير', kind: _failure.problem == IdCardProblem.codes ? ButtonKind.primary : ButtonKind.secondary),
        ], children: [
          Notice(_failure.problem.title, body: _failure.problem.body, tone: Tone.danger),
          NumberedSteps(_failure.problem.checks),
          const Text('السبب التقني (بدون أي معلومة من البطاقة)', style: AppText.label),
          SelectableText(_report, textDirection: TextDirection.ltr, style: AppText.caption),
          AppButton('نسخ السبب التقني', kind: ButtonKind.secondary, onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _report));
            if (context.mounted) showMessage(context, 'نُسخ');
          }),
        ]),
      _Step.missing => AppPage(
          key: key, title: 'لا يوجد NFC', bottom: [camera('إعادة المحاولة')], children: const [Notice('هذا الهاتف بلا NFC', body: 'جرّب من هاتف فيه NFC', tone: Tone.danger)]),
    };
  }
}
