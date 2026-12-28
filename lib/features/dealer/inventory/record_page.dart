import 'dart:async';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/media/camera_page.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import 'challenge_page.dart';

class Recording {
  Recording({required this.file, required this.startedAt, required this.seconds, required this.latitude, required this.longitude});

  final XFile file;
  final DateTime startedAt;
  final int seconds;
  final double latitude;
  final double longitude;

  /// Set when the file is on the server.
  String? fileId;
}

/// Films the car inside the app: the chassis number, then around the car, then the code.
class RecordPage extends StatefulWidget {
  const RecordPage({super.key, required this.chassis, required this.code, required this.latitude, required this.longitude});

  final String chassis;
  final String code;
  final double latitude;
  final double longitude;

  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage> with WidgetsBindingObserver, CameraHolder {
  static const _steps = [
    ('الشاصي', 'وجّه الكاميرا على رقم الشاصي'),
    ('حول السيارة', 'امشِ حول السيارة ببطء'),
    ('الرمز', 'صوّر الرمز بجانب السيارة'),
  ];

  /// At 2.5 Mbit a second this stays far below the 50 MB the server takes.
  static const _longest = Duration(seconds: 120);

  int _step = 0;
  DateTime? _startedAt;
  Timer? _clock;
  bool _stopping = false;

  @override
  ResolutionPreset get resolution => ResolutionPreset.medium;

  Duration get _elapsed => _startedAt == null ? Duration.zero : DateTime.now().toUtc().difference(_startedAt!);

  @override
  Future<void> openCamera() async {
    await super.openCamera();
    if (camera == null || !mounted) return;
    try {
      await camera!.startVideoRecording();
      if (!mounted) return;
      setState(() {
        _startedAt = DateTime.now().toUtc();
        _step = 0;
      });
      _clock?.cancel();
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_elapsed >= _longest) {
          _stop();
        } else if (mounted) {
          setState(() {});
        }
      });
    } on CameraException catch (error) {
      if (mounted) setState(() => cameraError = error);
    }
  }

  /// A film that was interrupted does not show one continuous turn around the car, so it starts again.
  @override
  void onCameraLost() {
    _clock?.cancel();
    _startedAt = null;
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _stop() async {
    final controller = camera;
    final startedAt = _startedAt;
    if (controller == null || startedAt == null || _stopping) return;
    _stopping = true;
    final seconds = _elapsed.inSeconds.clamp(1, 600);
    _clock?.cancel();
    try {
      final file = await controller.stopVideoRecording();
      if (mounted) {
        Navigator.pop(context, Recording(file: file, startedAt: startedAt, seconds: seconds, latitude: widget.latitude, longitude: widget.longitude));
      }
    } on CameraException catch (error) {
      _stopping = false;
      if (mounted) showMessage(context, cameraProblem(error), tone: Tone.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recording = _startedAt != null;
    final last = _step == _steps.length - 1;
    return Scaffold(
      backgroundColor: AppColors.black,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(spacing: 8, children: [
              if (recording) const SizedBox.square(dimension: 8, child: DecoratedBox(decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle))),
              Expanded(child: Text(recording ? 'تصوير مباشر · ${clock(_elapsed)}' : 'تصوير مباشر', style: AppText.label.on(AppColors.onPrimary))),
              HeaderButton(AppIcon.closeX, label: 'إلغاء التصوير', onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(28)),
                child: Stack(fit: StackFit.expand, children: [
                  ColoredBox(color: Tone.neutral.text),
                  cameraPreview,
                  if (recording) ...[
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x990C0E12), Color(0x000C0E12), Color(0x000C0E12), Color(0x990C0E12)],
                          stops: [0, 0.25, 0.75, 1],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(children: [
                        Text(_steps[_step].$2, textAlign: TextAlign.center, style: AppText.section.on(AppColors.onPrimary)),
                        Expanded(child: Center(child: _step == 1 ? null : _frame(_step == 0 ? widget.chassis : widget.code))),
                        Text('${dayAndTime(DateTime.now())} · ${widget.latitude.toStringAsFixed(4)}, ${widget.longitude.toStringAsFixed(4)}',
                            textDirection: TextDirection.ltr, style: AppText.caption.on(AppColors.onPrimary)),
                        const SizedBox(height: 4),
                        Text('الرمز ${widget.code}', style: AppText.strong.on(AppColors.onPrimary)),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(spacing: 8, children: [
              for (final (index, step) in _steps.indexed)
                Expanded(
                  child: Container(
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: index == _step ? AppColors.card : Tone.neutral.text, borderRadius: BorderRadius.circular(999)),
                    child: Text(step.$1, style: AppText.caption.on(index == _step ? AppColors.primary : AppColors.onPrimary)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: last
                ? AppButton('إيقاف التصوير', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: recording ? _stop : null)
                : AppButton('التالي: ${_steps[_step + 1].$1}',
                    kind: ButtonKind.secondary, icon: AppIcon.arrowLeft, onPressed: recording ? () async => setState(() => _step++) : null),
          ),
        ]),
      ),
    );
  }

  Widget _frame(String text) => Container(
        height: 96,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: AppColors.onPrimary, width: 2), borderRadius: const BorderRadius.all(AppRadius.card)),
        child: Text(text, textDirection: TextDirection.ltr, style: AppText.label.on(AppColors.onPrimary)),
      );
}
