import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/navigation.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/menu.dart';
import '../../../core/widgets/surfaces.dart';
import '../../auth/logout_button.dart';
import '../warehouse_providers.dart';
import 'home_page.dart';

class WarehouseAccountPage extends ConsumerWidget {
  const WarehouseAccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(keeperProvider);
    if (me == null) return const SizedBox.shrink();
    return AppPage(title: 'حسابي', children: [
      AppCard(
        padding: const EdgeInsets.all(16),
        onTap: () => context.open('/profile'),
        child: Row(spacing: 12, children: [
          NameMark(me.fullName, radius: 28),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(me.fullName, style: AppText.section),
              Text([roleName(me), ?me.warehouseName].join(' · '), style: AppText.caption),
            ]),
          ),
        ]),
      ),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(children: [
          MenuRow(icon: AppIcon.document, title: 'التسليمات', caption: 'بالطريق، تحتاج إجراء، والمكتملة', onTap: () => context.open('/warehouse/shipments')),
          MenuRow(icon: AppIcon.swap, title: 'المرتجعات', caption: 'سيارات راجعة من التجار', onTap: () => context.open('/warehouse/returns')),
          MenuRow(
              icon: AppIcon.lock, title: 'تغيير كلمة المرور', caption: 'تنتهي الجلسات الأخرى بعد التغيير', last: true, onTap: () => context.open('/password')),
        ]),
      ),
      const LogoutButton(),
    ]);
  }
}
