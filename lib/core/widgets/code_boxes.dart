import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_page.dart';

/// A code, one character in each box. It always reads left to right.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes(this.code, {super.key, this.boxWidth = 48})
      : length = code.length,
        wrong = false,
        typing = false;

  /// A code that is being typed: empty boxes wait for the rest, and a wrong code turns red.
  const CodeBoxes.typed(this.code, {super.key, required this.length, this.wrong = false})
      : boxWidth = 48,
        typing = true;

  final String code;
  final double boxWidth;
  final int length;
  final bool wrong;
  final bool typing;

  @override
  Widget build(BuildContext context) => Semantics(
        label: code.isEmpty ? 'لا يوجد رمز' : code.split('').join(' '),
        liveRegion: typing,
        excludeSemantics: true,
        child: GestureDetector(
          onLongPress: typing
              ? null
              : () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (context.mounted) showMessage(context, 'نُسخ الرمز');
                },
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
                for (var i = 0; i < length; i++)
                  Container(
                    width: boxWidth,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: wrong ? Tone.danger.fill : AppColors.card,
                      border: Border.all(color: wrong ? AppColors.danger : AppColors.input),
                      borderRadius: const BorderRadius.all(AppRadius.card),
                    ),
                    child: Text(i < code.length ? code[i] : '', style: AppText.figure.on(wrong ? AppColors.danger : AppColors.primary)),
                  ),
              ]),
            ),
          ),
        ),
      );
}

/// The number keys below a code. The phone's keyboard would cover the car and the way out.
class NumberPad extends StatelessWidget {
  const NumberPad({super.key, required this.onDigit, required this.onErase});

  /// Null while the code is being checked.
  final ValueChanged<String>? onDigit;
  final VoidCallback? onErase;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Column(spacing: 8, children: [
          for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['', '0', '']])
            Row(spacing: 8, children: [
              for (final (index, digit) in row.indexed)
                Expanded(
                  child: switch ((digit, index)) {
                    ('', 0) => _Key(label: 'مسح', onTap: onErase, child: const Icon(Icons.backspace_outlined, size: 24, color: AppColors.fg)),
                    ('', _) => const SizedBox(height: 56),
                    _ => _Key(label: digit, onTap: onDigit == null ? null : () => onDigit!(digit), child: Text(digit, style: AppText.figure)),
                  },
                ),
            ]),
        ]),
      );
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: AppColors.card,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(AppRadius.card), side: BorderSide(color: AppColors.rim)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: SizedBox(height: 56, child: Center(child: child))),
        ),
      );
}
