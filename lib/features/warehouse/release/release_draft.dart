import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../../../core/files/files_api.dart';
import '../../../core/format/format.dart';
import '../../../core/widgets/app_field.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../models/place.dart';
import '../../../models/warehouse.dart';
import '../warehouse_api.dart';

/// One car of a release, with its price and its photos.
class DraftCar {
  DraftCar(this.car) : price = TextEditingController(text: car.wholesalePrice == null ? '' : dinars(car.wholesalePrice!));

  final Car car;
  final TextEditingController price;
  final odometer = TextEditingController();
  final photos = <PhotoKind, XFile>{};
  final _uploaded = <XFile, String>{};
  bool _linked = false;

  int get amount => DinarsInput.parse(price.text) ?? 0;

  void dispose() {
    price.dispose();
    odometer.dispose();
  }
}

/// What the keeper fills in over the steps of a release, and how it is sent.
class ReleaseDraft extends ChangeNotifier {
  static const shots = [PhotoKind.front, PhotoKind.back, PhotoKind.side, PhotoKind.interior];

  final cars = <DraftCar>[];
  final invoiceNumber = TextEditingController();
  final driverName = TextEditingController();
  final truckPlate = TextEditingController();
  DealerChoice? _dealer;
  InvoiceKind _kind = InvoiceKind.sales;
  PaymentTerms _terms = PaymentTerms.credit;
  Carrier? _carrier;
  Place? _branch;

  /// Set once the server made the release. After that only photos can be sent again.
  Release? release;

  DealerChoice? get dealer => _dealer;
  set dealer(DealerChoice? value) => _set(() => _dealer = value);
  InvoiceKind get kind => _kind;
  set kind(InvoiceKind value) => _set(() => _kind = value);
  PaymentTerms get terms => _terms;
  set terms(PaymentTerms value) => _set(() => _terms = value);
  Place? get branch => _branch;
  set branch(Place? value) => _set(() => _branch = value);

  Carrier? get carrier => _carrier;
  set carrier(Carrier? value) => _set(() {
        _carrier = value;
        // One truck needs no choice.
        if (value != null && value.trucks.length == 1) _useTruck(value.trucks.first);
      });

  int get total => cars.fold(0, (sum, car) => sum + car.amount);
  bool has(String carId) => cars.any((item) => item.car.id == carId);
  bool get photosLinked => cars.every((car) => car._linked || car.photos.isEmpty);

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  void changed() => notifyListeners();

  void toggle(Car car) => _set(() {
        final index = cars.indexWhere((item) => item.car.id == car.id);
        index < 0 ? cars.add(DraftCar(car)) : cars.removeAt(index).dispose();
      });

  void useTruck(Truck truck) => _set(() => _useTruck(truck));

  void _useTruck(Truck truck) {
    truckPlate.text = truck.plateNumber;
    if (truck.driverName case final name?) driverName.text = name;
  }

  /// Photos go up first: if one fails, nothing has left the warehouse yet. A second try sends only what is missing.
  Future<void> send(WarehouseApi api, FilesApi files) async {
    for (final car in cars) {
      await Future.wait([
        for (final photo in car.photos.values)
          if (!car._uploaded.containsKey(photo)) files.upload(photo, FileCategory.carPhoto).then((id) => car._uploaded[photo] = id),
      ]);
    }
    release = await api.release(ReleaseInput(
      dealerId: _dealer!.id,
      kind: _kind,
      terms: _terms,
      invoiceNumber: invoiceNumber.text.trim(),
      driverName: driverName.text.trim(),
      carrierId: _carrier?.id,
      truckPlate: truckPlate.text.trim().isEmpty ? null : truckPlate.text.trim(),
      cars: [for (final car in cars) (carId: car.car.id, price: car.amount, odometerKm: DinarsInput.parse(car.odometer.text))],
    ));
  }

  /// Ties the photos to the cars, the branch and the dealer. Apart from [send], because the cars are out already.
  Future<void> linkPhotos(WarehouseApi api) async {
    for (final car in cars.where((car) => !car._linked && car.photos.isNotEmpty)) {
      await api.addPhotos(
        car.car.id,
        [for (final MapEntry(key: kind, value: photo) in car.photos.entries) (fileId: car._uploaded[photo]!, kind: kind)],
        branchId: _branch?.id,
        shipmentId: release!.shipmentId,
      );
      car._linked = true;
    }
  }

  @override
  void dispose() {
    for (final car in cars) {
      car.dispose();
    }
    invoiceNumber.dispose();
    driverName.dispose();
    truckPlate.dispose();
    super.dispose();
  }
}
