import 'package:camera/camera.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media/camera_page.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/photo_strip.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';
import '../warehouse_widgets.dart';

/// The cars were not handed over: why, and a photo of them. The sales department is told, and the dealer owes nothing.
class FailPage extends ConsumerStatefulWidget {
  const FailPage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  ConsumerState<FailPage> createState() => _FailPageState();
}

class _FailPageState extends ConsumerState<FailPage> {
  static const _reasons = [
    (DeliveryProblem.codeNotWorking, 'الرمز لا يعمل', null),
    (DeliveryProblem.dealerAbsent, 'التاجر غير موجود', null),
    (DeliveryProblem.refusedByDealer, 'التاجر رفض الاستلام', 'يُبلَّغ قسم المبيعات'),
    (DeliveryProblem.damaged, 'ضرر بالسيارة', null),
    (DeliveryProblem.other, 'سبب آخر', null),
  ];

  final _notes = TextEditingController();
  final _photos = <XFile>[];
  final _uploaded = <XFile, String>{};
  Set<String>? _picked;
  DeliveryProblem? _reason;
  bool _documenting = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Set<String> _cars(Shipment shipment) => _picked ?? {for (final car in shipment.waiting) car.carId};

  Future<void> _addPhoto() async {
    final photo = await takePhoto(context, title: 'صورة السيارة');
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  Future<void> _send(Shipment shipment) async {
    final problem = switch (null) {
      _ when _photos.isEmpty => 'صوّر السيارة أولاً، الصورة مطلوبة',
      _ when _reason == DeliveryProblem.other && _notes.text.trim().isEmpty => 'اكتب السبب',
      _ => null,
    };
    if (problem != null) return showMessage(context, problem, tone: Tone.danger);
    final sent = await attempt(context, () async {
      final files = ref.read(filesApiProvider);
      final ids = await Future.wait([
        for (final photo in _photos) Future(() async => _uploaded[photo] ??= await files.upload(photo, FileCategory.deliveryProblem)),
      ]);
      await ref
          .read(warehouseApiProvider)
          .reportProblem(shipment.id, carIds: [..._cars(shipment)], problem: _reason!, photoFileIds: ids, notes: _notes.text);
    });
    if (!sent || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    context.homeThen('/warehouse/shipments/${shipment.id}/stopped');
  }

  @override
  Widget build(BuildContext context) {
    final shipment = ref.watch(warehouseShipmentProvider(widget.shipmentId));
    final waiting = shipment.value?.waiting ?? const [];
    final reason = _reasons.where((item) => item.$1 == _reason).firstOrNull;
    return PopScope(
      canPop: !_documenting,
      onPopInvokedWithResult: (popped, _) => popped ? null : setState(() => _documenting = false),
      child: AppPage(
        title: _documenting ? 'توثيق الحالة' : 'تعذّر التسليم',
        subtitle: _documenting ? 'السبب: ${reason!.$2}' : null,
        bottom: [
          if (shipment.value case final value? when waiting.isNotEmpty)
            _documenting
                ? AppButton('إرسال البلاغ', icon: AppIcon.share, onPressed: () => _send(value))
                : AppButton('التالي', onPressed: _reason == null || _cars(value).isEmpty ? null : () async => setState(() => _documenting = true)),
        ],
        body: AsyncView(
          shipment,
          onRetry: () => ref.invalidate(warehouseShipmentProvider(widget.shipmentId)),
          builder: (shipment) => shipment.waiting.isEmpty
              ? const Center(child: CenteredMessage(title: 'لا توجد سيارة تنتظر التسليم', body: 'تغيّرت حالة هذا التسليم'))
              : ListView(
                  key: ValueKey(_documenting),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: _documenting ? _case(shipment) : _why(shipment)),
        ),
      ),
    );
  }

  List<Widget> _why(Shipment shipment) => [
        DeliveryStrip(shipment, shipment.waiting),
        if (shipment.waiting.length > 1) ...[
          const SizedBox(height: 12),
          const Text('أي سيارة لم تُسلَّم؟', style: AppText.section),
          const SizedBox(height: 12),
          ShipmentCarPicker(cars: shipment.waiting, picked: _cars(shipment), onChanged: (cars) => setState(() => _picked = cars)),
        ],
        const SizedBox(height: 12),
        const Text('لماذا لم يتم التسليم؟', style: AppText.section),
        for (final (reason, title, hint) in _reasons) ...[
          const SizedBox(height: 12),
          OptionCard(title: title, hint: hint, selected: _reason == reason, onTap: () => setState(() => _reason = reason)),
        ],
      ];

  List<Widget> _case(Shipment shipment) => [
        DeliveryStrip(shipment, [...shipment.waiting.where((car) => _cars(shipment).contains(car.carId))]),
        const SizedBox(height: 12),
        const Text('صورة السيارة *', style: AppText.section),
        const SizedBox(height: 12),
        if (_photos.isEmpty)
          CaptureBox(title: 'التقط صورة السيارة', hint: 'من الكاميرا مباشرة', height: 176, onTap: _addPhoto)
        else
          PhotoStrip(photos: _photos, onAdd: _photos.length < 6 ? _addPhoto : null, onRemove: (photo) => setState(() => _photos.remove(photo))),
        const SizedBox(height: 12),
        Text(_reason == DeliveryProblem.other ? 'اكتب السبب *' : 'ملاحظة (اختياري)', style: AppText.label.on(AppColors.muted)),
        const SizedBox(height: 12),
        AppField(hint: 'ماذا حدث؟', controller: _notes, lines: 3, maxLength: 500),
        const SizedBox(height: 12),
        const Notice('يوصل البلاغ للمبيعات فوراً', body: 'مع الصورة والسبب'),
      ];
}
