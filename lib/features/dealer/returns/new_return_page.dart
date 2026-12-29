import 'package:camera/camera.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../../auth/auth_controller.dart';
import '../../places/branch_field.dart';
import '../dealer_api.dart';
import '../dealer_providers.dart';
import '../../../models/place.dart';

/// Step 2 of a return: photos, the receiving warehouse and the reason.
class NewReturnPage extends ConsumerStatefulWidget {
  const NewReturnPage(this.carId, {super.key});

  final String carId;

  @override
  ConsumerState<NewReturnPage> createState() => _NewReturnPageState();
}

class _NewReturnPageState extends ConsumerState<NewReturnPage> {
  static const _odometerShot = 'العداد';
  static const _shots = ['الأمام', 'الخلف', 'الجانب', _odometerShot];
  static const _damageReason = 'ضرر بالسيارة';
  static const _otherReason = 'سبب آخر';
  static const _reasons = ['لم تُبع خلال المدة', _damageReason, 'لا تطابق الطلب', 'باتفاق مع الشركة', _otherReason];

  final _form = GlobalKey<FormState>();
  final _photos = <String, XFile>{};
  final _uploaded = <XFile, String>{};
  final _odometer = TextEditingController();
  final _damage = TextEditingController();
  final _otherText = TextEditingController();
  Place? _warehouse;
  Place? _branch;
  String? _reason;
  bool _sent = false;

  @override
  void dispose() {
    _odometer.dispose();
    _damage.dispose();
    _otherText.dispose();
    super.dispose();
  }

  Future<String> _upload(XFile photo) async => _uploaded[photo] ??= await ref.read(filesApiProvider).upload(photo, FileCategory.returnPhoto);

  Future<void> _send() async {
    final valid = _form.currentState!.validate();
    if (_photos.length < _shots.length) return showMessage(context, 'صوّر السيارة من الجهات الأربع', tone: Tone.danger);
    if (!valid) return showMessage(context, 'أكمل البيانات المؤشرة بالأحمر', tone: Tone.danger);

    final sent = await attempt(context, () async {
      final photos = await Future.wait([for (final shot in _shots) _upload(_photos[shot]!)]);
      await ref.read(dealerApiProvider).requestReturn(ReturnInput(
            carId: widget.carId,
            warehouseId: _warehouse!.id,
            branchId: _branch?.id,
            reason: _reason == _otherReason ? _otherText.text.trim() : _reason!,
            odometerKm: DinarsInput.parse(_odometer.text),
            damage: _reason == _damageReason ? _damage.text.trim() : null,
            photoFileIds: photos,
          ));
    });
    if (!sent || !mounted) return;
    setState(() => _sent = true);
    ref.read(dataVersionProvider.notifier).changed();
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return AppPage(
        title: '',
        bottom: [
          AppButton('متابعة طلباتي', onPressed: () async => context.homeThen('/returns')),
          AppButton('العودة للرئيسية', kind: ButtonKind.secondary, onPressed: () async => context.go('/home')),
        ],
        body: const CenteredFirst(first: [
          CenteredMessage.plain(
              icon: AppIcon.checkCircle, tone: Tone.success, title: 'أُرسل طلب الإرجاع', body: 'بانتظار موافقة الشركة على المبلغ'),
        ]),
      );
    }
    final details = ref.watch(carProvider(widget.carId));
    return Form(
      key: _form,
      child: AppPage(
        title: 'طلب إرجاع سيارة',
        subtitle: 'الخطوة 2 من 2',
        bottom: [if (details.value?.car.status == CarStatus.atDealer) AppButton('إرسال طلب الإرجاع', icon: AppIcon.share, onPressed: _send)],
        body: AsyncView(
          details,
          onRetry: () => ref.invalidate(carProvider(widget.carId)),
          builder: (details) => details.car.status == CarStatus.atDealer
              ? SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), child: _content(details))
              : CenteredMessage(title: 'لا يمكن إرجاع هذه السيارة الآن', body: details.car.status.label),
        ),
      ),
    );
  }

  Widget _content(CarDetails details) {
    final car = details.car;
    final places = ref.read(placesApiProvider);
    final me = switch (ref.watch(authControllerProvider)) { SignedIn(:final me) => me, _ => null };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
      CarRow(
        model: car.model,
        title: car.title,
        caption: car.chassisNumber,
        end: details.currentInvoice == null ? null : Text(dinars(details.currentInvoice!.amount), style: AppText.label),
      ),
      Row(children: [
        const Expanded(child: Text('صور السيارة *', style: AppText.section)),
        Text('${_photos.length} من ${_shots.length}', style: AppText.caption),
      ]),
      Row(spacing: 8, children: [
        for (final shot in _shots)
          Expanded(child: PhotoTile(label: shot, photo: _photos[shot], onTaken: (photo) => setState(() => _photos[shot] = photo))),
      ]),
      PickerField<Place>(
        label: 'المخزن',
        value: _warehouse,
        options: places.warehouses,
        labelOf: (place) => place.name,
        requiredMessage: 'اختر المخزن الذي يستلم السيارة',
        onPicked: (place) => setState(() {
          _warehouse = place;
          _branch = null;
        }),
      ),
      BranchField(warehouseId: _warehouse?.id, value: _branch, onPicked: (branch) => setState(() => _branch = branch)),
      AppField(label: 'التاجر', initialValue: [?me?.dealerName, ?me?.dealerNumber].join(' · '), readOnly: true),
      PickerField<String>(
        label: 'سبب الإرجاع',
        value: _reason,
        options: () async => _reasons,
        labelOf: (reason) => reason,
        requiredMessage: 'اختر سبب الإرجاع',
        onPicked: (reason) => setState(() => _reason = reason),
      ),
      if (_reason == _otherReason)
        AppField(label: 'اكتب السبب *', controller: _otherText, maxLength: 1000, validator: (value) => value.isEmpty ? 'اكتب السبب' : null),
      if (_reason == _damageReason)
        AppField(label: 'وصف الضرر *', controller: _damage, maxLength: 1000, validator: (value) => value.isEmpty ? 'اكتب ما هو الضرر' : null),
      // Read it from the photo that was just taken.
      if (_photos.containsKey(_odometerShot))
        AppField(
            label: 'قراءة العداد (كم)', controller: _odometer, hint: 'اختياري', keyboard: TextInputType.number, formatters: const [DinarsInput()], maxLength: 9),
      const Notice('الإرجاع فاتورة أيضاً', body: 'تحدد الشركة المبلغ المخصوم وتصلك فاتورة الإرجاع', tone: Tone.info, icon: AppIcon.infoCircle),
    ]);
  }
}
