import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';

/// Asks before something that cannot be taken back.
Future<bool> confirm(BuildContext context, {required String title, required String body, required String action}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
          Text(title, style: AppText.title, textAlign: TextAlign.center),
          Text(body, style: AppText.sm.on(AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          AppButton(action, kind: ButtonKind.destructive, onPressed: () async => Navigator.pop(context, true)),
          AppButton('رجوع', kind: ButtonKind.secondary, onPressed: () async => Navigator.pop(context, false)),
        ]),
      ),
    ) ??
    false;
