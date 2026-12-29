import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../models/money.dart';
import '../dealer_providers.dart';
import 'statement_page.dart';

/// An invoice with each of its cars: what was paid on it and what is left.
class InvoicePage extends ConsumerWidget {
  const InvoicePage(this.invoiceId, {super.key});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(invoiceProvider(invoiceId));
    return AppPage(
      title: 'تفاصيل الفاتورة',
      subtitle: details.value?.invoice.number,
      onRefresh: () => reload(context, ref, invoiceProvider(invoiceId).future),
      body: AsyncView(
        details,
        onRetry: () => ref.invalidate(invoiceProvider(invoiceId)),
        builder: (details) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          InvoiceCard(details.invoice),
          const SizedBox(height: 12),
          FactCard(facts: [
            if (details.invoice.terms case final terms?) Fact('طريقة البيع', terms.label),
            Fact('المسدد', dinarsWithUnit(details.invoice.paid)),
            Fact('المرتجع', dinarsWithUnit(details.invoice.returned)),
            if (details.invoice.kind != InvoiceKind.$return) Fact('قيمة السيارات غير المباعة', dinarsWithUnit(details.invoice.unsoldValue)),
            if (details.invoice.originalInvoiceNumber case final original?) Fact('الفاتورة الأصلية', original, ltr: true),
          ]),
          const SizedBox(height: 12),
          Text('السيارات (${details.lines.length})', style: AppText.section),
          for (final line in details.lines) ...[const SizedBox(height: 12), _Line(line, isDebt: details.invoice.kind == InvoiceKind.sales)],
        ]),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.line, {required this.isDebt});

  final InvoiceLine line;
  final bool isDebt;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: line.state == InvoiceLineState.withDealer || line.state == InvoiceLineState.sold ? () => context.open('/cars/${line.carId}') : null,
        child: Column(spacing: 8, children: [
          Row(spacing: 12, children: [
            CarPictureBox(line.model),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(line.title, style: AppText.label),
                Text(line.chassisNumber, textDirection: TextDirection.ltr, style: AppText.caption),
              ]),
            ),
            AppBadge(line.state.label,
                tone: switch (line.state) {
                  InvoiceLineState.sold => Tone.success,
                  InvoiceLineState.withDealer => Tone.info,
                  InvoiceLineState.awaitingDelivery => Tone.warn,
                  _ => Tone.neutral,
                }),
          ]),
          FactRows(compact: true, [
            Fact('السعر', dinars(line.amount)),
            if (isDebt) ...[
              Fact('المسدد', dinars(line.paid)),
              if (line.returned > 0) Fact('المرتجع', dinars(line.returned)),
              Fact('المتبقي للتسديد', dinars(line.due)),
              if (line.dueDate case final due? when line.due > 0) Fact('الاستحقاق', day(due), color: daysUntil(due) < 0 ? AppColors.danger : null),
            ],
            if (line.buyerName case final buyer?) Fact('المشتري', buyer),
          ]),
        ]),
      );
}
