import '../../models/enums.dart';
import '../theme/app_theme.dart';

extension CarStatusTone on CarStatus {
  Tone get tone => switch (this) {
        CarStatus.inWarehouse => Tone.neutral,
        CarStatus.inTransit || CarStatus.salePending || CarStatus.returnPending => Tone.warn,
        CarStatus.atDealer => Tone.info,
        CarStatus.sold => Tone.success,
      };
}

extension ShipmentStatusTone on ShipmentStatus {
  Tone get tone => switch (this) {
        ShipmentStatus.inTransit => Tone.warn,
        ShipmentStatus.needsAction => Tone.danger,
        ShipmentStatus.completed => Tone.success,
        ShipmentStatus.returned => Tone.neutral,
      };
}

extension ShipmentLineTone on ShipmentLineStatus {
  Tone get tone => switch (this) {
        ShipmentLineStatus.inTransit => Tone.warn,
        ShipmentLineStatus.delivered => Tone.success,
        ShipmentLineStatus.refused || ShipmentLineStatus.failed => Tone.danger,
        ShipmentLineStatus.returnedToCompany => Tone.neutral,
      };
}
