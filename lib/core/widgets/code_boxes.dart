import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_page.dart';

/// A code, one character in each box. It always reads left to right.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes(this.code, {super.key, this.boxWidth = 48});

  final String code;
  final double boxWidth;

  @override
  Widget build(BuildContext context) => Semantics(
        label: code.split('').join(' '),
        excludeSemantics: true,
        child: GestureDetector(
          onLongPress: () async {
            await Clipboard.setData(ClipboardData(text: code));
            if (context.mounted) showMessage(context, 'نُسخ الرمز');
          },
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: FittedBox(
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
                for (final character in code.split(''))
                  Container(
                    width: boxWidth,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.card, border: Border.all(color: AppColors.input), borderRadius: const BorderRadius.all(AppRadius.card)),
                    child: Text(character, style: AppText.figure.on(AppColors.primary)),
                  ),
              ]),
            ),
          ),
        ),
      );
}
