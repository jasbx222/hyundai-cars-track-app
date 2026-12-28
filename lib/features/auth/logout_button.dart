import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/dialogs.dart';
import '../../providers.dart';

class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton('تسجيل الخروج', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: () async {
        if (await confirm(context, title: 'تسجيل الخروج؟', body: 'تحتاج كلمة المرور حتى تدخل مرة ثانية.', action: 'تسجيل الخروج')) {
          await ref.read(authControllerProvider.notifier).logout();
        }
      });
}
