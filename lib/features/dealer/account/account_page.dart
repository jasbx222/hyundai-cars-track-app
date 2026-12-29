import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../../auth/auth_controller.dart';
import '../dealer_providers.dart';
import '../../../core/widgets/menu.dart';
import '../../auth/logout_button.dart';

class DealerAccountPage extends ConsumerWidget {
  const DealerAccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn) return const SizedBox.shrink();
    final me = auth.me;
    final home = ref.watch(dealerHomeProvider).value;
    final name = me.dealerName ?? me.fullName;
    final unread = home?.unreadNotifications ?? 0;
    final place = [?home?.city, ?home?.address].join('، ');
    return AppPage(
      title: 'حسابي',
      onRefresh: () => reload(context, ref, dealerHomeProvider.future),
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          onTap: () => context.open('/profile'),
          child: Row(spacing: 12, children: [
            NameMark(name, radius: 28),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: AppText.section),
                Text(['تاجر رقم ${me.dealerNumber ?? me.userName}', if (place.isNotEmpty) place].join(' · '), style: AppText.caption),
              ]),
            ),
          ]),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(children: [
            MenuRow(
              icon: AppIcon.cashWallet,
              title: 'كشف الحساب',
              caption: switch (home?.balance) {
                final balance? when balance.sign == BalanceSign.owed => 'المطلوب ${dinars(balance.amount)}',
                final balance? when balance.isAdvance => 'دفعت مقدماً (${dinars(balance.amount.abs())})',
                null => 'الحركات والرصيد',
                _ => 'مسدد بالكامل',
              },
              onTap: () => context.open('/account/statement'),
            ),
            MenuRow(
              icon: AppIcon.receipt,
              title: 'الفواتير والأمانات',
              caption: home == null
                  ? 'المبالغ والاستحقاق'
                  : '${countOf(home.invoiceCount, one: 'فاتورة واحدة', two: 'فاتورتان', few: 'فواتير', many: 'فاتورة')} · ${home.onConsignment} أمانة',
              onTap: () => context.open('/account/statement?tab=invoices'),
            ),
            MenuRow(
                icon: AppIcon.swap,
                title: 'طلبات الإرجاع',
                caption: switch (home?.returnsWaiting ?? 0) {
                  0 => 'متابعة الطلبات أو طلب جديد',
                  1 => 'طلب بانتظار الموافقة',
                  final count => '${countOf(count, one: '', two: 'طلبان', few: 'طلبات', many: 'طلباً')} بانتظار الموافقة',
                },
                onTap: () => context.open('/returns')),
            MenuRow(
                icon: AppIcon.notification,
                title: 'الإشعارات',
                caption: unread == 0 ? 'لا يوجد جديد' : '$unread غير مقروءة',
                onTap: () => context.open('/notifications')),
            MenuRow(
                icon: AppIcon.lock,
                title: 'تغيير كلمة المرور',
                caption: switch (home?.passwordChangedAt) {
                  final at? => 'آخر تغيير ${daysBefore(-daysUntil(baghdad(at)))}',
                  null => 'تنتهي الجلسات الأخرى بعد التغيير',
                },
                last: true,
                onTap: () => context.open('/password')),
          ]),
        ),
        const LogoutButton(),
      ],
    );
  }
}
