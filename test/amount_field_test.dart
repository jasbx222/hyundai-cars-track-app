import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/widgets/app_field.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app.dart';
import 'support/fake_server.dart';

void main() {
  /// What a person sees in the field.
  String shown(WidgetTester tester) => tester
      .state<EditableTextState>(find.byType(EditableText))
      .buildTextSpan()
      .children!
      .map((span) => span is WidgetSpan ? ((span.child as ExcludeSemantics).child! as Text).data : (span as TextSpan).text)
      .join();

  testWidgets('an amount shows its groups and keeps only digits in the text', (tester) async {
    final amount = DinarsController(38500000);
    await showPage(tester, FakeServer(), Scaffold(body: AmountField(label: 'السعر', controller: amount)));
    expect((shown(tester), amount.text, amount.amount), ('38,500,000', '38500000', 38500000));

    await tester.enterText(find.byType(EditableText), '٤١,000٠٠٠ د.ع');
    await tester.pump();
    expect((shown(tester), amount.amount), ('41,000,000', 41000000));

    await tester.enterText(find.byType(EditableText), '');
    await tester.pump();
    expect((shown(tester), amount.amount), ('', null));
  });

  testWidgets('what is typed never goes back to the keyboard changed, so no digit is lost', (tester) async {
    final amount = DinarsController();
    await showPage(tester, FakeServer(), Scaffold(body: AmountField(label: 'السعر', controller: amount)));
    await tester.showKeyboard(find.byType(EditableText));
    tester.testTextInput.log.clear();
    for (final text in ['4', '41', '410', '4100', '41000', '410000', '4100000', '41000000']) {
      tester.testTextInput.updateEditingValue(TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)));
    }
    await tester.pump();
    expect(tester.testTextInput.log.where((call) => call.method == 'TextInput.setEditingState'), isEmpty);
    expect(shown(tester), '41,000,000');
  });

  testWidgets('the first tap beside a number goes to its end', (tester) async {
    final amount = DinarsController(38500000);
    await showPage(tester, FakeServer(), Scaffold(body: AmountField(label: 'السعر', controller: amount)));
    await tester.tapAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(5, 10));
    await tester.pump();
    expect(amount.selection, const TextSelection.collapsed(offset: 8));

    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(5, 10));
    await tester.pump();
    expect(amount.selection.baseOffset, 0); // the next one goes where it was tapped
  });
}
