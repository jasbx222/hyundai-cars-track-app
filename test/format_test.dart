import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/api/json.dart';
import 'package:hyundai_track/core/format/format.dart';
import 'package:hyundai_track/models/enums.dart';

void main() {
  test('amounts are grouped and have no fraction', () => expect(dinarsWithUnit(300000000), '300,000,000 د.ع'));

  test('times from the server are UTC and are shown in Baghdad', () {
    expect(dayAndTime(parseUtc('2026-12-05T22:30:00')), '2026/12/06 · 01:30');
    expect(dayAndTime(parseUtc('2026-12-05T22:30:00Z')), '2026/12/06 · 01:30');
  });

  test('days are counted by the Baghdad date, not by 24 hours', () {
    final lateEvening = DateTime.utc(2026, 12, 5, 21, 30); // already the 6th in Baghdad
    expect(daysUntil(DateTime(2026, 12, 6), lateEvening), 0);
    expect(daysUntil(DateTime(2026, 12, 8), lateEvening), 2);
    expect(daysUntil(DateTime(2026, 12, 1), lateEvening), -5);
  });

  test('count words agree with the number', () {
    expect([1, 2, 3, 10, 11, 103].map(carCount),
        ['سيارة واحدة', 'سيارتان', '3 سيارات', '10 سيارات', '11 سيارة', '103 سيارات']);
  });

  test('Arabic digits from the keyboard become 0-9', () => expect(latinDigits('٠٧٧۰123'), '0770123'));

  test('enum names travel both ways, and an unknown one does not crash', () {
    expect({'k': 'Return'}.enumeration('k', InvoiceKind.values, InvoiceKind.sales), InvoiceKind.$return);
    expect((InvoiceKind.$return.apiName, SaleStatus.pendingApproval.apiName), ('Return', 'PendingApproval'));
    expect({'k': 'Later'}.enumeration('k', InvoiceKind.values, InvoiceKind.sales), InvoiceKind.sales);
  });
}
