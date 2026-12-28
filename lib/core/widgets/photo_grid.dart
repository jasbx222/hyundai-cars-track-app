import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'remote_image.dart';
import 'surfaces.dart';

/// Photos that the server keeps, two in a row. A tap opens one on the whole screen.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid(this.photos, {super.key, this.shrinkWrap = false});

  /// File id and label of each photo.
  final List<(String, String)> photos;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => GridView.count(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        padding: shrinkWrap ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 8, 16, 24),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          for (final (id, label) in photos)
            AppCard(
              padding: EdgeInsets.zero,
              onTap: () => showDialog<void>(context: context, builder: (_) => _FullPhoto(id, label)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: RemoteImage(id, label: label)),
                Padding(padding: const EdgeInsets.all(8), child: Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ),
        ],
      );
}

class _FullPhoto extends StatelessWidget {
  const _FullPhoto(this.fileId, this.label);

  final String fileId;
  final String label;

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
        backgroundColor: AppColors.black,
        child: SafeArea(
          child: Stack(children: [
            Positioned.fill(child: InteractiveViewer(maxScale: 5, child: RemoteImage(fileId, label: label, fit: BoxFit.contain))),
            PositionedDirectional(top: 8, end: 16, child: HeaderButton(AppIcon.closeX, label: 'إغلاق', onPressed: () => Navigator.pop(context))),
          ]),
        ),
      );
}
