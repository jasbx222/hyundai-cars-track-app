import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/app_theme.dart';
import 'widgets/app_page.dart';

/// Goes up after every change the person makes, so the pages that show server data read it again.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;

  void changed() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);

/// Reads [provider] again for a pull to refresh. What is on screen stays when it fails.
Future<void> reload<T>(BuildContext context, WidgetRef ref, Refreshable<Future<T>> provider) async {
  try {
    final _ = await ref.refresh(provider);
  } on Object catch (error) {
    if (context.mounted) showMessage(context, messageOf(error), tone: Tone.danger);
  }
}
