import 'dart:io';

import 'package:camera/camera.dart' show XFile;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hyundai_track/core/media/photo_files.dart';

/// Photos of identities do not stay on the phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory cache;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('cache');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => cache.path);
  });
  tearDown(() => cache.deleteSync(recursive: true));

  File file(String name) => File('${cache.path}/$name')..writeAsStringSync('x');
  List<String> left() => [for (final entry in cache.listSync()) entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty)]..sort();

  test('what the camera left behind goes when the app starts, and nothing else', () async {
    Directory('${cache.path}/other').createSync();
    for (final name in ['CAP1.jpg', 'REC1.mp4', 'TR-0001.pdf', 'settings.bin', 'other/statement.pdf', 'other/kept.bin']) {
      file(name);
    }
    await deleteOldPhotos();
    expect(left(), ['other', 'settings.bin']);
    expect(Directory('${cache.path}/other').listSync().single.path, endsWith('kept.bin'));
  });

  test('a photo goes once it is sent, also when it is already gone', () async {
    final photo = XFile(file('CAP2.jpg').path);
    await deletePhotos([photo, null]);
    await deletePhotos([photo]);
    expect(left(), isEmpty);
  });
}
