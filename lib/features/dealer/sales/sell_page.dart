import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/device/id_card/id_card_reader.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';
import 'card_steps.dart';
import 'sale_form.dart';

/// Sells a car to a buyer. An invoice car starts with the national card, a consignment car with the scans of the identity.
class SellPage extends ConsumerWidget {
  const SellPage(this.carId, {super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(carProvider(carId));
    if (details.value case final value?) {
      if (value.car.status == CarStatus.atDealer) return _Sale(value.car);
      return AppPage(title: 'تسجيل بيع', body: CenteredMessage(title: 'لا يمكن بيع هذه السيارة الآن', body: value.car.status.label));
    }
    return AppPage(title: 'تسجيل بيع', body: AsyncView(details, onRetry: () => ref.invalidate(carProvider(carId)), builder: (_) => const SizedBox.shrink()));
  }
}

class _Sale extends ConsumerStatefulWidget {
  const _Sale(this.car);

  final Car car;

  @override
  ConsumerState<_Sale> createState() => _SaleState();
}

class _SaleState extends ConsumerState<_Sale> {
  late bool _reading = !widget.car.onConsignment;
  CardBack? _back;
  IdCard? _card;

  void _fillIn(IdCard? card, CardBack? back) => setState(() {
        _card = card;
        _back = back;
        _reading = false;
      });

  @override
  Widget build(BuildContext context) {
    final car = widget.car;
    if (_reading) {
      return CardSteps(
        reader: ref.watch(idCardReaderProvider),
        title: 'تسجيل بيع',
        header: CarStrip(title: 'بيع ${car.title}', chassis: car.chassisNumber),
        onRead: _fillIn,
        onByHand: (back) => _fillIn(null, back),
      );
    }
    return SaleForm(
      carId: car.id,
      title: car.title,
      chassis: car.chassisNumber,
      onConsignment: car.onConsignment,
      card: _card,
      back: _back?.photo,
      onReadAgain: car.onConsignment ? null : () => setState(() => _reading = true),
      onSaved: (id) => context.homeThen('/sales/$id/sent'),
    );
  }
}

/// Changes a sale that the sales department sent back.
class CorrectSalePage extends ConsumerWidget {
  const CorrectSalePage(this.saleId, {super.key});

  final String saleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sale = ref.watch(saleProvider(saleId));
    if (sale.value case final value?) {
      return SaleForm(
        carId: value.carId,
        title: value.title,
        chassis: value.chassisNumber,
        onConsignment: value.isConsignment,
        previous: value,
        onSaved: (_) => context.pop(),
      );
    }
    return AppPage(title: 'تعديل الطلب', body: AsyncView(sale, onRetry: () => ref.invalidate(saleProvider(saleId)), builder: (_) => const SizedBox.shrink()));
  }
}
