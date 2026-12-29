import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/warehouse.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';
import '../warehouse_widgets.dart';

/// Every car that left the warehouse or came back, month by month.
class TripsPage extends ConsumerWidget {
  const TripsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(warehouseHomeProvider).value;
    return AppPage(
      title: 'نقلاتي',
      body: PagedList<Trip>.grouped(
        key: ValueKey(ref.watch(dataVersionProvider)),
        load: (page) => ref.read(warehouseApiProvider).trips(page: page),
        onRefresh: () => ref.invalidate(warehouseHomeProvider),
        header: [if (home != null) TripsCard(total: home.tripsTotal, month: home.tripsThisMonth == 0 ? 'لا يوجد' : '${home.tripsThisMonth}')],
        groupOf: (trip) => monthName(trip.occurredAt),
        groupBuilder: _Month.new,
        empty: const CenteredMessage(icon: AppIcon.swap, title: 'لا توجد نقلات بعد', body: 'تظهر هنا كل سيارة تخرج من المخزن أو ترجع إليه'),
      ),
    );
  }
}

class _Month extends StatelessWidget {
  const _Month(this.trips);

  final List<Trip> trips;

  /// Cars that went on one truck are one trip, as in the number at the top.
  List<List<Trip>> get _journeys {
    final journeys = <List<Trip>>[];
    for (final trip in trips) {
      final last = journeys.lastOrNull;
      if (last != null && trip.shipmentId != null && last.first.shipmentId == trip.shipmentId && last.first.type == trip.type) {
        last.add(trip);
      } else {
        journeys.add([trip]);
      }
    }
    return journeys;
  }

  @override
  Widget build(BuildContext context) {
    final journeys = _journeys;
    return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(monthName(trips.first.occurredAt), style: AppText.section),
          const SizedBox(height: 4),
          for (final (index, journey) in journeys.indexed)
            _TripRow(journey, last: index == journeys.length - 1),
        ]),
      );
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow(this.cars, {required this.last});

  final List<Trip> cars;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final trip = cars.first;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.open(trip.shipmentId == null ? '/warehouse/cars/${trip.carId}' : '/warehouse/shipments/${trip.shipmentId}'),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
          child: Row(spacing: 12, children: [
            IconTile(trip.isBack ? AppIcon.swap : AppIcon.upload, tone: trip.isBack ? Tone.warn : Tone.info, size: 36, iconSize: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cars.length == 1 ? '${trip.model} ${shortChassis(trip.chassisNumber)}' : withOthers(trip.model, cars.length),
                    style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('من ${trip.from} إلى ${trip.to}', style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            Text(shortDay(baghdad(trip.occurredAt)), style: AppText.label),
          ]),
        ),
      ),
    );
  }
}
