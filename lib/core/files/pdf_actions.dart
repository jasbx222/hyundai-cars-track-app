import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../widgets/app_page.dart';

/// Reads a PDF from the server and hands it to the share sheet or to a place the person picks.
Future<void> sharePdf(BuildContext context, String name, Future<Uint8List> Function() read) => attempt(context, () async {
      await _share(name, await read());
    });

Future<void> _share(String name, Uint8List bytes) =>
    SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: '$name.pdf')], fileNameOverrides: ['$name.pdf']));

Future<void> savePdf(BuildContext context, String name, Future<Uint8List> Function() read) => attempt(context, () async {
      final bytes = await read();
      try {
        final saved = await FilePicker.saveFile(fileName: '$name.pdf', bytes: bytes, mimeType: 'application/pdf');
        if (saved != null && context.mounted) showMessage(context, 'حُفظ الملف $name.pdf');
      } on PlatformException {
        // Some phones have no files app to pick a place in. The share sheet still gets the file out.
        await _share(name, bytes);
      }
    });
