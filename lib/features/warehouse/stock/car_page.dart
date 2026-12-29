import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/movements_card.dart';
import '../../../core/widgets/photo_grid.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../warehouse_providers.dart';

/// One car for the keeper: what it is, where it is, and everything that happened to it.
class WarehouseCarPage extends ConsumerWidget {
  const WarehouseCarPage(this.carId, {super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(warehouseCarProvider(carId));
    final car = details.value?.car;
    return AppPage(
      title: car?.title ?? 'تفاصيل السيارة',
      subtitle: car?.chassisNumber,
      onRefresh: () => reload(context, ref, warehouseCarProvider(carId).future),
      bottom: [
        if (car?.status == CarStatus.inWarehouse)
          AppButton('إخراج إلى تاجر', icon: AppIcon.upload, onPressed: () async => context.open('/warehouse/release?car=${car!.chassisNumber}')),
      ],
      body: AsyncView(
        details,
        onRetry: () => ref.invalidate(warehouseCarProvider(carId)),
        builder: (details) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: _content(context, details)),
      ),
    );
  }

  List<Widget> _content(BuildContext context, CarDetails details) {
    final car = details.car;
    const gap = SizedBox(height: 12);
    return [
      AppCard(padding: EdgeInsets.zero, child: Center(child: CarPicture(car.model, width: 240, height: 158, radius: 0))),
      gap,
      FactCard(facts: [
        Fact('الحالة', car.status == CarStatus.inTransit ? 'في الطريق' : car.status.label),
        Fact('المكان', car.location),
        Fact('منذ', dayAndTime(car.statusSince)),
      ]),
      gap,
      FactCard(title: 'بيانات السيارة', facts: [
        Fact('رقم الشاصي', car.chassisNumber, ltr: true),
        Fact('السيارة', car.title),
        Fact('الفئة', car.type),
        Fact('اللون', car.color),
        if (car.engineSize case final engine?) Fact('حجم المحرك', engineText(engine)),
        if (car.orderNumber case final order?) Fact('رقم الطلبية', order, ltr: true),
        if (car.wholesalePrice case final price?) Fact('سعر التاجر', dinarsWithUnit(price)),
      ]),
      if (details.movements.isNotEmpty) ...[gap, MovementsCard(details.movements)],
      for (final document in details.documents.where((document) => document.kind == TransferDocumentKind.transport)) ...[
        gap,
        AppButton('${document.kind.label} ${document.number}',
            kind: ButtonKind.secondary, icon: AppIcon.document, onPressed: () async => context.open('/warehouse/documents/${document.id}')),
      ],
      if (details.photos.isNotEmpty) ...[
        const SizedBox(height: 24),
        const Text('صور السيارة', style: AppText.section),
        gap,
        PhotoGrid([for (final photo in details.photos) (photo.fileId, '${photo.kind.label} · ${dayOf(photo.takenAt)}')], shrinkWrap: true),
      ],
    ];
  }
}
