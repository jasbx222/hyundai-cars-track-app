/// The rules of the server for a buyer, checked before anything is sent.
String? nameProblem(String value) => value.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).length < 3 ? 'اكتب الاسم الثلاثي كاملاً' : null;

String? nationalIdProblem(String value) => RegExp(r'^[0-9A-Za-z]{6,20}$').hasMatch(value.replaceAll(RegExp(r'[\s-]'), '')) ? null : 'رقم البطاقة غير صحيح';

String? phoneProblem(String value) {
  var digits = value.replaceAll(RegExp('[^0-9]'), '');
  if (digits.startsWith('00964')) {
    digits = digits.substring(5);
  } else if (digits.startsWith('964')) {
    digits = digits.substring(3);
  }
  return RegExp(r'^0?7[0-9]{9}$').hasMatch(digits) ? null : 'اكتب رقم هاتف عراقي صحيح، مثل 07701234567';
}

String? addressProblem(String value) => value.isEmpty ? 'اكتب عنوان السكن' : null;
