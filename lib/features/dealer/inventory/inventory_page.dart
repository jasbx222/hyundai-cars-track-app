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
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/dealer.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';

/// The first page of the requests, to see whether one of them is the obvious one.
final _latestRequestsProvider = FutureProvider.autoDispose<List<InventoryRequest>>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.watch(dealerApiProvider).inventoryRequests()).items;
});

/// Opens the request that is waiting. With none or several of them it shows the list.
class InventoryPage extends ConsumerWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(_latestRequestsProvider);
    final open = [...?requests.value?.where((request) => request.status == InventoryRequestStatus.open)];
    if (open.length == 1) return InventoryRequestPage(open.single.id, hasOthers: requests.value!.length > 1);
    if (requests.hasValue) return const InventoryListPage();
    return AppPage(title: 'الجرد', body: AsyncView(requests, onRetry: () => ref.invalidate(_latestRequestsProvider), builder: (_) => const SizedBox.shrink()));
  }
}

/// The stocktaking requests of the company, newest first.
class InventoryListPage extends ConsumerWidget {
  const InventoryListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
        title: 'الجرد',
        body: PagedList<InventoryRequest>(
          key: ValueKey(ref.watch(dataVersionProvider)),
          load: (page) => ref.read(dealerApiProvider).inventoryRequests(page: page),
          itemBuilder: (request) => ProgressCard(request, onTap: () => context.open('/inventory/${request.id}')),
          empty: const CenteredMessage(icon: AppIcon.clipboardTasks, title: 'لا يوجد جرد مطلوب', body: 'يصلك إشعار عندما تطلب الشركة جرداً'),
        ),
      );
}

class ProgressCard extends StatelessWidget {
  const ProgressCard(this.request, {super.key, this.onTap});

  final InventoryRequest request;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          Row(spacing: 12, children: [
            Expanded(child: Text('صُوّرت ${request.sent} من ${request.total}', style: AppText.section)),
            if (request.status == InventoryRequestStatus.open)
              AppBadge('قبل ${day(request.deadline)}', tone: request.isLate ? Tone.danger : Tone.warn)
            else
              AppBadge(request.status.label, tone: request.status == InventoryRequestStatus.completed ? Tone.success : Tone.neutral),
          ]),
          LinearProgressIndicator(
              value: request.total == 0 ? 0 : request.sent / request.total,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: AppColors.highlight,
              backgroundColor: AppColors.inset),
          if (onTap != null) Text('${request.number} · طُلب ${dayOf(request.requestedAt)}', style: AppText.caption),
        ]),
      );
}

class InventoryRequestPage extends ConsumerWidget {
  const InventoryRequestPage(this.requestId, {super.key, this.hasOthers = false});

  final String requestId;

  /// Shows the way to the other requests below the cars.
  final bool hasOthers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(inventoryRequestProvider(requestId));
    return AppPage(
      title: 'الجرد',
      onRefresh: () => reload(context, ref, inventoryRequestProvider(requestId).future),
      body: AsyncView(
        details,
        onRetry: () => ref.invalidate(inventoryRequestProvider(requestId)),
        builder: (details) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: details.items.length + (hasOthers ? 2 : 1),
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) {
            if (index == 0) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                ProgressCard(details.request),
                if (details.request.notes case final notes? when notes.isNotEmpty)
                  Notice('ملاحظة الشركة', body: notes, tone: Tone.info, icon: AppIcon.infoCircle),
              ]);
            }
            if (index > details.items.length) {
              return AppButton('طلبات الجرد السابقة', kind: ButtonKind.ghost, height: 40, onPressed: () async => context.open('/inventory/all'));
            }
            final item = details.items[index - 1];
            return _ItemRow(item, open: details.request.status == InventoryRequestStatus.open, requestId: requestId);
          },
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item, {required this.open, required this.requestId});

  final InventoryItem item;
  final bool open;
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final rejected = item.status == InventoryItemStatus.rejected;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
      CarRow(
        model: item.model,
        widePicture: true,
        title: item.title,
        caption: shortChassis(item.chassisNumber),
        end: open && item.needsVideo
            ? AppButton(rejected ? 'إعادة' : 'تصوير',
                kind: ButtonKind.secondary, expand: false, height: 40, onPressed: () async => context.open('/inventory/$requestId/${item.id}'))
            : switch (item.status) {
                InventoryItemStatus.submitted => const AppBadge('تم التصوير', tone: Tone.success),
                InventoryItemStatus.approved => const AppBadge('مقبول', tone: Tone.success),
                _ => AppBadge(item.status.label),
              },
      ),
      if (rejected) Notice('رُفض الفيديو السابق', body: item.reviewNotes, tone: Tone.danger),
    ]);
  }
}
