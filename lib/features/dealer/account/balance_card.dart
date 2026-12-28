import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../models/enums.dart';
import '../../../models/money.dart';

/// What the dealer owes the company. A dealer who paid ahead sees the amount in green between brackets.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.balance, required this.note, this.onStatement});

  final Balance balance;
  final String note;
  final VoidCallback? onStatement;

  @override
  Widget build(BuildContext context) {
    final advance = balance.isAdvance;
    final color = advance ? Tone.success.text : AppColors.onPrimary;
    final amount = dinars(balance.amount.abs());
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: advance ? Tone.success.fill : AppColors.primary,
        border: advance ? Border.all(color: Tone.success.rim) : null,
        borderRadius: const BorderRadius.all(AppRadius.card),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
        Text(
            switch (balance.sign) {
              BalanceSign.owed => 'المطلوب منك للشركة',
              BalanceSign.advance => 'دفعت مقدماً للشركة',
              BalanceSign.settled => 'حسابك مسدد بالكامل',
            },
            style: AppText.sm.on(color)),
        MergeSemantics(
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 6, children: [
            Flexible(child: FittedBox(child: Text(advance ? '($amount)' : amount, style: AppText.figure.on(color)))),
            Text('د.ع', style: AppText.sm.on(color)),
          ]),
        ),
        Text(note, style: AppText.caption.on(advance ? AppColors.muted : AppColors.onPrimary)),
        if (onStatement case final open?)
          Material(
            color: AppColors.highlight,
            borderRadius: const BorderRadius.all(AppRadius.control),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: open,
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Row(children: [
                  Expanded(child: Text('عرض كشف الحساب', style: AppText.sm.on(AppColors.onPrimary))),
                  const AppIconView(AppIcon.arrowLeft, size: 16, color: AppColors.onPrimary),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
