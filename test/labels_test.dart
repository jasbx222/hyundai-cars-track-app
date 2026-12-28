import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/json.dart';
import 'package:hyundai_track/models/enums.dart';

const _repository = String.fromEnvironment('SERVER_REPO', defaultValue: '../hyundai-cars-track-backend');

/// The dashboard, the exports and the app must show the same word for the same status.
/// Reads the names from the server's repository, so it is skipped where that is not next to this one.
void main() {
  final file = File('$_repository/src/HyundaiTrack.Application/Common/Labels.cs');
  final skip = file.existsSync() ? false : 'needs the server repository';
  final server = skip == false ? file.readAsStringSync() : '';

  final names = <Enum, String>{
    for (final v in CarStatus.values) v: v.label,
    for (final v in PhotoKind.values) v: v.label,
    for (final v in ShipmentStatus.values) v: v.label,
    for (final v in ShipmentLineStatus.values) v: v.label,
    for (final v in DeliveryProblem.values) v: v.label,
    for (final v in InvoiceKind.values) v: v.label,
    for (final v in PaymentTerms.values) v: v.label,
    for (final v in InvoiceStatus.values) v: v.label,
    for (final v in InvoiceLineState.values) v: v.label,
    for (final v in LedgerEntryKind.values) v: v.label,
    for (final v in SaleStatus.values) v: v.label,
    for (final v in TransferDocumentKind.values) v: v.label,
    for (final v in SigningParty.values) v: v.label,
    for (final v in ReturnStatus.values) v: v.label,
    for (final v in InventoryRequestStatus.values) v: v.label,
    for (final v in InventoryItemStatus.values) v: v.label,
    for (final v in OfferKind.values) v: v.label,
    for (final v in OfferValueType.values) v: v.label,
  };

  test('every status has the name the server gives it', () {
    for (final MapEntry(:key, :value) in names.entries) {
      expect(server, contains('(${key.runtimeType}.${key.apiName}, "$value")'));
    }
  }, skip: skip);

  test('no status of the server is missing in the app', () {
    for (final type in names.keys.map((v) => v.runtimeType).toSet()) {
      final onServer = RegExp('\\($type\\.(\\w+), "').allMatches(server).map((m) => m[1]!).toSet();
      expect(onServer, {for (final v in names.keys.where((v) => v.runtimeType == type)) v.apiName}, reason: '$type');
    }
  }, skip: skip);
}
