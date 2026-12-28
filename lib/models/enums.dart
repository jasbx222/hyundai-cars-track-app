/// The API sends these by name. The Arabic names are the ones of `GET /lookups`; `test/labels_test.dart` keeps them equal.
enum UserRole { admin, warehouseManager, warehouseKeeper, sales, finance, dealer, unknown }

enum BalanceSign { owed, settled, advance }

enum CarStatus {
  inWarehouse('في المخزن'),
  inTransit('بالطريق'),
  atDealer('عند التاجر'),
  salePending('بيع بانتظار الموافقة'),
  returnPending('طلب إرجاع'),
  sold('مباعة');

  const CarStatus(this.label);
  final String label;
}

enum PhotoKind {
  front('أمام'),
  back('خلف'),
  side('جانب'),
  interior('داخلية'),
  branch('الفرع'),
  odometer('العداد'),
  damage('ضرر'),
  other('أخرى');

  const PhotoKind(this.label);
  final String label;
}

enum ShipmentStatus {
  inTransit('بالطريق'),
  needsAction('تحتاج إجراء'),
  completed('مكتملة'),
  returned('رجعت للشركة');

  const ShipmentStatus(this.label);
  final String label;
}

enum ShipmentLineStatus {
  inTransit('بالطريق'),
  delivered('مستلمة'),
  refused('مرفوضة من التاجر'),
  failed('فشل التسليم'),
  returnedToCompany('رجعت للشركة');

  const ShipmentLineStatus(this.label);
  final String label;
}

enum DeliveryProblem {
  codeNotWorking('الرمز لا يعمل'),
  dealerAbsent('التاجر غير موجود'),
  refusedByDealer('رفض التاجر'),
  damaged('ضرر'),
  mismatch('عدم تطابق'),
  other('سبب آخر');

  const DeliveryProblem(this.label);
  final String label;
}

enum InvoiceKind {
  sales('فاتورة بيع'),
  consignment('أمانة'),
  $return('مرتجع');

  const InvoiceKind(this.label);
  final String label;
}

enum PaymentTerms {
  cash('نقد'),
  credit('آجل');

  const PaymentTerms(this.label);
  final String label;
}

enum InvoiceStatus {
  awaitingDelivery('بانتظار التسليم'),
  open('مفتوحة'),
  settled('مغلقة'),
  cancelled('ملغاة');

  const InvoiceStatus(this.label);
  final String label;
}

enum InvoiceLineState {
  awaitingDelivery('بانتظار التسليم'),
  withDealer('عند التاجر'),
  sold('مباعة'),
  returned('مرجعة'),
  cancelled('ملغاة'),
  returnCredit('مرتجع');

  const InvoiceLineState(this.label);
  final String label;
}

enum LedgerEntryKind {
  carDebit('سيارة'),
  payment('تسديد'),
  returnCredit('مرتجع');

  const LedgerEntryKind(this.label);
  final String label;
}

enum SaleStatus {
  pendingApproval('بانتظار الموافقة'),
  changesRequested('مطلوب تعديل'),
  approved('تمت الموافقة'),
  rejected('مرفوض'),
  cancelled('ملغى');

  const SaleStatus(this.label);
  final String label;
}

enum TransferDocumentKind {
  transport('وثيقة نقل'),
  ownership('وثيقة نقل ملكية');

  const TransferDocumentKind(this.label);
  final String label;
}

enum SigningParty {
  warehouse('أمين المخزن'),
  driver('السائق'),
  dealer('التاجر'),
  sales('قسم المبيعات'),
  buyer('المشتري');

  const SigningParty(this.label);
  final String label;
}

enum ReturnStatus {
  requested('بانتظار الموافقة'),
  approved('بانتظار استلام المخزن'),
  received('تم الاستلام'),
  rejected('مرفوض'),
  cancelled('ملغى');

  const ReturnStatus(this.label);
  final String label;
}

enum InventoryRequestStatus {
  open('مفتوح'),
  completed('مكتمل'),
  cancelled('ملغى');

  const InventoryRequestStatus(this.label);
  final String label;
}

enum InventoryItemStatus {
  pending('بانتظار الفيديو'),
  submitted('بانتظار المراجعة'),
  approved('مقبول'),
  rejected('مرفوض');

  const InventoryItemStatus(this.label);
  final String label;
}

enum OfferKind {
  discount('خصم'),
  service('خدمة'),
  gift('هدية');

  const OfferKind(this.label);
  final String label;
}

enum OfferValueType {
  none('بدون قيمة'),
  amount('مبلغ'),
  percent('نسبة');

  const OfferValueType(this.label);
  final String label;
}

/// What an uploaded file is for. The server refuses a file sent for another purpose.
enum FileCategory { carPhoto, buyerId, deliveryProblem, returnPhoto, inventoryVideo, signature }
