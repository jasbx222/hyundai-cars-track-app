import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';

/// Reads the chassis number from the label of a car. Null when the person closes the page.
Future<String?> scanChassis(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<String>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const ScanPage()));

/// The chassis number inside a scanned label, or null. A chassis number has 17 characters and never the letters I, O or Q.
/// Labels often add a letter or more data around it.
String? chassisIn(String? label) => RegExp('[A-HJ-NPR-Z0-9]{17}').firstMatch((label ?? '').toUpperCase())?.group(0);

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _found = false;

  void _read(BarcodeCapture capture) {
    if (_found) return;
    final chassis = capture.barcodes.map((barcode) => chassisIn(barcode.rawValue)).nonNulls.firstOrNull;
    if (chassis == null) return;
    _found = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, chassis);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(spacing: 16, children: [
              Row(children: [
                Expanded(child: Text('مسح الشاصي', style: AppText.title.on(AppColors.onPrimary))),
                HeaderButton(AppIcon.closeX, label: 'إغلاق', onPressed: () => Navigator.pop(context)),
              ]),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(AppRadius.card),
                  child: MobileScanner(
                    onDetect: _read,
                    errorBuilder: (_, error) => ColoredBox(
                      color: AppColors.black,
                      child: Center(
                        child: Text(
                            error.errorCode == MobileScannerErrorCode.permissionDenied
                                ? 'اسمح للتطبيق باستخدام الكاميرا من إعدادات الهاتف ثم أعد المحاولة'
                                : 'تعذّر فتح الكاميرا، اكتب رقم الشاصي بدلاً من المسح',
                            textAlign: TextAlign.center,
                            style: AppText.sm.on(AppColors.onPrimary)),
                      ),
                    ),
                  ),
                ),
              ),
              Text('وجّه الكاميرا على ملصق رقم الشاصي، تحت الزجاج الأمامي أو على باب السائق',
                  textAlign: TextAlign.center, style: AppText.sm.on(AppColors.onPrimary)),
            ]),
          ),
        ),
      );
}
