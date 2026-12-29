import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/paged.dart';
import '../../core/refresh.dart';
import '../../models/car.dart';
import '../../models/dealer.dart';
import '../../models/money.dart';
import '../../models/shipment.dart';
import '../../providers.dart';
import 'dealer_api.dart';
import '../../models/car_return.dart';

/// What the dealer pages read. Each is read again after every change (see [dataVersionProvider]) and dropped when no page needs it.
DealerApi _api(Ref ref) {
  ref.watch(dataVersionProvider);
  return ref.watch(dealerApiProvider);
}

final dealerHomeProvider = FutureProvider.autoDispose<DealerHome>((ref) => _api(ref).home());
final heldCarsPreviewProvider = FutureProvider.autoDispose<Paged<DealerCar>>((ref) => _api(ref).cars(CarTab.held, pageSize: 3));
final carCountsProvider = FutureProvider.autoDispose<DealerCarCounts>((ref) => _api(ref).carCounts());
final carOptionsProvider = FutureProvider.autoDispose<CarOptions>((ref) => _api(ref).carOptions());
final carProvider = FutureProvider.autoDispose.family<CarDetails, String>((ref, id) => _api(ref).car(id));

final shipmentProvider = FutureProvider.autoDispose.family<Shipment, String>((ref, id) => _api(ref).shipment(id));
final deliveryCodeProvider = FutureProvider.autoDispose.family<DeliveryCode, String>((ref, id) => _api(ref).code(id));

final offersProvider = FutureProvider.autoDispose<List<Offer>>((ref) => _api(ref).offers());
final saleProvider = FutureProvider.autoDispose.family<Sale, String>((ref, id) => _api(ref).sale(id));
final returnProvider = FutureProvider.autoDispose.family<CarReturn, String>((ref, id) => _api(ref).carReturn(id));
final inventoryRequestProvider = FutureProvider.autoDispose.family<InventoryDetails, String>((ref, id) => _api(ref).inventoryRequest(id));

final statementProvider = FutureProvider.autoDispose<Statement>((ref) => _api(ref).statement());
final invoiceProvider = FutureProvider.autoDispose.family<InvoiceDetails, String>((ref, id) => _api(ref).invoice(id));
