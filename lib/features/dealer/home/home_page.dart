import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../../../models/car.dart';
import '../../../models/shipment.dart';
import '../account/balance_card.dart';
import '../dealer_providers.dart';

class DealerHomePage extends ConsumerWidget {
  const DealerHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(dealerHomeProvider);
    return AsyncView(
      home,
      onRetry: () => ref.invalidate(dealerHomeProvider),
      builder: (home) => AppPage(
        title: 'أهلاً، ${home.dealerName}',
        subtitle: ['تاجر رقم ${home.dealerNumber}', ?home.city].join(' · '),
        actions: [
          HeaderButton(AppIcon.notification,
              label: home.unreadNotifications == 0 ? 'الإشعارات' : 'الإشعارات، ${home.unreadNotifications} غير مقروءة',
              dot: home.unreadNotifications > 0,
              radius: const Radius.circular(14),
              onPressed: () => context.open('/notifications')),
        ],
        onRefresh: () async {
          ref.invalidate(heldCarsPreviewProvider);
          await reload(context, ref, dealerHomeProvider.future);
        },
        children: [
          for (final shipment in home.incoming)
            if (shipment.waiting.isNotEmpty) IncomingCard(shipment),
          BalanceCard(
            balance: home.balance,
            note: switch (home.lastPayment) {
              final payment? => 'آخر تسديد ${dinars(payment.amount)} · ${day(payment.date)}',
              null => 'لا يوجد تسديد بعد',
            },
            onStatement: () => context.open('/account/statement'),
          ),
          Row(spacing: 8, children: [
            _Action('تسجيل بيع', AppIcon.walletIncome, Tone.success, () => context.open('/sell')),
            _Action('الجرد', AppIcon.clipboardTasks, Tone.warn, () => context.open('/inventory'), count: home.openInventoryRequests),
            _Action('إرجاع سيارة', AppIcon.swap, Tone.info, () => context.open('/returns')),
          ]),
          // A car on its way comes first, so the list waits until it is received.
          if (home.incoming.every((shipment) => shipment.waiting.isEmpty)) const _Held(),
        ],
      ),
    );
  }
}

/// A car on its way, with the way to the receipt code.
class IncomingCard extends StatelessWidget {
  const IncomingCard(this.shipment, {super.key});

  final Shipment shipment;

  @override
  Widget build(BuildContext context) {
    final first = shipment.waiting.first;
    return AppCard(
      rim: Tone.info.rim,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Shipment.nameOf(shipment.waiting), style: AppText.section),
              Text('أمين المخزن: ${shipment.keeperName}', style: AppText.caption),
            ]),
          ),
          const Padding(padding: EdgeInsets.only(top: 9), child: AppBadge('في الطريق إليك', tone: Tone.warn)),
        ]),
        CarPictureBox(first.model, width: double.infinity, height: 96, pictureWidth: 160, pictureHeight: 96),
        AppButton('وصلت؟ اعرض رمز الاستلام', icon: AppIcon.scan, onPressed: () async => context.open('/shipments/${shipment.id}')),
      ]),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.icon, this.tone, this.onTap, {this.count = 0});

  final String label;
  final AppIcon icon;
  final Tone tone;
  final VoidCallback onTap;

  /// Shown as a small number when something waits for the dealer.
  final int count;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8.5),
            child: Column(spacing: 8, children: [
              Badge.count(
                count: count,
                isLabelVisible: count > 0,
                backgroundColor: AppColors.danger,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: tone.fill, borderRadius: const BorderRadius.all(AppRadius.control)),
                  child: AppIconView(icon, size: 22, color: tone.text),
                ),
              ),
              Text(label, style: AppText.label, textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}

class _Held extends ConsumerWidget {
  const _Held();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cars = ref.watch(heldCarsPreviewProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
      Row(children: [
        Expanded(child: Text(['في معرضك', if (cars.value case final page?) '(${page.totalCount})'].join(' '), style: AppText.section)),
        AppButton('عرض الكل', kind: ButtonKind.ghost, icon: AppIcon.arrowLeft, expand: false, height: 40, onPressed: () async => context.go('/cars')),
      ]),
      switch (cars) {
        AsyncValue(value: final page?) when page.items.isEmpty => Text('لا توجد سيارات في معرضك حالياً', style: AppText.sm.on(AppColors.muted)),
        AsyncValue(value: final page?) => Column(spacing: 12, children: [for (final car in page.items) HeldCarRow(car)]),
        AsyncValue(:final error?) => Text(messageOf(error), style: AppText.sm.on(AppColors.danger)),
        _ => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      },
    ]);
  }
}

class HeldCarRow extends StatelessWidget {
  const HeldCarRow(this.car, {super.key});

  final DealerCar car;

  @override
  Widget build(BuildContext context) => CarRow(
        model: car.model,
        title: car.title,
        caption: [daysAgo(car.days ?? 0), shortChassis(car.chassisNumber)].join(' · '),
        end: AppBadge(car.onConsignment ? 'أمانة' : 'فاتورة', tone: car.onConsignment ? Tone.warn : Tone.neutral),
        onTap: () => context.open('/cars/${car.id}'),
      );
}
