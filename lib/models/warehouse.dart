import '../core/api/json.dart';
import 'enums.dart';

class WarehouseHome {
  const WarehouseHome({
    required this.warehouseName,
    required this.carsInStock,
    required this.tripsTotal,
    required this.tripsThisMonth,
    required this.pendingDeliveries,
    required this.needsAction,
    required this.returnsToReceive,
    required this.unreadNotifications,
  });

  factory WarehouseHome.fromJson(Json json) => WarehouseHome(
        warehouseName: json.str('warehouseName'),
        carsInStock: json.integer('carsInStock'),
        tripsTotal: json.integer('tripsTotal'),
        tripsThisMonth: json.integer('tripsThisMonth'),
        pendingDeliveries: json.integer('pendingDeliveries'),
        needsAction: json.integer('needsAction'),
        returnsToReceive: json.integer('returnsToReceive'),
        unreadNotifications: json.integer('unreadNotifications'),
      );

  final String warehouseName;
  final int carsInStock;
  final int tripsTotal;
  final int tripsThisMonth;

  /// Shipments on the road that wait for the dealer's code.
  final int pendingDeliveries;

  /// Shipments with a car that was refused or not handed over.
  final int needsAction;
  final int returnsToReceive;
  final int unreadNotifications;
}

/// A dealer to release cars to.
class DealerChoice {
  const DealerChoice(this.id, this.number, this.name, this.city);

  factory DealerChoice.fromJson(Json json) => DealerChoice(json.str('id'), json.str('number'), json.str('name'), json.strOrNull('city'));

  final String id;
  final String number;
  final String name;
  final String? city;
}

class Truck {
  const Truck(this.plateNumber, this.driverName);

  final String plateNumber;
  final String? driverName;
}

class Carrier {
  const Carrier(this.id, this.name, this.trucks);

  factory Carrier.fromJson(Json json) => Carrier(json.str('id'), json.str('name'), [
        for (final truck in json['trucks'] as List? ?? const [])
          if ((truck as Json).flag('isActive')) Truck(truck.str('plateNumber'), truck.strOrNull('driverName')),
      ]);

  final String id;
  final String name;

  /// Only the trucks in use.
  final List<Truck> trucks;
}

/// How many cars of the warehouse are in each status.
class CarCounts {
  const CarCounts(this._counts);

  factory CarCounts.fromJson(Json json) => CarCounts({
        for (final item in json.list('statuses', (item) => item)) item.enumOrNull('status', CarStatus.values): item.integer('count'),
      });

  final Map<CarStatus?, int> _counts;

  int operator [](CarStatus status) => _counts[status] ?? 0;
}

enum TripType { dispatch, returnFromTransit, returnReceived }

/// One car that left the warehouse for a dealer, or came back.
class Trip {
  const Trip({
    required this.id,
    required this.type,
    required this.carId,
    required this.chassisNumber,
    required this.model,
    required this.from,
    required this.to,
    required this.occurredAt,
    this.shipmentId,
  });

  factory Trip.fromJson(Json json) => Trip(
        id: json.str('id'),
        type: json.enumeration('type', TripType.values, TripType.dispatch),
        carId: json.str('carId'),
        chassisNumber: json.str('chassisNumber'),
        model: json.str('model'),
        from: json.str('from'),
        to: json.str('to'),
        occurredAt: json.utc('occurredAtUtc'),
        shipmentId: json.strOrNull('shipmentId'),
      );

  final String id;
  final TripType type;
  final String carId;
  final String chassisNumber;
  final String model;
  final String from;
  final String to;
  final DateTime occurredAt;
  final String? shipmentId;

  bool get isBack => type != TripType.dispatch;
}

/// What the server made of a release.
class Release {
  const Release(this.shipmentId, this.documentId, this.documentNumber);

  factory Release.fromJson(Json json) => Release(json.str('shipmentId'), json.str('documentId'), json.str('documentNumber'));

  final String shipmentId;
  final String documentId;
  final String documentNumber;
}
