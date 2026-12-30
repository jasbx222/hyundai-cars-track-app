import 'dart:io';

import 'package:camera/camera.dart' show XFile;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// The camera leaves its files in the cache of the app. Identities and cars have no reason to stay there once they are sent.
Future<void> deletePhotos(Iterable<XFile?> photos) async {
  if (kIsWeb) return;
  for (final photo in photos.nonNulls) {
    await _delete(File(photo.path));
  }
}

/// What was taken and never sent the last time the app was open, and the statements that were shared from folders of their own.
/// Only for the start of the app, before a page can hold a photo.
Future<void> deleteOldPhotos() async {
  if (kIsWeb) return;
  try {
    await for (final file in (await getTemporaryDirectory()).list(recursive: true, followLinks: false)) {
      if (file is File && const ['.jpg', '.jpeg', '.mp4', '.pdf'].any(file.path.toLowerCase().endsWith)) await _delete(file);
    }
  } on Exception {
    // They are tried again at the next start.
  }
}

Future<void> _delete(File file) async {
  try {
    await file.delete();
  } on FileSystemException {
    // Already gone.
  }
}
