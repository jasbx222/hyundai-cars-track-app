import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Files are private, so a picture is read with the session of the person. It stays in memory only while it is on screen.
final fileBytesProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, id) => ref.watch(filesApiProvider).bytes(id));

class RemoteImage extends ConsumerWidget {
  const RemoteImage(this.fileId, {super.key, required this.label, this.width, this.height, this.fit = BoxFit.cover});

  final String fileId;
  final String label;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(fileBytesProvider(fileId));
    return Semantics(
      image: true,
      label: label,
      child: Container(
        width: width,
        height: height,
        color: AppColors.inset,
        alignment: Alignment.center,
        child: switch (bytes) {
          AsyncValue(:final value?) => Image.memory(value,
              width: width, height: height, fit: fit, errorBuilder: (_, _, _) => const AppIconView(AppIcon.image, size: 22, color: AppColors.faint)),
          AsyncValue(error: _?) => IconButton(
              tooltip: 'إعادة تحميل الصورة',
              onPressed: () => ref.invalidate(fileBytesProvider(fileId)),
              icon: const AppIconView(AppIcon.refreshRight, size: 22, color: AppColors.muted)),
          _ => const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        },
      ),
    );
  }
}
