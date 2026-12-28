import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/refresh.dart';
import '../../models/car.dart';
import '../../models/car_return.dart';
import '../../models/enums.dart';
import '../../models/session.dart';
import '../../models/shipment.dart';
import '../../models/warehouse.dart';
import '../../providers.dart';
import '../auth/auth_controller.dart';
import 'warehouse_api.dart';

/// What the warehouse pages read. Each is read again after every change (see [dataVersionProvider]) and dropped when no page needs it.
WarehouseApi _api(Ref ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(warehouseApiProvider);
}

final keeperProvider = Provider<Me?>((ref) => switch (ref.watch(authControllerProvider)) { SignedIn(:final me) => me, _ => null });

final warehouseHomeProvider = FutureProvider.autoDispose<WarehouseHome>((ref) => _api(ref).home());

/// Shipments that still need the keeper: first those that did not go through, then those on the road.
final openShipmentsProvider = FutureProvider.autoDispose<({List<Shipment> items, int total})>((ref) async {
  final api = _api(ref);
  final pages = await Future.wait([
    for (final status in [ShipmentStatus.needsAction, ShipmentStatus.inTransit]) api.shipments(status: status, pageSize: 5),
  ]);
  return (items: [for (final page in pages) ...page.items], total: pages.fold(0, (sum, page) => sum + page.totalCount));
});
final warehouseShipmentProvider = FutureProvider.autoDispose.family<Shipment, String>((ref, id) => _api(ref).shipment(id));

final stockCountsProvider = FutureProvider.autoDispose<CarCounts>((ref) => _api(ref).carCounts());
final warehouseCarProvider = FutureProvider.autoDispose.family<CarDetails, String>((ref, id) => _api(ref).car(id));
final carriersProvider = FutureProvider.autoDispose<List<Carrier>>((ref) => ref.watch(warehouseApiProvider).carriers());
final warehouseReturnProvider = FutureProvider.autoDispose.family<CarReturn, String>((ref, id) => _api(ref).carReturn(id));
