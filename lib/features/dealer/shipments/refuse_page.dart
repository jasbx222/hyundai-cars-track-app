import 'package:camera/camera.dart' show XFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/media/camera_page.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/photo_strip.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';

/// The dealer does not take the car. It stays in transit until the sales department decides.
class RefusePage extends ConsumerStatefulWidget {
  const RefusePage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  ConsumerState<RefusePage> createState() => _RefusePageState();
}

class _RefusePageState extends ConsumerState<RefusePage> {
  static const _reasons = [
    (DeliveryProblem.damaged, 'ضرر بالسيارة', 'خدش، كسر، أو قطعة ناقصة'),
    (DeliveryProblem.mismatch, 'لا تطابق الطلب', 'اللون أو الموديل'),
    (DeliveryProblem.other, 'سبب آخر', null),
  ];

  final _notes = TextEditingController();
  final _photos = <XFile>[];
  final _refused = <String>{};
  DeliveryProblem _reason = DeliveryProblem.damaged;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _send(Shipment shipment) async {
    final cars = shipment.waiting.length == 1 ? [shipment.waiting.first.carId] : _refused.toList();
    final problem = switch (null) {
      _ when cars.isEmpty => 'اختر السيارة المرفوضة',
      _ when _photos.isEmpty => 'صوّر السيارة أولاً، الصورة مطلوبة',
      _ when _reason == DeliveryProblem.other && _notes.text.trim().isEmpty => 'اكتب سبب الرفض',
      _ => null,
    };
    if (problem != null) return showMessage(context, problem, tone: Tone.danger);

    final sent = await attempt(context, () async {
      final photos = await ref.read(filesApiProvider).uploadAll(_photos, FileCategory.deliveryProblem);
      await ref.read(dealerApiProvider).refuse(shipment.id, carIds: cars, problem: _reason, photoFileIds: photos, notes: _notes.text);
    });
    if (!sent || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    showMessage(context, 'وصل الرفض لقسم المبيعات');
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final shipment = ref.watch(shipmentProvider(widget.shipmentId));
    final waiting = shipment.value?.waiting ?? const [];
    return AppPage(
      title: 'رفض الاستلام',
      subtitle: waiting.length == 1 ? '${waiting.first.title} · ${shortChassis(waiting.first.chassisNumber)}' : shipment.value?.number,
      bottom: [if (shipment.value case final value? when waiting.isNotEmpty) AppButton('إرسال الرفض', icon: AppIcon.share, onPressed: () => _send(value))],
      body: AsyncView(
        shipment,
        onRetry: () => ref.invalidate(shipmentProvider(widget.shipmentId)),
        builder: (_) => waiting.isEmpty
            ? const CenteredMessage(title: 'لا توجد سيارة تنتظر الاستلام', body: 'تغيّرت حالة هذا التسليم')
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: _content(waiting)),
      ),
    );
  }

  List<Widget> _content(List<ShipmentCar> waiting) => [
        const Notice('يوصل الرفض لقسم المبيعات فوراً', body: 'تبقى السيارة «في الطريق» حتى يقرّر القسم'),
        if (waiting.length > 1) ...[
          const SizedBox(height: 12),
          const Text('أي سيارة ترفضها؟', style: AppText.section),
          for (final car in waiting) ...[
            const SizedBox(height: 12),
            CarRow(
              model: car.model,
              title: car.title,
              caption: shortChassis(car.chassisNumber),
              selected: _refused.contains(car.carId),
              onTap: () => setState(() => _refused.contains(car.carId) ? _refused.remove(car.carId) : _refused.add(car.carId)),
            ),
          ],
        ],
        const SizedBox(height: 12),
        const Text('لماذا ترفضها؟', style: AppText.section),
        for (final (reason, title, hint) in _reasons) ...[
          const SizedBox(height: 12),
          OptionCard(title: title, hint: hint, selected: _reason == reason, onTap: () => setState(() => _reason = reason)),
        ],
        const SizedBox(height: 12),
        if (_photos.isEmpty)
          CaptureBox(
            title: _reason == DeliveryProblem.damaged ? 'صوّر الضرر' : 'صوّر السيارة',
            hint: 'من الكاميرا مباشرة · مطلوبة',
            onTap: _addPhoto,
          )
        else
          PhotoStrip(photos: _photos, onAdd: _photos.length < 6 ? _addPhoto : null, onRemove: (photo) => setState(() => _photos.remove(photo))),
        const SizedBox(height: 12),
        AppField(hint: _reason == DeliveryProblem.other ? 'اكتب السبب *' : 'تفاصيل', controller: _notes, lines: 2, maxLength: 500),
      ];

  Future<void> _addPhoto() async {
    final photo = await takePhoto(context, title: 'تصوير السيارة');
    if (photo != null) setState(() => _photos.add(photo));
  }
}
