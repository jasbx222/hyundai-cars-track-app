import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/status_tones.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../warehouse_providers.dart';

/// One shipment: its cars and where each stands, and what the keeper can do now.
class ShipmentPage extends ConsumerWidget {
  const ShipmentPage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shipment = ref.watch(warehouseShipmentProvider(shipmentId));
    final waiting = shipment.value?.waiting ?? const [];
    final stopped = shipment.value?.stopped ?? const [];
    return AppPage(
      title: 'تفاصيل التسليم',
      subtitle: switch (shipment.value) { final value? => '${value.number} · ${value.dealerName}', null => null },
      onRefresh: () => reload(context, ref, warehouseShipmentProvider(shipmentId).future),
      bottom: [
        if (waiting.isNotEmpty)
          AppButton('إدخال رمز التاجر', icon: AppIcon.shieldDone, onPressed: () async => context.open('/warehouse/shipments/$shipmentId/deliver')),
        if (stopped.isNotEmpty)
          AppButton('قرار السيارات التي لم تُسلَّم',
              kind: waiting.isEmpty ? ButtonKind.primary : ButtonKind.secondary,
              icon: AppIcon.swap,
              onPressed: () async => context.open('/warehouse/shipments/$shipmentId/stopped')),
      ],
      body: AsyncView(
        shipment,
        onRetry: () => ref.invalidate(warehouseShipmentProvider(shipmentId)),
        builder: (shipment) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          for (final car in shipment.cars) ...[
            CarRow(
              model: car.model,
              title: '${car.title} · ${car.color}',
              caption: [shortChassis(car.chassisNumber), if (car.odometerKm case final km?) '${dinars(km)} كم'].join(' · '),
              end: AppBadge(car.status == ShipmentLineStatus.inTransit ? 'في الطريق' : car.status.label, tone: car.status.tone),
              onTap: () => context.open('/warehouse/cars/${car.carId}'),
            ),
            if (car.problem case final problem?) ...[
              const SizedBox(height: 8),
              Notice(problem.label,
                  body: [?car.problemNotes, if (car.problemAt case final at?) dayAndTime(at)].join(' · '),
                  tone: shipment.stopped.contains(car) ? Tone.danger : Tone.neutral),
            ],
            const SizedBox(height: 12),
          ],
          FactCard(facts: [
            Fact('التاجر', '${shipment.dealerName} · ${shipment.dealerNumber}'),
            if (shipment.dealerPhone case final phone?) Fact('هاتف التاجر', phone, ltr: true),
            if (shipment.carrierName case final carrier?) Fact('شركة النقل', carrier),
            Fact('السائق', shipment.driverName),
            if (shipment.truckPlate case final plate?) Fact('الشاحنة', plate),
            Fact('الفاتورة', shipment.invoiceNumber, ltr: true),
            Fact('النوع', [shipment.invoiceKind.label, if (shipment.invoiceKind == InvoiceKind.sales) ?shipment.terms?.label].join(' · ')),
            Fact('المجموع', dinarsWithUnit(shipment.cars.fold(0, (sum, car) => sum + car.price))),
            Fact('خرجت من المخزن', dayAndTime(shipment.dispatchedAt)),
            if (shipment.deliveredAt case final at?) Fact('الاستلام', dayAndTime(at)),
          ]),
          if (shipment.documentId case final id?) ...[
            const SizedBox(height: 12),
            AppButton('مستند النقل ${shipment.documentNumber ?? ''}',
                kind: ButtonKind.secondary, icon: AppIcon.document, onPressed: () async => context.open('/warehouse/documents/$id')),
          ],
        ]),
      ),
    );
  }
}
