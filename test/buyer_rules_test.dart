import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/features/dealer/sales/buyer_rules.dart';

void main() {
  test('the name has three parts', () {
    expect(nameProblem('علي حسن'), isNotNull);
    expect(nameProblem('  علي   حسن '), isNotNull);
    expect(nameProblem('علي حسن كاظم'), isNull);
  });

  test('the phone is an Iraqi mobile, with or without the country code', () {
    for (final phone in ['07701234567', '7701234567', '+964 770 123 4567', '009647701234567']) {
      expect(phoneProblem(phone), isNull, reason: phone);
    }
    for (final phone in ['', '0770123456', '06601234567', '+1 770 123 4567']) {
      expect(phoneProblem(phone), isNotNull, reason: phone);
    }
  });

  test('the card number has 6 to 20 letters and digits', () {
    expect(nationalIdProblem('1990-1234 5678'), isNull);
    expect(nationalIdProblem('12345'), isNotNull);
    expect(nationalIdProblem('رقم123456'), isNotNull);
  });
}
