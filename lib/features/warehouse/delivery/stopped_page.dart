import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/place.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../../places/branch_field.dart';
import '../warehouse_providers.dart';
import '../warehouse_widgets.dart';

/// Cars that were refused or not handed over: another try, or back to a warehouse.
class StoppedPage extends ConsumerStatefulWidget {
  const StoppedPage(this.shipmentId, {super.key});

  final String shipmentId;

  @override
  ConsumerState<StoppedPage> createState() => _StoppedPageState();
}

class _StoppedPageState extends ConsumerState<StoppedPage> {
  final _form = GlobalKey<FormState>();
  bool _returning = false;
  Set<String>? _picked;
  Place? _warehouse;
  Place? _branch;

  @override
  void initState() {
    super.initState();
    if (ref.read(keeperProvider) case final me? when me.warehouseId != null) _warehouse = Place(me.warehouseId!, me.warehouseName ?? '');
  }

  Set<String> _cars(Shipment shipment) => _picked ?? {for (final car in shipment.stopped) car.carId};

  Future<void> _retry(Shipment shipment) async {
    if (!await attempt(context, () => ref.read(warehouseApiProvider).retry(shipment.id, [..._cars(shipment)])) || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    context.homeThen('/warehouse/shipments/${shipment.id}/deliver');
    showMessage(context, 'وصل للتاجر رمز استلام جديد');
  }

  Future<void> _bringBack(Shipment shipment) async {
    if (!_form.currentState!.validate()) return;
    final cars = _cars(shipment);
    final done = await attempt(
        context, () => ref.read(warehouseApiProvider).bringBack(shipment.id, carIds: [...cars], warehouseId: _warehouse!.id, branchId: _branch?.id));
    if (!done || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    showMessage(context, cars.length == 1 ? 'رجعت السيارة إلى ${_warehouse!.name}' : 'رجعت السيارات إلى ${_warehouse!.name}');
    if (cars.length == shipment.stopped.length) return context.go('/warehouse');
    setState(() {
      _picked = null;
      _returning = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shipment = ref.watch(warehouseShipmentProvider(widget.shipmentId));
    final value = shipment.value;
    if (value == null || value.stopped.isEmpty) {
      return AppPage(
        title: 'لم يتم التسليم',
        body: AsyncView(
          shipment,
          onRetry: () => ref.invalidate(warehouseShipmentProvider(widget.shipmentId)),
          builder: (_) => const Center(child: CenteredMessage(title: 'لا توجد سيارة تنتظر قراراً', body: 'تغيّرت حالة هذا التسليم')),
        ),
      );
    }
    final none = _cars(value).isEmpty;
    if (!_returning) {
      final one = _cars(value).length == 1;
      return AppPage(
        title: '',
        bottom: [
          AppButton(one ? 'إرجاع السيارة إلى المخزن' : 'إرجاع السيارات إلى المخزن',
              icon: AppIcon.swap, onPressed: none ? null : () async => setState(() => _returning = true)),
          AppButton('إعادة محاولة التسليم', kind: ButtonKind.secondary, onPressed: none ? null : () => _retry(value)),
        ],
        body: Center(
          child: SingleChildScrollView(
            child: CenteredMessage(
              icon: AppIcon.danger,
              tone: Tone.danger,
              title: 'لم يتم التسليم',
              body: 'وصل البلاغ إلى الشركة وقسم المبيعات. تبقى ${value.stopped.length == 1 ? 'السيارة' : 'السيارات'} «في الطريق» حتى تعود إلى المخزن.',
              children: [
                if (value.stopped.length > 1)
                  ShipmentCarPicker(cars: value.stopped, picked: _cars(value), onChanged: (cars) => setState(() => _picked = cars))
                else
                  DeliveryStrip(value, value.stopped),
              ],
            ),
          ),
        ),
      );
    }
    final cars = [...value.stopped.where((car) => _cars(value).contains(car.carId))];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) => popped ? null : setState(() => _returning = false),
      child: Form(
        key: _form,
        child: AppPage(
          title: 'الرجوع إلى المخزن',
          bottom: [
            AppButton(cars.length == 1 ? 'تأكيد وصولها إلى المخزن' : 'تأكيد وصولهن إلى المخزن', icon: AppIcon.checkmark, onPressed: () => _bringBack(value)),
          ],
          children: [
            DeliveryStrip(value, cars),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Fact('سبب الرجوع', {for (final car in cars) ?car.problem?.label}.join('، ')),
            ),
            const Notice('لا يُسجَّل أي مبلغ على التاجر', body: 'لأنه لم يستلم السيارة', tone: Tone.info, icon: AppIcon.infoCircle),
            const SizedBox(height: 0),
            PickerField<Place>(
              label: 'المخزن المستلم',
              value: _warehouse,
              options: ref.read(placesApiProvider).warehouses,
              labelOf: (place) => place.name,
              requiredMessage: 'اختر المخزن الذي استلم السيارة',
              onPicked: (place) => setState(() {
                _warehouse = place;
                _branch = null;
              }),
            ),
            BranchField(warehouseId: _warehouse?.id, value: _branch, onPicked: (branch) => setState(() => _branch = branch)),
          ],
        ),
      ),
    );
  }
}
