import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/format/format.dart';
import 'package:hyundai_track/models/car.dart';
import 'package:hyundai_track/models/money.dart';

void main() {
  StatementEntry entry(String kind, {String? model, int? year}) => StatementEntry.fromJson({
        'date': '2026-12-28',
        'kind': kind,
        'reference': 'INV-0001',
        'description': 'وصف السيرفر',
        'debit': 0,
        'credit': 0,
        'balance': {'amount': 0, 'state': 'Settled', 'display': '0'},
        'chassisNumber': model == null ? null : 'KMHJB81BPRU482913',
        'model': model,
        'modelYear': year,
      });

  test('a movement in the statement is named after its car', () {
    expect(entry('CarDebit', model: 'توسان', year: 2026).title, 'توسان 2026');
    expect(entry('ReturnCredit', model: 'توسان', year: 2026).title, 'إرجاع توسان 2026');
    expect(entry('PaymentCredit').title, 'وصف السيرفر');
    expect(entry('CarDebit').title, 'وصف السيرفر');
  });

  test('a movement inside one place names the place once', () {
    Movement movement(String from, String to) =>
        Movement.fromJson({'typeName': 'حركة', 'from': from, 'to': to, 'occurredAtUtc': '2026-12-28T10:00:00Z', 'actorName': 'أمين'});
    expect(movement('المخزن', 'المعرض').route, 'المخزن ← المعرض');
    expect(movement('المعرض', 'المعرض').route, 'المعرض');
    expect(movement('—', 'المخزن').route, 'المخزن');
  });

  test('the first day is called today', () {
    expect(daysAgo(0), 'اليوم');
    expect(daysAgo(1), 'منذ يوم واحد');
    expect(daysAgo(11), 'منذ 11 يوماً');
  });
}
