import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';

/// The delivery on its way: the code for the deliverer, and what happened to it afterwards.
class ReceiptCodePage extends ConsumerWidget {
  const ReceiptCodePage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shipment = ref.watch(shipmentProvider(shipmentId));
    Future<void> refresh() async {
      ref.invalidate(deliveryCodeProvider(shipmentId));
      await reload(context, ref, shipmentProvider(shipmentId).future);
    }

    final waiting = shipment.value?.waiting ?? const [];
    return AppPage(
      title: waiting.isEmpty ? 'تفاصيل التسليم' : 'رمز الاستلام',
      subtitle: switch (shipment.value) {
        final value? when waiting.length == 1 && value.cars.length == 1 => '${waiting.first.title} · …${tail(waiting.first.chassisNumber)}',
        final value? => '${value.number} · ${carCount(value.cars.length)}',
        null => null,
      },
      onRefresh: refresh,
      bottom: [
        if (waiting.isNotEmpty)
          AppButton('رفض استلام السيارة',
              kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: () async => context.push('/shipments/$shipmentId/refuse')),
      ],
      body: AsyncView(
        shipment,
        onRetry: () => ref.invalidate(shipmentProvider(shipmentId)),
        builder: (shipment) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          if (shipment.waiting.isNotEmpty) ...[_Code(shipmentId), const SizedBox(height: 24)],
          _ShipmentCars(shipment),
          const SizedBox(height: 12),
          FactCard(facts: [
            Fact('المخزن', shipment.warehouseName),
            Fact('أمين المخزن', shipment.keeperName),
            Fact('السائق', shipment.driverName),
            if (shipment.truckPlate case final plate?) Fact('الشاحنة', plate),
            Fact('الفاتورة', '${shipment.invoiceNumber} · ${shipment.invoiceKind.label}'),
            Fact('خرجت من المخزن', dayAndTime(shipment.dispatchedAt)),
            if (shipment.deliveredAt case final at?) Fact('الاستلام', dayAndTime(at)),
          ]),
          if (shipment.documentId case final id?) ...[
            const SizedBox(height: 12),
            AppButton('وثيقة النقل ${shipment.documentNumber ?? ''}',
                kind: ButtonKind.secondary, icon: AppIcon.document, onPressed: () async => context.push('/documents/$id')),
          ],
        ]),
      ),
    );
  }
}

class _Code extends ConsumerWidget {
  const _Code(this.shipmentId);

  final String shipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(
        ref.watch(deliveryCodeProvider(shipmentId)),
        onRetry: () => ref.invalidate(deliveryCodeProvider(shipmentId)),
        builder: (code) => Column(children: [
          const SizedBox(height: 16),
          IconTile(AppIcon.shieldDone, tone: code.isUsable ? Tone.info : Tone.warn, size: 96, iconSize: 48, circle: true),
          const SizedBox(height: 12),
          Text(code.isUsable ? 'أعطِ هذا الرمز لأمين المخزن' : (code.isLocked ? 'الرمز مقفل' : 'انتهت صلاحية الرمز'),
              textAlign: TextAlign.center, style: AppText.title),
          const SizedBox(height: 8),
          Text(
              code.isUsable
                  ? 'افحص السيارة أولاً، ثم أعطِ الرمز'
                  : (code.isLocked ? 'أُدخل رمز خطأ عدة مرات، اطلب رمزاً جديداً' : 'اطلب رمزاً جديداً وأعطه لأمين المخزن'),
              textAlign: TextAlign.center,
              style: AppText.sm.on(AppColors.muted)),
          const SizedBox(height: 24),
          if (code.isUsable) ...[
            CodeBoxes(code.code),
            const SizedBox(height: 12),
            Text('صالح لغاية ${dayAndTime(code.expiresAt)}', style: AppText.caption),
          ] else
            AppButton('طلب رمز جديد', icon: AppIcon.refreshRight, onPressed: () async {
              final done = await attempt(context, () => ref.read(dealerApiProvider).newCode(shipmentId));
              if (done) ref.invalidate(deliveryCodeProvider(shipmentId));
            }),
        ]),
      );
}

class _ShipmentCars extends StatelessWidget {
  const _ShipmentCars(this.shipment);

  final Shipment shipment;

  static Tone _tone(ShipmentLineStatus status) => switch (status) {
        ShipmentLineStatus.inTransit => Tone.warn,
        ShipmentLineStatus.delivered => Tone.success,
        ShipmentLineStatus.refused || ShipmentLineStatus.failed => Tone.danger,
        ShipmentLineStatus.returnedToCompany => Tone.neutral,
      };

  @override
  Widget build(BuildContext context) => Column(spacing: 12, children: [
        for (final car in shipment.cars)
          CarRow(
            model: car.model,
            title: car.title,
            caption: '${dinars(car.price)} · …${tail(car.chassisNumber)}',
            end: AppBadge(car.status.label, tone: _tone(car.status)),
            onTap: car.status == ShipmentLineStatus.returnedToCompany ? null : () => context.push('/cars/${car.carId}'),
          ),
      ]);
}
