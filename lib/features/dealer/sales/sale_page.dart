import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide StepState;

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/timeline.dart';
import '../../../models/dealer.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';

/// Where a sale stands with the sales department.
class SalePage extends ConsumerWidget {
  const SalePage(this.saleId, {super.key});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sale = ref.watch(saleProvider(saleId));
    final approved = sale.value?.status == SaleStatus.approved;
    return AppPage(
      title: approved ? '' : 'طلب البيع',
      subtitle: sale.value?.number,
      onRefresh: () => reload(context, ref, saleProvider(saleId).future),
      bottom: [
        if (sale.value case final value?) ...[
          if (value.status == SaleStatus.changesRequested)
            AppButton('تعديل الطلب', icon: AppIcon.edit, onPressed: () async => context.open('/sales/$saleId/edit')),
          if (value.documentId case final id?)
            AppButton('عرض مستند النقل', icon: AppIcon.document, onPressed: () async => context.open('/documents/$id')),
          AppButton('العودة للرئيسية',
              kind: value.status == SaleStatus.changesRequested || value.documentId != null ? ButtonKind.secondary : ButtonKind.primary,
              onPressed: () async => context.go('/home')),
        ],
      ],
      body: AsyncView(
        sale,
        onRetry: () => ref.invalidate(saleProvider(saleId)),
        builder: (sale) => approved ? _approved(sale) : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          _headline(sale),
          if (sale.isOpen) ...[_Steps(sale), const SizedBox(height: 12)],
          FactCard(facts: [
            Fact('السيارة', sale.title),
            Fact('رقم الشاصي', sale.chassisNumber, ltr: true),
            Fact('المشتري', sale.buyerName),
            Fact('الهاتف', sale.buyerPhone, ltr: true),
            if (sale.salePrice case final price?) Fact('سعر البيع', dinarsWithUnit(price)),
            if (sale.offers.isNotEmpty) Fact('العروض والخدمات', sale.offers.map((offer) => offer.name).join('، ')),
            if (sale.documentNumber case final number?) Fact('مستند النقل', number, ltr: true),
            if (sale.warrantyEnd case final end?) Fact('الضمان لغاية', day(end)),
          ]),
          if (!sale.isConsignment) ...[
            const SizedBox(height: 12),
            FactCard(title: 'الفاتورة ${sale.invoiceNumber}', facts: [
              Fact('المتبقي للتسديد', dinarsWithUnit(sale.invoiceOutstanding)),
              Fact('قيمة السيارات غير المباعة', dinarsWithUnit(sale.invoiceUnsoldValue)),
            ]),
          ],
          if (sale.isOpen) ...[
            const SizedBox(height: 12),
            AppButton('إلغاء الطلب', kind: ButtonKind.ghost, icon: AppIcon.closeX, onPressed: () => _cancel(context, ref)),
          ],
        ]),
      ),
    );
  }

  /// The answer first. What the dealer filled in is below it.
  Widget _approved(Sale sale) => CenteredFirst(
        first: [
          const CenteredMessage.plain(
              icon: AppIcon.checkCircle, tone: Tone.success, title: 'تم تسجيل البيع', body: 'فُعِّل الضمان وأُرسلت رسالة إلى المشتري'),
          FactCard(facts: [
            Fact('السيارة', sale.title),
            Fact('المشتري', sale.buyerName),
            if (sale.documentNumber case final number?) Fact('مستند النقل', number, ltr: true),
            Fact('رصيد الفاتورة ${isolated(sale.invoiceNumber)}', dinarsWithUnit(sale.invoiceUnsoldValue)),
          ]),
        ],
        below: [
          FactCard(facts: [
            Fact('رقم الشاصي', sale.chassisNumber, ltr: true),
            Fact('الهاتف', sale.buyerPhone, ltr: true),
            if (sale.salePrice case final price?) Fact('سعر البيع', dinarsWithUnit(price)),
            if (sale.offers.isNotEmpty) Fact('العروض والخدمات', sale.offers.map((offer) => offer.name).join('، ')),
            if (sale.warrantyEnd case final end?) Fact('الضمان لغاية', day(end)),
            Fact('المتبقي للتسديد من الفاتورة', dinarsWithUnit(sale.invoiceOutstanding)),
          ]),
        ],
      );

  Widget _headline(Sale sale) => switch (sale.status) {
        SaleStatus.pendingApproval => CenteredMessage(
            icon: AppIcon.timeCircle, tone: Tone.warn, title: 'أُرسل البيع للمبيعات', body: 'بانتظار الموافقة على نقل ملكية ${sale.title}'),
        SaleStatus.changesRequested =>
          CenteredMessage(icon: AppIcon.edit, tone: Tone.warn, title: 'مطلوب تعديل على الطلب', body: sale.decisionNotes),
        SaleStatus.approved => const SizedBox.shrink(),
        SaleStatus.rejected => CenteredMessage(icon: AppIcon.closeX, tone: Tone.danger, title: 'رُفض طلب البيع', body: sale.decisionNotes),
        SaleStatus.cancelled => const CenteredMessage(icon: AppIcon.closeX, tone: Tone.neutral, title: 'أُلغي طلب البيع', body: 'رجعت السيارة إلى سياراتك'),
      };

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    if (!await confirm(context, title: 'إلغاء طلب البيع؟', body: 'ترجع السيارة إلى سياراتك ويُغلق الطلب.', action: 'إلغاء الطلب') || !context.mounted) return;
    if (await attempt(context, () => ref.read(dealerApiProvider).cancelSale(saleId))) ref.read(dataVersionProvider.notifier).changed();
  }
}

class _Steps extends StatelessWidget {
  const _Steps(this.sale);

  final Sale sale;

  @override
  Widget build(BuildContext context) => Timeline([
        (title: 'سُجّل البيع', caption: momentOf(sale.submittedAt), state: StepState.done),
        (
          title: 'موافقة المبيعات',
          caption: sale.status == SaleStatus.changesRequested ? 'رجع الطلب إليك للتعديل' : 'عادةً خلال يوم عمل',
          state: StepState.current,
        ),
        (title: 'مستند النقل والضمان', caption: 'يُرسل لك وللمشتري', state: StepState.next),
      ]);
}

/// Follows the form: the sale is with the sales department now.
class SaleSentPage extends ConsumerWidget {
  const SaleSentPage(this.saleId, {super.key});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
        title: '',
        bottom: [
          AppButton('العودة للرئيسية', onPressed: () async => context.go('/home')),
          AppButton('متابعة الطلب', kind: ButtonKind.secondary, onPressed: () async => context.pushReplacement('/sales/$saleId')),
        ],
        body: AsyncView(
          ref.watch(saleProvider(saleId)),
          onRetry: () => ref.invalidate(saleProvider(saleId)),
          builder: (sale) => CenteredFirst(first: [
            CenteredMessage.plain(
                icon: AppIcon.timeCircle, tone: Tone.warn, title: 'أُرسل البيع للمبيعات', body: 'بانتظار الموافقة على نقل ملكية ${sale.title}'),
            _Steps(sale),
          ]),
        ),
      );
}
