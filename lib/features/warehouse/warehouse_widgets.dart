import 'package:material_ui/material_ui.dart';

import '../../core/format/format.dart';
import '../../core/navigation/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/car_widgets.dart';
import '../../core/widgets/status_tones.dart';
import '../../core/widgets/surfaces.dart';
import '../../models/enums.dart';
import '../../models/shipment.dart';

/// How many trips went out of the warehouse.
class TripsCard extends StatelessWidget {
  const TripsCard({super.key, this.title = 'عدد النقلات', required this.total, required this.month});

  final String title;
  final int total;
  final String month;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(AppRadius.card)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
            Text(title, style: AppText.sm.on(AppColors.onPrimary)),
            Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 6, children: [
              Text(dinars(total), style: AppText.figure.on(AppColors.onPrimary)),
              Text('نقلة', style: AppText.sm.on(AppColors.onPrimary)),
            ]),
            Text('هذا الشهر $month', style: AppText.caption.on(AppColors.onPrimary)),
          ]),
        ),
      );
}

/// A shipment on a line. When all its cars wait for the code it opens the page of the code, otherwise its details.
class ShipmentRow extends StatelessWidget {
  const ShipmentRow(this.shipment, {super.key});

  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    final open = [...shipment.stopped, ...shipment.waiting];
    final cars = open.isEmpty ? shipment.cars : open;
    final allWait = shipment.waiting.length == shipment.cars.length;
    // A car that was not handed over needs the keeper, also while others are still on the road.
    final status = shipment.stopped.isEmpty ? shipment.status : ShipmentStatus.needsAction;
    return CarRow(
      large: true,
      model: cars.firstOrNull?.model ?? '',
      title: Shipment.nameOf(cars),
      caption: [shipment.dealerName, if (cars.length == 1) shortChassis(cars.first.chassisNumber) else shipment.number].join(' · '),
      end: AppBadge(status == ShipmentStatus.inTransit ? 'في الطريق' : status.label, tone: status.tone),
      onTap: () => context.open('/warehouse/shipments/${shipment.id}${allWait ? '/deliver' : ''}'),
    );
  }
}

/// The bar that keeps the cars and the dealer in sight during a delivery. It opens the details of the shipment.
class DeliveryStrip extends StatelessWidget {
  const DeliveryStrip(this.shipment, this.cars, {super.key});

  final Shipment shipment;
  final List<ShipmentCar> cars;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () => context.open('/warehouse/shipments/${shipment.id}'),
        fill: AppColors.inset,
        rim: AppColors.inset,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 38),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, spacing: 12, children: [
            Flexible(
              child: Text(cars.length == 1 ? '${cars.first.title} · ${cars.first.color}' : Shipment.nameOf(cars),
                  style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Flexible(
              child: Text([shipment.dealerName, if (cars.length == 1) shortChassis(cars.first.chassisNumber)].join(' · '),
                  style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),
      );
}

/// The cars of a shipment to pick from, when an operation can be for some of them.
class ShipmentCarPicker extends StatelessWidget {
  const ShipmentCarPicker({super.key, required this.cars, required this.picked, required this.onChanged});

  final List<ShipmentCar> cars;
  final Set<String> picked;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => Column(spacing: 12, children: [
        for (final car in cars)
          CarRow(
            model: car.model,
            title: '${car.title} · ${car.color}',
            caption: shortChassis(car.chassisNumber),
            selected: picked.contains(car.carId),
            severalAllowed: true,
            onTap: () => onChanged(picked.contains(car.carId) ? picked.difference({car.carId}) : {...picked, car.carId}),
          ),
      ]);
}
