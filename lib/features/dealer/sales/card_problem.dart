import '../../../core/device/id_card/id_card_reader.dart';

/// What the person can do about a card that was not read.
extension CardProblemText on IdCardProblem {
  String get title => switch (this) {
        IdCardProblem.switchedOff => 'NFC مطفأ في الهاتف',
        IdCardProblem.codes => 'رموز البطاقة غير واضحة',
        IdCardProblem.chip => 'تعذّرت قراءة البطاقة',
        IdCardProblem.noData => 'لا يوجد اسم عربي في الشريحة',
      };

  String get body => switch (this) {
        IdCardProblem.switchedOff => 'شغّله حتى تُقرأ شريحة البطاقة:',
        IdCardProblem.codes => 'صوّر ظهر البطاقة مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.chip => 'جرّب مرة ثانية بعد التأكد من التالي:',
        IdCardProblem.noData => 'أدخل البيانات يدوياً، أو تأكد من التالي:',
      };

  List<String> get checks => switch (this) {
        IdCardProblem.switchedOff => const ['افتح إعدادات الهاتف', 'شغّل NFC', 'ارجع إلى التطبيق واضغط «إعادة المحاولة»'],
        IdCardProblem.codes => const ['الأسطر الثلاثة أسفل البطاقة كلها داخل الإطار', 'الإضاءة كافية ولا يوجد لمعان على البطاقة', 'الصورة والبطاقة لنفس الشخص'],
        IdCardProblem.chip => const ['NFC مفعّل في الهاتف', 'البطاقة في منتصف أعلى ظهر الهاتف', 'لا يوجد غطاء سميك على الهاتف'],
        IdCardProblem.noData => const ['البطاقة هي البطاقة الوطنية الموحدة', 'البطاقة ليست قريبة من بطاقة أخرى'],
      };
}
