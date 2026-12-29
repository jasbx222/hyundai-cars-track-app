import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'surfaces.dart';

/// The studio picture of a model. A model without one shows the store icon, never another car.
class CarPicture extends StatelessWidget {
  const CarPicture(this.model, {super.key, required this.width, required this.height, this.radius = 8, this.fit = BoxFit.cover});

  final String model;
  final double width;
  final double height;
  final double radius;
  final BoxFit fit;

  static const _pictures = {
    'tucson': ['tucson', 'توسان', 'توسون'],
    'santa_fe': ['santafe', 'سنتافي', 'سانتافي'],
    'ioniq_5': ['ioniq5', 'ايونك5', 'ايونيك5'],
    'creta': ['creta', 'كريتا'],
  };

  static String? assetOf(String model) {
    final name = model.toLowerCase().replaceAll(RegExp(r'[\s\-_]'), '').replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('٥', '5');
    for (final MapEntry(:key, :value) in _pictures.entries) {
      if (value.any(name.contains)) return 'assets/cars/$key.webp';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final asset = assetOf(model);
    if (asset == null) {
      return SizedBox(width: width, height: height, child: Center(child: AppIconView(AppIcon.store, size: height * 0.45, color: AppColors.faint)));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(asset, width: width, height: height, fit: fit, excludeFromSemantics: true),
    );
  }
}

/// The picture inside its tinted box, as the lists show it.
class CarPictureBox extends StatelessWidget {
  const CarPictureBox(this.model, {super.key, this.width = 64, this.height = 48, this.pictureWidth = 60, this.pictureHeight = 40});

  const CarPictureBox.wide(String model, {Key? key}) : this(model, key: key, pictureWidth: 64, pictureHeight: 44);
  const CarPictureBox.large(String model, {Key? key}) : this(model, key: key, width: 72, height: 52, pictureWidth: 72, pictureHeight: 48);

  final String model;
  final double width;
  final double height;
  final double pictureWidth;
  final double pictureHeight;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.inset, borderRadius: BorderRadius.all(AppRadius.control)),
        child: CarPicture(model, width: pictureWidth, height: pictureHeight),
      );
}

/// One car on a line: picture, name, a line of details and something at the end.
class CarRow extends StatelessWidget {
  const CarRow({super.key, required this.model, required this.title, required this.caption, this.end, this.onTap, this.selected, this.severalAllowed = false, this.widePicture = false, this.large = false});

  final String model;
  final String title;
  final String caption;
  final Widget? end;
  final VoidCallback? onTap;

  /// Set on lists where cars are picked.
  final bool? selected;

  /// The mark is a square when more than one car can be picked.
  final bool severalAllowed;

  /// The picture fills the width of its box.
  final bool widePicture;

  /// A row of 80 instead of 72, with a larger picture.
  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: AppCard(
          onTap: onTap,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: large ? 13 : 11),
          fill: selected == true ? AppColors.soft : AppColors.card,
          rim: selected == true ? AppColors.primary : AppColors.rim,
          child: Row(spacing: 12, children: [
            if (selected case final selected?) SelectionDot(selected: selected, square: severalAllowed),
            large ? CarPictureBox.large(model) : (widePicture ? CarPictureBox.wide(model) : CarPictureBox(model)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(caption, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            ?end,
          ]),
        ),
      );
}

class SelectionDot extends StatelessWidget {
  const SelectionDot({super.key, required this.selected, this.square = false});

  final bool selected;
  final bool square;

  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.card,
          borderRadius: BorderRadius.circular(square ? 6 : 11),
          border: Border.all(color: selected ? AppColors.primary : AppColors.input),
        ),
        child: selected ? const AppIconView(AppIcon.checkmark, size: 14, color: AppColors.onPrimary) : null,
      );
}

/// The bar that keeps the car in sight during a sale.
class CarStrip extends StatelessWidget {
  const CarStrip({super.key, required this.title, required this.chassis, this.tone});

  final String title;
  final String chassis;
  final Tone? tone;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: tone?.fill ?? AppColors.inset,
          border: tone == null ? null : Border.all(color: tone!.rim),
          borderRadius: const BorderRadius.all(AppRadius.card),
        ),
        child: Row(spacing: 12, children: [
          Expanded(child: Text(title, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text(chassis, style: AppText.caption, textDirection: TextDirection.ltr),
        ]),
      );
}
