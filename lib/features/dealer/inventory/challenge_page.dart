import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/device/locator.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/dealer.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_api.dart';
import '../dealer_providers.dart';
import 'record_page.dart';

/// The random code of one car, then its video. The code is new for every car, so an old video cannot be used.
class ChallengePage extends ConsumerStatefulWidget {
  const ChallengePage(this.requestId, this.itemId, {super.key});

  final String requestId;
  final String itemId;

  @override
  ConsumerState<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends ConsumerState<ChallengePage> {
  ChallengeCode? _code;
  Object? _codeError;
  Timer? _clock;

  /// Kept until the server has it, so a lost connection does not mean filming again.
  Recording? _recording;
  double? _progress;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _askForCode();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => mounted && _code != null ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Duration get _left => _code == null ? Duration.zero : _code!.expiresAt.difference(DateTime.now().toUtc());

  Future<void> _askForCode() async {
    setState(() {
      _code = null;
      _codeError = null;
      _recording = null;
    });
    try {
      final code = await ref.read(dealerApiProvider).challenge(widget.requestId, widget.itemId);
      if (mounted) setState(() => _code = code);
    } on Object catch (error) {
      if (mounted) setState(() => _codeError = error);
    }
  }

  Future<void> _record(InventoryItem item) async {
    try {
      final place = await ref.read(locatorProvider).current();
      if (!mounted) return;
      final recording = await Navigator.of(context, rootNavigator: true).push<Recording>(MaterialPageRoute(
          fullscreenDialog: true, builder: (_) => RecordPage(chassis: item.chassisNumber, code: _code!.code, latitude: place.latitude, longitude: place.longitude)));
      if (recording == null || !mounted) return;
      setState(() => _recording = recording);
      await _send();
    } on LocationUnavailable catch (error) {
      if (mounted) showMessage(context, error.message, tone: Tone.danger);
    }
  }

  Future<void> _send() async {
    final recording = _recording!;
    setState(() => _progress = 0);
    final sent = await attempt(context, () async {
      recording.fileId ??= await ref
          .read(filesApiProvider)
          .upload(recording.file, FileCategory.inventoryVideo, onProgress: (value) => mounted ? setState(() => _progress = value) : null);
      await ref.read(dealerApiProvider).submitVideo(
          widget.requestId,
          widget.itemId,
          VideoInput(
            code: _code!.code,
            fileId: recording.fileId!,
            capturedAt: recording.startedAt,
            latitude: recording.latitude,
            longitude: recording.longitude,
            seconds: recording.seconds,
          ));
    });
    if (!mounted) return;
    setState(() {
      _progress = null;
      _sent = sent;
    });
    if (sent) ref.read(dataVersionProvider.notifier).changed();
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(inventoryRequestProvider(widget.requestId));
    final item = details.value?.items.where((item) => item.id == widget.itemId).firstOrNull;
    if (_sent) return _done(details.value);
    if (_progress case final progress?) return _sending(progress);

    final expired = _code != null && _left.isNegative;
    return AppPage(
      title: item == null ? 'الجرد' : 'جرد ${item.model}',
      bottom: [
        if (_recording != null && !expired)
          AppButton('إعادة إرسال الفيديو', icon: AppIcon.share, onPressed: _send)
        else if (expired)
          AppButton('رمز جديد', icon: AppIcon.refreshRight, onPressed: _askForCode)
        else
          AppButton('بدء التصوير', icon: AppIcon.video, onPressed: _code == null || item == null ? null : () => _record(item)),
      ],
      body: AsyncView(
        details,
        onRetry: () => ref.invalidate(inventoryRequestProvider(widget.requestId)),
        builder: (_) => item == null
            ? const CenteredMessage(title: 'السيارة ليست ضمن هذا الجرد')
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                CarRow(model: item.model, title: item.title, caption: item.chassisNumber),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: _codeError != null
                      ? ErrorMessage(_codeError!, onRetry: _askForCode)
                      : Column(spacing: 12, children: [
                          Text('رمز السيارة', style: AppText.sm.on(AppColors.muted)),
                          if (_code case final code?) ...[
                            CodeBoxes(code.code, boxWidth: 56),
                            AppBadge(expired ? 'انتهت صلاحية الرمز' : 'صالح ${clock(_left)} دقيقة', tone: expired ? Tone.danger : Tone.warn),
                          ] else
                            const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                        ]),
                ),
                const SizedBox(height: 16),
                const Text('ضع الرمز بجانب السيارة وصوّر', textAlign: TextAlign.center, style: AppText.section),
                const SizedBox(height: 16),
                const NumberedSteps(['رقم الشاصي', 'حول السيارة', 'رمز السيارة ظاهر']),
              ]),
      ),
    );
  }

  Widget _sending(double progress) => AppPage(
        title: 'إرسال الفيديو',
        showBack: false,
        body: Center(
          child: CenteredMessage(icon: AppIcon.cloudUpload, title: 'جارٍ إرسال الفيديو ${(progress * 100).round()}%', body: 'لا تغلق التطبيق حتى يكتمل', children: [
            LinearProgressIndicator(value: progress == 0 ? null : progress, minHeight: 8, borderRadius: BorderRadius.circular(8), backgroundColor: AppColors.inset),
          ]),
        ),
      );

  Widget _done(InventoryDetails? details) {
    final left = [...?details?.items.where((item) => item.needsVideo && item.id != widget.itemId)];
    return AppPage(
      title: '',
      bottom: [
        if (left.isNotEmpty)
          AppButton('السيارة التالية', icon: AppIcon.arrowLeft, onPressed: () async => context.pushReplacement('/inventory/${widget.requestId}/${left.first.id}')),
        AppButton('العودة للجرد', kind: left.isEmpty ? ButtonKind.primary : ButtonKind.secondary, onPressed: () async => context.pop()),
      ],
      body: CenteredFirst(first: [
        CenteredMessage.plain(
          icon: AppIcon.checkCircle,
          tone: Tone.success,
          title: 'أُرسل الفيديو',
          body: left.isEmpty ? 'اكتمل تصوير كل السيارات' : 'تبقّت ${carCount(left.length)}',
        ),
      ]),
    );
  }
}

/// 29:42
String clock(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}
