import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';
import '../../../core/widgets/photo_grid.dart';
import '../../../models/car_return.dart';

class ReturnsPage extends ConsumerWidget {
  const ReturnsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
        title: 'طلبات الإرجاع',
        bottom: [AppButton('طلب إرجاع جديد', icon: AppIcon.plusOnly, onPressed: () async => context.open('/returns/pick'))],
        body: PagedList<CarReturn>(
          key: ValueKey(ref.watch(dataVersionProvider)),
          load: (page) => ref.read(dealerApiProvider).returns(page: page),
          itemBuilder: (item) => _ReturnCard(item),
          empty: const CenteredMessage(icon: AppIcon.swap, title: 'لا توجد طلبات إرجاع', body: 'ابدأ بطلب جديد لإرجاع سيارة إلى الشركة'),
        ),
      );
}

(String, Tone) returnBadge(ReturnStatus status) => switch (status) {
      ReturnStatus.requested => ('بانتظار الموافقة', Tone.warn),
      ReturnStatus.approved => ('تمت الموافقة', Tone.success),
      ReturnStatus.received => ('استلمها المخزن', Tone.success),
      ReturnStatus.rejected => ('مرفوض', Tone.danger),
      ReturnStatus.cancelled => ('ملغى', Tone.neutral),
    };

class _ReturnCard extends StatelessWidget {
  const _ReturnCard(this.item);

  final CarReturn item;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = returnBadge(item.status);
    return AppCard(
      onTap: () => context.open('/returns/${item.id}'),
      child: Column(spacing: 8, children: [
        Row(spacing: 12, children: [
          CarPictureBox.wide(item.model),
          Expanded(
            child: Ends(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.title, style: AppText.label),
                Text('أُرسل ${dayOf(item.requestedAt)}', style: AppText.caption),
              ]),
              AppBadge(label, tone: tone),
            ),
          ),
        ]),
        if (item.agreedAmount case final amount? when item.invoiceKind != InvoiceKind.consignment) _AgreedAmount(amount, item.status),
      ]),
    );
  }
}

/// The return lowers the account only when the warehouse has the car, so the wording follows the status.
class _AgreedAmount extends StatelessWidget {
  const _AgreedAmount(this.amount, this.status);

  final int amount;
  final ReturnStatus status;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: const BoxDecoration(color: AppColors.inset, borderRadius: BorderRadius.all(AppRadius.control)),
        child: Row(spacing: 12, children: [
          Expanded(
            child: Text(status == ReturnStatus.received ? 'المبلغ المخصوم من حسابك' : 'يُخصم من حسابك عند الاستلام', style: AppText.caption),
          ),
          Text(dinarsWithUnit(amount), style: AppText.label.on(AppColors.success)),
        ]),
      );
}

class ReturnPage extends ConsumerWidget {
  const ReturnPage(this.returnId, {super.key});

  final String returnId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(returnProvider(returnId));
    final open = item.value?.status == ReturnStatus.requested || item.value?.status == ReturnStatus.approved;
    return AppPage(
      title: 'طلب إرجاع',
      subtitle: item.value?.number,
      onRefresh: () => reload(context, ref, returnProvider(returnId).future),
      bottom: [if (open) AppButton('إلغاء الطلب', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: () => _cancel(context, ref))],
      body: AsyncView(
        item,
        onRetry: () => ref.invalidate(returnProvider(returnId)),
        builder: (item) {
          final (label, tone) = returnBadge(item.status);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            CarRow(model: item.model, title: item.title, caption: item.chassisNumber, end: AppBadge(label, tone: tone)),
            if (item.decisionNotes case final notes? when notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Notice('ملاحظة الشركة', body: notes, tone: item.status == ReturnStatus.rejected ? Tone.danger : Tone.info, icon: AppIcon.infoCircle),
            ],
            if (item.agreedAmount case final amount? when item.invoiceKind != InvoiceKind.consignment) ...[
              const SizedBox(height: 12),
              _AgreedAmount(amount, item.status),
            ],
            const SizedBox(height: 12),
            FactCard(facts: [
              Fact('الفاتورة', '${item.invoiceNumber} · ${item.invoiceKind.label}'),
              Fact('سعر السيارة', dinarsWithUnit(item.price)),
              if (item.returnInvoiceNumber case final number?) Fact('فاتورة الإرجاع', number, ltr: true),
              Fact('المخزن', [item.warehouseName, ?item.branchName].join(' · ')),
              Fact('السبب', item.reason),
              if (item.odometerKm case final km?) Fact('العداد', '${dinars(km)} كم'),
              if (item.damage case final damage?) Fact('الضرر', damage),
              Fact('أُرسل', dayAndTime(item.requestedAt)),
              if (item.receivedAt case final at?) Fact('استلمها المخزن', dayAndTime(at)),
            ]),
            const SizedBox(height: 12),
            PhotoGrid([for (final (index, id) in item.photoFileIds.indexed) (id, 'صورة ${index + 1}')], shrinkWrap: true),
          ]);
        },
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    if (!await confirm(context, title: 'إلغاء طلب الإرجاع؟', body: 'تبقى السيارة عندك ويُغلق الطلب.', action: 'إلغاء الطلب') || !context.mounted) return;
    if (await attempt(context, () => ref.read(dealerApiProvider).cancelReturn(returnId))) ref.read(dataVersionProvider.notifier).changed();
  }
}
