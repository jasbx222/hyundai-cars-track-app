import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_page.dart';
import '../../providers.dart';
import '../auth/auth_controller.dart';
import '../dealer/account/account_page.dart';

/// The warehouse part comes after the dealer part. Until then a keeper can sign in and out, and is told so.
class WarehouseHomePage extends ConsumerWidget {
  const WarehouseHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = switch (ref.watch(authControllerProvider)) { SignedIn(:final me) => me, _ => null };
    return AppPage(
      title: 'أهلاً، ${me?.fullName ?? ''}',
      subtitle: me?.warehouseName,
      bottom: const [LogoutButton()],
      body: const Center(child: CenteredMessage(icon: AppIcon.warehouse, title: 'قسم المخزن قيد الإنشاء', body: 'شاشات أمين المخزن تُضاف في النسخة القادمة')),
    );
  }
}
