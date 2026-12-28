import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../core/widgets/loading.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';
import '../warehouse_widgets.dart';

/// The dealer's code hands the cars over. Only the server can say that it is right, so nothing is accepted without a connection.
class DeliverPage extends ConsumerStatefulWidget {
  const DeliverPage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  ConsumerState<DeliverPage> createState() => _DeliverPageState();
}

class _DeliverPageState extends ConsumerState<DeliverPage> {
  static const _length = 6;

  String _code = '';
  String? _problem;
  bool _checking = false;
  bool _offline = false;
  int _delivered = 0;

  String get _fail => '/warehouse/shipments/${widget.shipmentId}/fail';

  void _digit(String digit) {
    // The first key after a wrong code starts a new one.
    final code = _problem == null ? _code : '';
    if (code.length == _length) return;
    setState(() {
      _code = code + digit;
      _problem = null;
    });
    if (_code.length == _length) _check();
  }

  void _erase() => setState(() {
        _code = _problem != null || _code.isEmpty ? '' : _code.substring(0, _code.length - 1);
        _problem = null;
      });

  Future<void> _check() async {
    final cars = ref.read(warehouseShipmentProvider(widget.shipmentId)).value?.waiting.length ?? 0;
    setState(() => _checking = true);
    try {
      await ref.read(warehouseApiProvider).confirmDelivery(widget.shipmentId, _code);
      if (mounted) _done(cars);
    } on ApiException catch (error) {
      if (mounted) await _failed(error);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _done(int cars) {
    HapticFeedback.mediumImpact();
    setState(() => _delivered = cars);
    ref.read(dataVersionProvider.notifier).changed();
  }

  Future<void> _failed(ApiException error) async {
    if (error.isOffline) return setState(() => _offline = true);
    // The answer to an earlier try may have been lost on the way, so look at what the server has.
    if (error.code == 'shipment.not_awaiting_code') {
      try {
        final now = await ref.read(warehouseApiProvider).shipment(widget.shipmentId);
        if (!mounted) return;
        if (now.waiting.isEmpty && now.deliveredAt != null) return _done(now.cars.length - now.stopped.length);
      } on ApiException {
        // The message below is enough.
      }
      if (!mounted) return;
    }
    HapticFeedback.heavyImpact();
    setState(() => _problem = error.message);
  }

  @override
  Widget build(BuildContext context) {
    final shipment = ref.watch(warehouseShipmentProvider(widget.shipmentId));
    if (_delivered > 0) return _Delivered(count: _delivered, dealer: shipment.value?.dealerName ?? 'التاجر');
    if (_offline) {
      return AppPage(
        title: 'تأكيد التسليم',
        bottom: [
          AppButton('إعادة المحاولة', icon: AppIcon.refreshRight, onPressed: () async {
            setState(() => _offline = false);
            if (_code.length == _length) await _check();
          }),
          AppButton('تعذّر التسليم', kind: ButtonKind.destructive, icon: AppIcon.closeX, onPressed: () async => context.open(_fail)),
        ],
        body: const Center(
          child: CenteredMessage(
              icon: AppIcon.offline, tone: Tone.warn, title: 'لا يوجد اتصال بالإنترنت', body: 'تعذّر التحقق من الرمز. لا تسلّم السيارة قبل قبوله.'),
        ),
      );
    }
    final waiting = shipment.value?.waiting ?? const [];
    return AppPage(
      title: 'تأكيد التسليم',
      actions: [
        HeaderButton(AppIcon.infoCircle, label: 'تفاصيل التسليم', onPressed: () => context.open('/warehouse/shipments/${widget.shipmentId}')),
      ],
      bottom: [
        if (waiting.isNotEmpty) AppButton('تعذّر التسليم؟', kind: ButtonKind.ghost, height: 40, onPressed: () async => context.open(_fail)),
      ],
      body: AsyncView(
        shipment,
        onRetry: () => ref.invalidate(warehouseShipmentProvider(widget.shipmentId)),
        builder: (shipment) => shipment.waiting.isEmpty
            ? const Center(child: CenteredMessage(title: 'لا توجد سيارة تنتظر الرمز', body: 'تغيّرت حالة هذا التسليم'))
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: _content(shipment)),
      ),
    );
  }

  List<Widget> _content(Shipment shipment) => [
        DeliveryStrip(shipment, shipment.waiting),
        const SizedBox(height: 12),
        const Text('رمز التاجر', textAlign: TextAlign.center, style: AppText.section),
        const SizedBox(height: 12),
        CodeBoxes.typed(_code, length: _length, wrong: _problem != null),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 22),
          child: Center(
            child: switch (_problem) {
              final problem? => Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                  const AppIconView(AppIcon.danger, size: 16, color: AppColors.danger),
                  Flexible(child: Text(problem, textAlign: TextAlign.center, style: AppText.caption.on(AppColors.danger))),
                ]),
              null when _checking => const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              null => const Text('اطلب الرمز من التاجر بعد فحص السيارة', textAlign: TextAlign.center, style: AppText.caption),
            },
          ),
        ),
        const SizedBox(height: 12),
        NumberPad(onDigit: _checking ? null : _digit, onErase: _checking ? null : _erase),
      ];
}

class _Delivered extends StatelessWidget {
  const _Delivered({required this.count, required this.dealer});

  final int count;
  final String dealer;

  @override
  Widget build(BuildContext context) => AppPage(
        title: '',
        showBack: false,
        bottom: [AppButton('العودة للرئيسية', onPressed: () async => context.go('/warehouse'))],
        body: Center(
          child: CenteredMessage(
              icon: AppIcon.checkCircle,
              tone: Tone.success,
              title: count == 1 ? 'تم تسليم السيارة' : 'تم تسليم السيارات',
              body: 'استلمها $dealer · يُحدَّث مستند النقل'),
        ),
      );
}
