import 'dart:ui' as ui;

import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_field.dart';
import 'app_icon.dart';
import 'app_page.dart';

/// A name and a signature drawn with the finger, as a PNG.
Future<({String name, XFile image})?> askForSignature(BuildContext context, {required String name}) => showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      // Dragging draws, so it must not close the sheet.
      enableDrag: false,
      builder: (_) => _SignatureSheet(name),
    );

class _SignatureSheet extends StatefulWidget {
  const _SignatureSheet(this.name);

  final String name;

  @override
  State<_SignatureSheet> createState() => _SignatureSheetState();
}

class _SignatureSheetState extends State<_SignatureSheet> {
  static const _size = Size(600, 240);
  late final _name = TextEditingController(text: widget.name);
  final _lines = <List<Offset>>[];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_name.text.trim().isEmpty) return showMessage(context, 'اكتب اسم الموقّع', tone: Tone.danger);
    if (_lines.fold(0, (sum, line) => sum + line.length) < 5) return showMessage(context, 'ارسم التوقيع داخل المربع', tone: Tone.danger);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..drawColor(Colors.white, BlendMode.src);
    _Ink(_lines).paint(canvas, _size);
    final image = await recorder.endRecording().toImage(_size.width.toInt(), _size.height.toInt());
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    image.dispose();
    if (mounted) Navigator.pop(context, (name: _name.text.trim(), image: XFile.fromData(bytes, mimeType: 'image/png', name: 'signature.png')));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              Row(children: [
                const Expanded(child: Text('توقيع المستند', style: AppText.title)),
                HeaderButton(AppIcon.closeX, label: 'إغلاق', onPressed: () => Navigator.pop(context)),
              ]),
              const SizedBox(height: 4),
              AppField(label: 'اسم الموقّع *', controller: _name, maxLength: 200),
              Semantics(
                label: 'مربع التوقيع',
                child: AspectRatio(
                  aspectRatio: _size.aspectRatio,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      Offset point(Offset at) => Offset(at.dx * _size.width / box.maxWidth, at.dy * _size.height / box.maxHeight);
                      return GestureDetector(
                        onPanStart: (drag) => setState(() => _lines.add([point(drag.localPosition)])),
                        onPanUpdate: (drag) => setState(() => _lines.last.add(point(drag.localPosition))),
                        child: Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(color: AppColors.card, border: Border.all(color: AppColors.input), borderRadius: const BorderRadius.all(AppRadius.card)),
                          child: CustomPaint(
                            painter: _Ink(_lines),
                            child: _lines.isEmpty ? Center(child: Text('وقّع هنا بإصبعك', style: AppText.sm.on(AppColors.faint))) : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              AppButton('اعتماد التوقيع', icon: AppIcon.checkmark, onPressed: _finish),
              AppButton('مسح', kind: ButtonKind.ghost, onPressed: () async => setState(_lines.clear)),
            ]),
          ),
        ),
      );
}

class _Ink extends CustomPainter {
  _Ink(this.lines) : _points = lines.fold(0, (sum, line) => sum + line.length);

  final List<List<Offset>> lines;
  final int _points;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _SignatureSheetState._size.width;
    canvas.scale(scale);
    final pen = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in lines) {
      final path = Path()..moveTo(line.first.dx, line.first.dy);
      for (final point in line.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_Ink old) => old._points != _points || old.lines.length != lines.length;
}
