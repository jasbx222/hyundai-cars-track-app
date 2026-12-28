import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../../auth/auth_controller.dart';
import '../dealer_providers.dart';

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
    return AppPage(
      title: 'حسابي',
      onRefresh: () => reload(context, ref, dealerHomeProvider.future),
      children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          onTap: () => context.push('/profile'),
          child: Row(spacing: 12, children: [
            CircleAvatar(radius: 28, backgroundColor: AppColors.soft, child: Text(initialOf(name), style: AppText.section.on(AppColors.highlight))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: AppText.section),
                Text(['تاجر رقم ${me.dealerNumber ?? me.userName}', ?home?.city].join(' · '), style: AppText.caption),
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
              onTap: () => context.push('/account/statement'),
            ),
            MenuRow(
              icon: AppIcon.receipt,
              title: 'الفواتير والأمانات',
              caption: home == null ? 'المبالغ والاستحقاق' : 'لديك ${carCount(home.onConsignment)} أمانة',
              onTap: () => context.push('/account/statement?tab=invoices'),
            ),
            MenuRow(icon: AppIcon.swap, title: 'طلبات الإرجاع', caption: 'متابعة الطلبات أو طلب جديد', onTap: () => context.push('/returns')),
            MenuRow(
                icon: AppIcon.notification,
                title: 'الإشعارات',
                caption: unread == 0 ? 'لا يوجد جديد' : '$unread غير مقروءة',
                onTap: () => context.push('/notifications')),
            MenuRow(
                icon: AppIcon.lock, title: 'تغيير كلمة المرور', caption: 'تنتهي الجلسات الأخرى بعد التغيير', last: true, onTap: () => context.push('/password')),
          ]),
        ),
        const LogoutButton(),
      ],
    );
  }
}

/// The first letter of a name, without the word that every showroom starts with.
String initialOf(String name) {
  final words = name.split(' ').where((word) => word.isNotEmpty && word != 'معرض').toList();
  final word = (words.isEmpty ? name : words.first).replaceFirst(RegExp('^ال(?=.)'), '');
  return word.isEmpty ? '؟' : word.characters.first;
}

class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.title, required this.caption, required this.onTap, this.last = false});

  final AppIcon icon;
  final String title;
  final String caption;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
            child: Row(spacing: 12, children: [
              IconTile(icon, size: 36, iconSize: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: AppText.label),
                  Text(caption, style: AppText.caption),
                ]),
              ),
              const AppIconView(AppIcon.chevronLeft, size: 16, color: AppColors.muted),
            ]),
          ),
        ),
      );
}

class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton('تسجيل الخروج', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: () async {
        if (await confirm(context, title: 'تسجيل الخروج؟', body: 'تحتاج كلمة المرور حتى تدخل مرة ثانية.', action: 'تسجيل الخروج')) {
          await ref.read(authControllerProvider.notifier).logout();
        }
      });
}
