import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../device/id_card/card_codes.dart';
import '../device/id_card/id_card_reader.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import 'camera_page.dart';

/// Opens the camera for the back of the national card, with the printed lines that open its chip.
Future<CardBack?> takeCardBack(BuildContext context) => Navigator.of(context, rootNavigator: true)
    .push<CardBack>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const CardCameraPage()));

/// Takes the photo by itself once the printed lines are clear in the frames. The button takes it before that.
class CardCameraPage extends StatefulWidget {
  const CardCameraPage({super.key});

  @override
  State<CardCameraPage> createState() => _CardCameraPageState();
}

class _CardCameraPageState extends State<CardCameraPage> with WidgetsBindingObserver, CameraHolder {
  /// The two lines that open the chip, as the last clear frame had them.
  String? _seen;

  /// A frame is being read. The frames that come meanwhile are skipped.
  bool _looking = false;
  bool _taking = false;

  /// A photo taken by hand whose lines are not clear.
  XFile? _unclear;
  Uint8List? _unclearBytes;

  /// The lines are small, so the pictures have to be sharp.
  @override
  ResolutionPreset get resolution => ResolutionPreset.veryHigh;

  /// The first plane of these frames is the brightness alone, which is all that reading needs.
  @override
  ImageFormatGroup? get frameFormat => ImageFormatGroup.yuv420;

  @override
  void onCameraReady(CameraController controller) => _watch(controller);

  @override
  void onCameraLost() => _seen = null;

  Future<void> _watch(CameraController controller) async {
    if (kIsWeb || !controller.supportsImageStreaming()) return;
    try {
      await controller.startImageStream((frame) => _look(controller, frame));
    } on CameraException {
      // The button still works without the frames.
    }
  }

  Future<void> _look(CameraController controller, CameraImage frame) async {
    if (_looking || _taking) return;
    _looking = true;
    try {
      final reading = await findCardCodes(cardImage(
        width: frame.width,
        height: frame.height,
        brightness: frame.planes.first.bytes,
        bytesPerRow: frame.planes.first.bytesPerRow,
        sensorOrientation: controller.description.sensorOrientation,
      ));
      if (!mounted || _taking || camera != controller || reading == null || !reading.isValid) return;
      final lines = reading.text.split('\n').take(2).join('\n');
      // One frame may mislead: two in a row have to say the same.
      if (lines == _seen) return await _take(codes: reading.text);
      _seen = lines;
    } finally {
      _looking = false;
    }
  }

  Future<void> _take({String? codes}) async {
    final controller = camera;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      if (controller.value.isStreamingImages) await controller.stopImageStream();
      final photo = await controller.takePicture();
      codes ??= await cardCodesInPhoto(photo);
      final bytes = codes == null ? await photo.readAsBytes() : null;
      if (!mounted) return;
      if (codes != null) return Navigator.pop(context, CardBack(photo, codes: codes));
      setState(() {
        _unclear = photo;
        _unclearBytes = bytes;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      showMessage(context, cameraProblem(error), tone: Tone.danger);
      if (camera == controller) await _watch(controller);
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  void _takeAgain() {
    setState(() => _unclear = _unclearBytes = null);
    _seen = null;
    if (camera case final controller?) _watch(controller);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.black,
          body: SafeArea(
            minimum: const EdgeInsets.only(bottom: 12),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(spacing: 12, children: [
                  HeaderButton(AppIcon.arrowRight, label: 'رجوع', onPressed: () => Navigator.pop(context)),
                  Expanded(child: Text('تصوير ظهر البطاقة', style: AppText.title.on(AppColors.onPrimary), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(spacing: 16, children: [
                      Text(_unclear == null ? 'ضع ظهر البطاقة داخل الإطار' : 'رموز البطاقة غير واضحة في الصورة',
                          textAlign: TextAlign.center, style: AppText.section.on(AppColors.onPrimary)),
                      Text(_unclear == null ? 'تُلتقط الصورة تلقائياً عند وضوح الرموز' : 'أعد التصوير حتى تُقرأ شريحة البطاقة',
                          textAlign: TextAlign.center, style: AppText.sm.on(AppColors.faint)),
                      SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(border: Border.all(color: AppColors.onPrimary, width: 2), borderRadius: const BorderRadius.all(AppRadius.card)),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.all(AppRadius.card),
                            child: switch (_unclearBytes) { final bytes? => Image.memory(bytes, fit: BoxFit.cover), null => cameraPreview },
                          ),
                        ),
                      ),
                      // Keeps its place, so the outline does not move when the card is found.
                      SizedBox(height: 36, child: _taking ? const _Found() : null),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: switch (_unclear) {
                  final photo? => Column(spacing: 8, children: [
                      AppButton('إعادة التصوير', kind: ButtonKind.secondary, icon: AppIcon.refreshRight, onPressed: () async => _takeAgain()),
                      TextButton(
                        onPressed: () => Navigator.pop(context, CardBack(photo)),
                        child: Text('استخدام الصورة وإدخال البيانات يدوياً', style: AppText.label.on(AppColors.onPrimary)),
                      ),
                    ]),
                  null => Column(spacing: 8, children: [
                      ShutterButton(onPressed: camera == null || _taking ? null : _take),
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text('إلغاء', style: AppText.label.on(AppColors.onPrimary))),
                      ),
                    ]),
                },
              ),
            ]),
          ),
        ),
      );
}

class _Found extends StatelessWidget {
  const _Found();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const ShapeDecoration(shape: StadiumBorder(), color: AppColors.success),
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
          const AppIconView(AppIcon.checkmark, size: 16, color: AppColors.onPrimary),
          Text('تم التعرّف على البطاقة، جارٍ قراءة الرموز', style: AppText.caption.on(AppColors.onPrimary)),
        ]),
      );
}
