import 'package:intl/intl.dart' as intl;

final _number = intl.NumberFormat('#,##0', 'en');

/// Amounts are whole Iraqi dinars.
String dinars(num amount) => _number.format(amount);
String dinarsWithUnit(num amount) => '${dinars(amount)} د.ع';

/// Iraq has no daylight saving time, so Baghdad is always UTC+3.
DateTime baghdad(DateTime utc) => utc.toUtc().add(const Duration(hours: 3));

String _two(int value) => value.toString().padLeft(2, '0');

String day(DateTime date) => '${date.year}/${shortDay(date)}';
String shortDay(DateTime date) => '${_two(date.month)}/${_two(date.day)}';
/// 12/05 in this year, 2025/12/05 in another one.
String dayInYear(DateTime date, [DateTime? now]) => date.year == todayInBaghdad(now).year ? shortDay(date) : day(date);

String dayOf(DateTime utc) => day(baghdad(utc));
String timeOf(DateTime utc) => '${_two(baghdad(utc).hour)}:${_two(baghdad(utc).minute)}';
/// 12:41 م
String time12Of(DateTime utc) {
  final at = baghdad(utc);
  return '${at.hour % 12 == 0 ? 12 : at.hour % 12}:${_two(at.minute)} ${at.hour < 12 ? 'ص' : 'م'}';
}

String dayAndTime(DateTime utc) => '${dayOf(utc)} · ${timeOf(utc)}';

/// اليوم 14:22, or the date with the time.
String momentOf(DateTime utc, [DateTime? now]) => daysUntil(baghdad(utc), now) == 0 ? 'اليوم ${timeOf(utc)}' : dayAndTime(utc);

/// Today in Baghdad, as a date without a time.
DateTime todayInBaghdad([DateTime? now]) {
  final local = baghdad(now ?? DateTime.now());
  return DateTime(local.year, local.month, local.day);
}

/// Whole days from today to [date]: negative when it has passed.
int daysUntil(DateTime date, [DateTime? now]) =>
    DateTime.utc(date.year, date.month, date.day).difference(_utcDay(todayInBaghdad(now))).inDays;

DateTime _utcDay(DateTime date) => DateTime.utc(date.year, date.month, date.day);

/// Arabic number agreement for the count words the app uses.
String countOf(int count, {required String one, required String two, required String few, required String many}) => switch (count) {
      0 => 'لا يوجد $few',
      1 => one,
      2 => two,
      _ when count % 100 >= 3 && count % 100 <= 10 => '$count $few',
      _ => '$count $many',
    };

String carCount(int count) => countOf(count, one: 'سيارة واحدة', two: 'سيارتان', few: 'سيارات', many: 'سيارة');
/// اليوم, or منذ 5 أيام
String daysAgo(int days) => days <= 0 ? 'اليوم' : 'منذ ${dayCount(days)}';

/// اليوم, or قبل 40 يوماً
String daysBefore(int days) => days <= 0 ? 'اليوم' : 'قبل ${countOf(days, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يوماً')}';

String dayCount(int count) => countOf(count, one: 'يوم واحد', two: 'يومان', few: 'أيام', many: 'يوماً');

/// Accepts Arabic and Persian digits from the keyboard and returns 0-9.
String latinDigits(String text) => text.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
      final unit = match[0]!.codeUnitAt(0);
      return '${unit - (unit >= 0x06F0 ? 0x06F0 : 0x0660)}';
    });

/// Keeps a number such as INV-0931 in one piece between Arabic words and other numbers.
String isolated(String text) => '\u2066$text\u2069';

/// 0931 of INV-2026-0931, for the short lines of the statement.
String shortNumber(String number) => number.split('-').last;

/// 2.5 becomes 2.5 لتر. A word such as كهربائي stays as it is.
String engineText(String size) => double.tryParse(size) == null ? size : '$size لتر';

/// The last six characters, for the short lines of the lists.
String shortChassis(String chassis) => isolated(chassis.length <= 6 ? chassis : '…${chassis.substring(chassis.length - 6)}');

const _months = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول', //
];

/// "كانون الأول", with the year when it is not this one.
String monthName(DateTime utc, [DateTime? now]) {
  final date = baghdad(utc);
  final name = _months[date.month - 1];
  return date.year == todayInBaghdad(now).year ? name : '$name ${date.year}';
}

String tripCount(int count) => countOf(count, one: 'نقلة واحدة', two: 'نقلتان', few: 'نقلات', many: 'نقلة');
String resultCount(int count) => countOf(count, one: 'نتيجة واحدة', two: 'نتيجتان', few: 'نتائج', many: 'نتيجة');

/// "توسان 2026" or "توسان 2026 وسيارتان معها", for a trip of [count] cars.
String withOthers(String car, int count) => switch (count) { < 2 => car, 2 => '$car وسيارة معها', _ => '$car و${carCount(count - 1)} معها' };
