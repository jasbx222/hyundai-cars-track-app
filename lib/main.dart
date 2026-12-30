import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/media/photo_files.dart';

void main() {
  AppConfig.check();
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  deleteOldPhotos();
  // A failed reading shows its message with a button to try again, so nothing is repeated behind the person's back.
  runApp(ProviderScope(retry: (_, _) => null, child: const HyundaiTrackApp()));
}
