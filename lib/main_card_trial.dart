import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/device/id_card/id_card_reader.dart';
import 'core/device/id_card/nfc_id_card_reader.dart';
import 'core/media/photo_files.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_button.dart';
import 'core/widgets/app_icon.dart';
import 'core/widgets/app_page.dart';
import 'core/widgets/surfaces.dart';
import 'features/dealer/sales/card_steps.dart';

/// A small app that only reads a national card, with the same screens as the sale, to try real cards and phones before the
/// server is there. It has no server and no sign-in, and keeps nothing.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  deleteOldPhotos();
  runApp(MaterialApp(
    title: 'تجربة الهوية',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (_, child) => SystemBars(child: child!),
    home: CardTrialPage(NfcIdCardReader()),
  ));
}

class CardTrialPage extends StatefulWidget {
  const CardTrialPage(this.reader, {super.key});

  final IdCardReader reader;

  @override
  State<CardTrialPage> createState() => _CardTrialPageState();
}

class _CardTrialPageState extends State<CardTrialPage> {
  late final _reader = _TrialReader(widget.reader);
  IdCard? _card;

  @override
  Widget build(BuildContext context) {
    final card = _card;
    if (card == null) {
      return CardSteps(
        reader: _reader,
        title: 'تجربة قراءة الهوية',
        header: const Notice('للتجربة فقط', body: 'لا يُرسل ولا يُحفظ أي شيء من الهوية', tone: Tone.info, icon: AppIcon.infoCircle),
        onRead: (card, _) => setState(() => _card = card),
        failureDetails: (failure) => _Report('problem: ${failure.problem.name}\ntime: ${_reader.seconds} s\n${failure.detail ?? ''}'.trim()),
      );
    }
    return AppPage(
      title: 'قُرئت البطاقة',
      bottom: [AppButton('تجربة بطاقة ثانية', icon: AppIcon.scan, onPressed: () async => setState(() => _card = null))],
      children: [
        Notice('اكتملت القراءة خلال ${_reader.seconds} ثانية', body: 'تأكد أن الاسم والرقم مثل المكتوب على البطاقة', tone: Tone.success, icon: AppIcon.checkCircle),
        Text(card.fullName, style: AppText.title),
        Text(card.nationalId, textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: AppText.title),
      ],
    );
  }
}

/// What to send to whoever repairs the reader. Nothing of the person is in it.
class _Report extends StatelessWidget {
  const _Report(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        const Text('السبب التقني (بدون أي معلومة من البطاقة)', style: AppText.label),
        SelectableText(text, textDirection: TextDirection.ltr, style: AppText.caption),
        AppButton('نسخ السبب التقني', kind: ButtonKind.secondary, onPressed: () async {
          await Clipboard.setData(ClipboardData(text: text));
          if (context.mounted) showMessage(context, 'نُسخ');
        }),
      ]);
}

/// Measures the reading and deletes the photo after it: only the printed lines are needed to try again.
class _TrialReader implements IdCardReader {
  _TrialReader(this._reader);

  final IdCardReader _reader;
  final _watch = Stopwatch();

  String get seconds => (_watch.elapsedMilliseconds / 1000).toStringAsFixed(1);

  @override
  Future<NfcState> state() => _reader.state();

  @override
  Future<IdCard> read(CardBack back, {required ValueChanged<double> onProgress}) async {
    _watch
      ..reset()
      ..start();
    try {
      return await _reader.read(back, onProgress: onProgress);
    } finally {
      _watch.stop();
      await deletePhotos([back.photo]);
    }
  }

  @override
  Future<void> cancel() => _reader.cancel();
}
