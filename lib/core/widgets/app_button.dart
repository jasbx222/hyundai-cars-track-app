import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

enum ButtonKind {
  primary(AppColors.primary, null, AppColors.onPrimary, AppColors.onPrimary),
  secondary(AppColors.card, AppColors.input, AppColors.fg, AppColors.highlight),
  destructive(AppColors.card, Color(0xFFF3C9C5), AppColors.danger, AppColors.danger),
  ghost(Colors.transparent, null, AppColors.highlight, AppColors.highlight);

  const ButtonKind(this.fill, this.rim, this.text, this.icon);
  final Color fill;
  final Color? rim;
  final Color text;
  final Color icon;
}

/// While [onPressed] runs the button shows progress and ignores more taps, so nothing is sent twice.
class AppButton extends StatefulWidget {
  const AppButton(this.label, {super.key, required this.onPressed, this.kind = ButtonKind.primary, this.icon, this.expand = true, this.height = 48});

  final String label;
  final Future<void> Function()? onPressed;
  final ButtonKind kind;
  final AppIcon? icon;
  final bool expand;
  final double height;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final enabled = widget.onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Material(
        color: kind.fill,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(AppRadius.card),
          side: kind.rim == null ? BorderSide.none : BorderSide(color: kind.rim!),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled && !_busy ? _run : null,
          child: Container(
            constraints: BoxConstraints(minHeight: widget.height, minWidth: widget.expand ? double.infinity : 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            alignment: widget.expand ? Alignment.center : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                if (_busy)
                  SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kind.icon))
                else if (widget.icon case final icon?)
                  AppIconView(icon, color: kind.icon),
                Flexible(child: Text(widget.label, textAlign: TextAlign.center, style: AppText.sm.on(kind.text))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The square button of the page header.
class HeaderButton extends StatelessWidget {
  const HeaderButton(this.icon, {super.key, required this.label, required this.onPressed, this.dot = false, this.radius = AppRadius.card});

  final AppIcon icon;

  /// Read by screen readers.
  final String label;
  final VoidCallback? onPressed;

  /// The red dot that says something is new.
  final bool dot;
  final Radius radius;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(radius), side: const BorderSide(color: AppColors.input)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 40,
              child: Stack(alignment: Alignment.center, children: [
                AppIconView(icon),
                if (dot)
                  const PositionedDirectional(
                    end: 8,
                    top: 8,
                    child: DecoratedBox(
                        decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle), child: SizedBox.square(dimension: 8)),
                  ),
              ]),
            ),
          ),
        ),
      );
}
