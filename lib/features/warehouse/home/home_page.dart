import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../models/session.dart';
import '../warehouse_providers.dart';
import '../warehouse_widgets.dart';

String roleName(Me me) => me.role == UserRole.warehouseManager ? 'مسؤول المخزن' : 'أمين المخزن';

class WarehouseHomePage extends ConsumerWidget {
  const WarehouseHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(keeperProvider);
    final home = ref.watch(warehouseHomeProvider);
    if (me == null) return const SizedBox.shrink();
    return AsyncView(
      home,
      onRetry: () => ref.invalidate(warehouseHomeProvider),
      builder: (home) => AppPage(
        title: 'أهلاً، ${me.fullName.split(' ').first}',
        subtitle: '${roleName(me)} · ${home.warehouseName}',
        actions: [
          HeaderButton(AppIcon.notification,
              label: home.unreadNotifications == 0 ? 'الإشعارات' : 'الإشعارات، ${home.unreadNotifications} غير مقروءة',
              dot: home.unreadNotifications > 0,
              onPressed: () => context.open('/warehouse/notifications')),
        ],
        onTitle: () => context.open('/warehouse/account'),
        onRefresh: () async {
          ref.invalidate(openShipmentsProvider);
          await reload(context, ref, warehouseHomeProvider.future);
        },
        children: [
          TripsCard(title: 'عدد نقلاتك', total: home.tripsTotal, month: home.tripsThisMonth == 0 ? 'لا يوجد' : tripCount(home.tripsThisMonth)),
          const _ReleaseCard(),
          if (home.returnsToReceive > 0)
            AppCard(
              onTap: () => context.open('/warehouse/returns'),
              rim: Tone.warn.rim,
              child: Row(spacing: 12, children: [
                const IconTile(AppIcon.swap, tone: Tone.warn),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('مرتجعات قادمة إلى المخزن', style: AppText.label),
                    Text('${carCount(home.returnsToReceive)} بانتظار استلامك', style: AppText.caption),
                  ]),
                ),
                const AppIconView(AppIcon.chevronLeft, color: AppColors.faint),
              ]),
            ),
          const _Open(),
          AppButton('حسابي وتسجيل الخروج', kind: ButtonKind.ghost, icon: AppIcon.user, height: 40, onPressed: () async => context.open('/warehouse/account')),
        ],
      ),
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard();

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: AppCard(
          onTap: () => context.open('/warehouse/release'),
          rim: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 23),
          child: Row(spacing: 12, children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(AppRadius.card)),
              child: const AppIconView(AppIcon.upload, size: 24, color: AppColors.onPrimary),
            ),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('إخراج سيارة إلى تاجر', style: AppText.section),
                Text('اختر التاجر ثم السيارات', style: AppText.caption),
              ]),
            ),
            const AppIconView(AppIcon.chevronLeft, color: AppColors.faint),
          ]),
        ),
      );
}

/// Shipments that wait for the keeper.
class _Open extends ConsumerWidget {
  const _Open();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shipments = ref.watch(openShipmentsProvider);
    final total = shipments.value?.total ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
      Row(children: [
        const Expanded(child: Text('بانتظار التسليم', style: AppText.section)),
        if (total > 0) AppBadge('$total', tone: Tone.warn),
      ]),
      switch (shipments) {
        AsyncValue(value: (:final items, total: _)?) when items.isEmpty => Text('لا توجد سيارات في الطريق حالياً', style: AppText.sm.on(AppColors.muted)),
        AsyncValue(value: (:final items, total: _)?) => Column(spacing: 12, children: [
            for (final shipment in items) ShipmentRow(shipment),
            if (total > items.length)
              AppButton('عرض الكل', kind: ButtonKind.ghost, icon: AppIcon.arrowLeft, height: 40, onPressed: () async => context.open('/warehouse/shipments')),
          ]),
        AsyncValue(:final error?) => Text(messageOf(error), style: AppText.sm.on(AppColors.danger)),
        _ => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      },
    ]);
  }
}
