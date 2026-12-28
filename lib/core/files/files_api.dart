import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:dio/dio.dart';

import '../../models/enums.dart';
import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../api/json.dart';

/// Files go up first. The id that comes back is sent with the operation that needs the file.
class FilesApi {
  const FilesApi(this._client);

  static const maxImageBytes = 5 * 1024 * 1024;
  static const maxVideoBytes = 50 * 1024 * 1024;

  final ApiClient _client;

  Future<String> upload(XFile file, FileCategory category, {void Function(double progress)? onProgress}) async {
    final length = await file.length();
    final limit = category == FileCategory.inventoryVideo ? maxVideoBytes : maxImageBytes;
    // Checked here too, so nobody waits for a long upload that the server will refuse.
    if (length > limit) {
      throw ApiException('file.too_large', 'حجم الملف أكبر من المسموح (${limit ~/ (1024 * 1024)} ميغابايت)');
    }

    final uploaded = await _client.upload(
      'files',
      () => FormData.fromMap({
        'category': category.apiName,
        'file': MultipartFile.fromStream(() => file.openRead(), length, filename: _name(file, category)),
      }),
      onProgress: onProgress == null ? null : (sent, total) => onProgress(total <= 0 ? 0 : sent / total),
    );
    return uploaded.str('id');
  }

  /// The browser gives a camera photo no name, and a part without a name does not count as a file.
  String _name(XFile file, FileCategory category) =>
      file.name.isNotEmpty ? file.name : (category == FileCategory.inventoryVideo ? 'video.mp4' : 'photo.jpg');

  Future<List<String>> uploadAll(Iterable<XFile> files, FileCategory category) =>
      Future.wait([for (final file in files) upload(file, category)]);

  Future<Uint8List> bytes(String id) async => Uint8List.fromList(await _client.download('files/$id'));
}
