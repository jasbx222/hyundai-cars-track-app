import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'surfaces.dart';

/// The wide box that asks for the first photo.
class CaptureBox extends StatelessWidget {
  const CaptureBox({super.key, required this.title, required this.hint, required this.onTap, this.height = 112});

  final String title;
  final String hint;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: AppCard(
          onTap: onTap,
          fill: AppColors.bg,
          rim: Tone.info.rim,
          padding: EdgeInsets.zero,
          child: Container(
            constraints: BoxConstraints(minHeight: height - 2),
            alignment: Alignment.center,
            child: Column(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.soft, borderRadius: BorderRadius.all(AppRadius.card)),
                child: const AppIconView(AppIcon.cloudUpload, size: 24),
              ),
              Text(title, style: AppText.label),
              Text(hint, style: AppText.caption),
            ]),
          ),
        ),
      );
}

/// The photos taken so far, each with a button that drops it.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.photos, required this.onAdd, required this.onRemove});

  final List<XFile> photos;
  final VoidCallback? onAdd;
  final ValueChanged<XFile> onRemove;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final photo in photos)
          SizedBox.square(
            dimension: 84,
            child: Stack(fit: StackFit.expand, children: [
              ClipRRect(borderRadius: const BorderRadius.all(AppRadius.control), child: TakenPhoto(photo)),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: IconButton(
                  tooltip: 'حذف الصورة',
                  onPressed: () => onRemove(photo),
                  style: IconButton.styleFrom(backgroundColor: AppColors.card, minimumSize: const Size.square(28), padding: EdgeInsets.zero),
                  icon: const AppIconView(AppIcon.closeX, size: 14, color: AppColors.danger),
                ),
              ),
            ]),
          ),
        if (onAdd case final add?)
          Semantics(
            button: true,
            label: 'إضافة صورة',
            child: Material(
              color: AppColors.card,
              shape: RoundedRectangleBorder(borderRadius: const BorderRadius.all(AppRadius.control), side: BorderSide(color: Tone.info.rim)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: add, child: const SizedBox.square(dimension: 84, child: Center(child: AppIconView(AppIcon.plusOnly, size: 22)))),
            ),
          ),
      ]);
}

/// A photo that is still only on the phone.
class TakenPhoto extends StatefulWidget {
  const TakenPhoto(this.photo, {super.key, this.fit = BoxFit.cover});

  final XFile photo;
  final BoxFit fit;

  @override
  State<TakenPhoto> createState() => _TakenPhotoState();
}

class _TakenPhotoState extends State<TakenPhoto> {
  late final Future<Uint8List> _bytes = widget.photo.readAsBytes();

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _bytes,
        builder: (context, snapshot) => snapshot.data == null
            ? const ColoredBox(color: AppColors.inset)
            : Image.memory(snapshot.data!, fit: widget.fit, cacheWidth: 400, excludeFromSemantics: true),
      );
}
