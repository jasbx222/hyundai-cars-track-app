import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The two-tone icons of the design. The second tone is an opacity inside the file, so one colour paints both.
enum AppIcon {
  arrowLeft, arrowRight, barcode, box, buildingOffice, calendar, call, cashWallet, category, checkCircle, checkmark, chevronDown, chevronLeft,
  clipboardTasks, closeX, cloudUpload, danger, discount, document, download, edit, filter, home, image, infoCircle, iphone, location, lock,
  navLogout, notification, offline, plusOnly, receipt, refreshRight, scan, search, share, shieldDone, show, store, swap, timeCircle, upload, user, video,
  walletIncome, warehouse;

  String get asset => 'assets/icons/$name.svg';
}

class AppIconView extends StatelessWidget {
  const AppIconView(this.icon, {super.key, this.size = 18, this.color = AppColors.highlight});

  final AppIcon icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(icon.asset,
      width: size, height: size, colorFilter: ColorFilter.mode(color, BlendMode.srcIn), excludeFromSemantics: true);
}

/// An icon on a tinted square, used at the start of rows and on the shortcuts of the home page.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.tone = Tone.info, this.size = 40, this.iconSize = 22, this.circle = false});

  final AppIcon icon;
  final Tone tone;
  final double size;
  final double iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: tone.fill, borderRadius: circle ? BorderRadius.circular(size) : const BorderRadius.all(AppRadius.control)),
        child: AppIconView(icon, size: iconSize, color: tone.text),
      );
}
