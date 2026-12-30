import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../device/phone.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';

/// Opens the camera of the app. Photos never come from the gallery, so they are of now.
Future<XFile?> takePhoto(BuildContext context, {required String title, String? hint, bool cardFrame = false}) => Navigator.of(context, rootNavigator: true)
    .push<XFile>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => CameraPage(title: title, hint: hint, cardFrame: cardFrame)));

/// What to tell the person when the camera does not open.
String cameraProblem(Object error) => switch (error) {
      CameraException(code: 'CameraAccessDenied' || 'CameraAccessDeniedWithoutPrompt' || 'CameraAccessRestricted' || 'cameraPermission') =>
        'اسمح للتطبيق باستخدام الكاميرا من إعدادات الهاتف ثم أعد المحاولة',
      CameraException(code: 'AudioAccessDenied' || 'AudioAccessDeniedWithoutPrompt' || 'AudioAccessRestricted') =>
        'اسمح للتطبيق باستخدام المايكروفون من إعدادات الهاتف ثم أعد المحاولة',
      _ => 'تعذّر فتح الكاميرا',
    };

/// Holds the back camera for a page, and gives it up while the app is in the background.
mixin CameraHolder<T extends StatefulWidget> on State<T> implements WidgetsBindingObserver {
  CameraController? camera;
  Object? cameraError;

  ResolutionPreset get resolution => ResolutionPreset.high;
  bool get withAudio => false;

  /// Set by a page that also reads the frames.
  ImageFormatGroup? get frameFormat => null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Phone.keepAwake();
    openCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Phone.letSleep();
    camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final old = camera;
      setState(() => camera = null);
      onCameraLost();
      old?.dispose();
    } else if (state == AppLifecycleState.resumed && camera == null) {
      openCamera();
    }
  }

  void onCameraReady(CameraController controller) {}
  void onCameraLost() {}

  Future<void> openCamera() async {
    setState(() => cameraError = null);
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('noCamera', null);
      final back = cameras.where((camera) => camera.lensDirection == CameraLensDirection.back).firstOrNull ?? cameras.first;
      controller = CameraController(back, resolution, enableAudio: withAudio, videoBitrate: 2500000, imageFormatGroup: frameFormat);
      await controller.initialize();
      if (!mounted) return await controller.dispose();
      setState(() => camera = controller);
      onCameraReady(controller);
    } on Object catch (error) {
      await controller?.dispose();
      if (mounted) setState(() => cameraError = error);
    }
  }

  Widget get cameraPreview {
    if (cameraError case final error?) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, spacing: 16, children: [
          Text(cameraProblem(error), textAlign: TextAlign.center, style: AppText.sm.on(AppColors.onPrimary)),
          AppButton('إعادة المحاولة', kind: ButtonKind.secondary, expand: false, onPressed: openCamera),
        ]),
      );
    }
    final controller = camera;
    if (controller == null) return const Center(child: CircularProgressIndicator(color: AppColors.onPrimary));
    final size = controller.value.previewSize ?? const Size(1280, 720);
    // The preview size is always the landscape one, so it is turned to fill a portrait page.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: size.shortestSide, height: size.longestSide, child: CameraPreview(controller)),
    );
  }
}

class CameraPage extends StatefulWidget {
  const CameraPage({super.key, required this.title, this.hint, this.cardFrame = false});

  final String title;
  final String? hint;

  /// Shows the outline that an identity card has to fill.
  final bool cardFrame;

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> with WidgetsBindingObserver, CameraHolder {
  XFile? _photo;
  Uint8List? _bytes;
  bool _taking = false;

  Future<void> _take() async {
    final controller = camera;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      final photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();
      if (mounted) {
        setState(() {
          _photo = photo;
          _bytes = bytes;
        });
      }
    } on CameraException catch (error) {
      if (mounted) showMessage(context, cameraProblem(error), tone: Tone.danger);
    } finally {
      if (mounted) setState(() => _taking = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.black,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(spacing: 12, children: [
                  HeaderButton(AppIcon.arrowRight, label: 'رجوع', onPressed: () => Navigator.pop(context)),
                  Expanded(child: Text(widget.title, style: AppText.title.on(AppColors.onPrimary), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
              ),
              if (widget.hint case final hint?)
                Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text(hint, textAlign: TextAlign.center, style: AppText.section.on(AppColors.onPrimary))),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(28)),
                    child: Stack(fit: StackFit.expand, children: [
                      const ColoredBox(color: Color(0xFF1B1F27)),
                      if (_bytes case final bytes?) Image.memory(bytes, fit: BoxFit.cover) else cameraPreview,
                      if (widget.cardFrame && _bytes == null)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            // The ratio of an ID-1 card, 85.6 × 54 mm.
                            child: AspectRatio(
                              aspectRatio: 85.6 / 54,
                              child: DecoratedBox(
                                decoration: BoxDecoration(border: Border.all(color: AppColors.onPrimary, width: 2), borderRadius: const BorderRadius.all(AppRadius.card)),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _photo == null
                    ? ShutterButton(onPressed: camera == null || _taking ? null : _take)
                    : Row(spacing: 8, children: [
                        Expanded(child: AppButton('استخدام الصورة', kind: ButtonKind.secondary, icon: AppIcon.checkmark, onPressed: () async => Navigator.pop(context, _photo))),
                        Expanded(
                          child: AppButton('إعادة التصوير',
                              kind: ButtonKind.secondary, icon: AppIcon.refreshRight, onPressed: () async => setState(() => _photo = _bytes = null)),
                        ),
                      ]),
              ),
            ]),
          ),
        ),
      );
}

class ShutterButton extends StatelessWidget {
  const ShutterButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'التقاط الصورة',
        child: InkResponse(
          onTap: onPressed,
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.onPrimary, width: 4)),
            child: Container(width: 54, height: 54, decoration: BoxDecoration(shape: BoxShape.circle, color: onPressed == null ? AppColors.muted : AppColors.card)),
          ),
        ),
      );
}
