import 'package:material_ui/material_ui.dart';

/// Colour names and values are the variables of the Figma collection "Hyundai v2".
abstract final class AppColors {
  static const bg = Color(0xFFF6F8FB);
  static const card = Color(0xFFFFFFFF);
  static const rim = Color(0xFFE4EAF2);
  static const input = Color(0xFFD8E0EB);
  static const inset = Color(0xFFF1F4F9);
  static const fg = Color(0xFF1A1A1A);
  static const muted = Color(0xFF6C7278);
  static const faint = Color(0xFF9AA1AB);
  static const primary = Color(0xFF0B223D);
  static const onPrimary = Color(0xFFFFFFFF);
  static const soft = Color(0xFFE8EEF7);
  static const highlight = Color(0xFF0B3F8C);
  static const danger = Color(0xFFBC2F25);
  static const success = Color(0xFF1B7A44);
  static const black = Color(0xFF0C0E12);
}

/// The status colours: text, background and border.
enum Tone {
  neutral(Color(0xFF3F4E6B), Color(0xFFF1F3F7), Color(0xFFDDE2EB)),
  info(Color(0xFF0B3F8C), Color(0xFFE9F0FB), Color(0xFFC9D8F2)),
  success(Color(0xFF1B7A44), Color(0xFFE6F4EC), Color(0xFFC0E2CE)),
  warn(Color(0xFF9A5200), Color(0xFFFFF3E2), Color(0xFFF4D7AC)),
  danger(Color(0xFFBC2F25), Color(0xFFFDECEA), Color(0xFFF3C9C5));

  const Tone(this.text, this.fill, this.rim);
  final Color text;
  final Color fill;
  final Color rim;
}

/// The text styles of the design, under the same names. The regular one uses the "Text" weight of the font,
/// because it is as dark as the regular weight of the design's font.
abstract final class AppText {
  static const title = TextStyle(fontSize: 18, height: 28 / 18, fontWeight: FontWeight.w700, color: AppColors.fg);
  static const section = TextStyle(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w700, color: AppColors.fg);
  static const body = TextStyle(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w400, color: AppColors.fg);
  static const sm = TextStyle(fontSize: 14, height: 21 / 14, fontWeight: FontWeight.w400, color: AppColors.fg);

  /// "Medium" in the design. The medium weight of its font is as dark as the semi-bold of this one.
  static const label = TextStyle(fontSize: 14, height: 21 / 14, fontWeight: FontWeight.w600, color: AppColors.fg);
  static const strong = TextStyle(fontSize: 14, height: 21 / 14, fontWeight: FontWeight.w700, color: AppColors.fg);
  static const caption = TextStyle(fontSize: 12, height: 18 / 12, fontWeight: FontWeight.w400, color: AppColors.muted);
  static const figure = TextStyle(fontSize: 21, height: 28 / 21, fontWeight: FontWeight.w700, color: AppColors.fg);
}

extension Coloured on TextStyle {
  TextStyle on(Color color) => copyWith(color: color);
}

abstract final class AppRadius {
  static const control = Radius.circular(12);
  static const card = Radius.circular(16);
}

abstract final class AppTheme {
  /// The design uses "thmanyah sans". Its licence does not allow passing the files on, so the app ships
  /// IBM Plex Sans Arabic (OFL). To change the font, add the files in pubspec.yaml and change this name.
  static const fontFamily = 'IBM Plex Sans Arabic';

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.highlight).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.highlight,
      surface: AppColors.card,
      onSurface: AppColors.fg,
      error: AppColors.danger,
      outline: AppColors.input,
    );
    return ThemeData(
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.bg,
      // The same sizes in a browser as on a phone.
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.highlight),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.primary),
    );
  }
}
