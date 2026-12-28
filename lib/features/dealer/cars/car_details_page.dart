import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/remote_image.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../dealer_providers.dart';

class CarDetailsPage extends ConsumerStatefulWidget {
  const CarDetailsPage(this.carId, {super.key});

  final String carId;

  @override
  ConsumerState<CarDetailsPage> createState() => _CarDetailsPageState();
}

class _CarDetailsPageState extends ConsumerState<CarDetailsPage> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(carProvider(widget.carId));
    final car = details.value?.car;
    return AppPage(
      title: car?.title ?? 'تفاصيل السيارة',
      subtitle: car?.chassisNumber,
      actions: [
        if (details.value case final value? when value.photos.isNotEmpty)
          HeaderButton(AppIcon.image, label: 'صور السيارة', onPressed: () => context.push('/cars/${widget.carId}/photos')),
      ],
      onRefresh: () => reload(context, ref, carProvider(widget.carId).future),
      bottom: [
        if (car?.status == CarStatus.atDealer)
          Row(spacing: 8, children: [
            Expanded(child: AppButton('تسجيل بيع', icon: AppIcon.walletIncome, onPressed: () async => context.push('/cars/${widget.carId}/sell'))),
            Expanded(
              child: AppButton('إرجاع للمخزن',
                  kind: ButtonKind.secondary, icon: AppIcon.swap, onPressed: () async => context.push('/returns/new?car=${widget.carId}')),
            ),
          ]),
        if (details.value?.ownershipDocument case final document?)
          AppButton('عرض مستند النقل', icon: AppIcon.document, onPressed: () async => context.push('/documents/${document.id}')),
      ],
      body: AsyncView(
        details,
        onRetry: () => ref.invalidate(carProvider(widget.carId)),
        builder: (details) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: _content(details)),
      ),
    );
  }

  List<Widget> _content(CarDetails details) {
    final car = details.car;
    final invoice = details.currentInvoice;
    final custody = details.currentCustody;
    const gap = SizedBox(height: 12);
    return [
      AppCard(
        padding: EdgeInsets.zero,
        child: Center(child: CarPicture(car.model, width: _all ? 240 : 324, height: _all ? 160 : 216, radius: 0)),
      ),
      if (car.status != CarStatus.atDealer) ...[
        gap,
        Notice(car.status.label, body: car.location, tone: car.status == CarStatus.sold ? Tone.success : Tone.info, icon: AppIcon.infoCircle),
      ],
      if (!_all) ...[
        gap,
        if (invoice != null)
          Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('السعر', style: AppText.caption),
                Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 4, children: [
                  Flexible(child: FittedBox(child: Text(dinars(invoice.amount), style: AppText.figure))),
                  const Text('د.ع', style: AppText.caption),
                ]),
              ]),
            ),
            AppBadge(car.onConsignment ? 'أمانة' : 'فاتورة', tone: car.onConsignment ? Tone.warn : Tone.neutral),
            if (invoice.terms case final terms?) AppBadge(terms.label, tone: Tone.info),
          ]),
        gap,
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
          _Spec(AppIcon.infoCircle, 'المحرك', car.engineSize ?? '—'),
          _Spec(AppIcon.image, 'اللون', car.color),
          _Spec(AppIcon.calendar, 'الموديل', '${car.modelYear ?? '—'}'),
        ]),
        gap,
        FactCard(facts: [
          if (custody != null) Fact('لديك منذ', custody.days == 0 ? 'اليوم' : dayCount(custody.days)),
          if (invoice != null) Fact('رقم الفاتورة', invoice.number, ltr: true),
          if (invoice?.dueDate case final due?) Fact('الاستحقاق', day(due), color: daysUntil(due) < 0 && invoice!.due > 0 ? AppColors.danger : null),
        ]),
      ] else ...[
        gap,
        FactCard(title: 'بيانات السيارة', facts: [
          Fact('رقم الشاصي', car.chassisNumber, ltr: true),
          Fact('السيارة', car.model),
          Fact('الفئة', car.type),
          if (car.modelYear case final year?) Fact('الموديل', '$year'),
          Fact('اللون', car.color),
          if (car.engineSize case final engine?) Fact('حجم المحرك', engine),
        ]),
        if (invoice != null) ...[
          gap,
          FactCard(title: 'البيع', facts: [
            Fact('السعر', dinarsWithUnit(invoice.amount)),
            Fact('رقم الفاتورة', invoice.number, ltr: true),
            Fact('تاريخ البيع', day(invoice.issueDate)),
            Fact('طريقة البيع', car.onConsignment ? 'أمانة' : invoice.terms?.label ?? invoice.kind.label),
            if (invoice.dueDate case final due?) Fact('الاستحقاق', day(due)),
            if (!car.onConsignment) Fact('المتبقي للتسديد', dinarsWithUnit(invoice.due)),
          ]),
        ],
        if (details.buyer case final buyer?) ...[
          gap,
          FactCard(title: 'المشتري', facts: [
            Fact('الاسم', buyer.fullName),
            Fact('الهاتف', buyer.phone, ltr: true),
            Fact('العنوان', buyer.address),
            if (buyer.salePrice case final price?) Fact('سعر البيع', dinarsWithUnit(price)),
            if (buyer.soldAt case final at?) Fact('تاريخ البيع', dayOf(at)),
            if (buyer.warrantyEnd case final end?) Fact('الضمان لغاية', day(end)),
          ]),
        ],
        if (details.movements.isNotEmpty) ...[gap, _Movements(details.movements)],
        for (final document in details.documents) ...[
          gap,
          AppButton('${document.kind.label} ${document.number}',
              kind: ButtonKind.secondary, icon: AppIcon.document, onPressed: () async => context.push('/documents/${document.id}')),
        ],
      ],
      gap,
      AppButton(_all ? 'إخفاء التفاصيل' : 'كل التفاصيل',
          kind: ButtonKind.ghost, icon: AppIcon.chevronDown, height: 40, onPressed: () async => setState(() => _all = !_all)),
    ];
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.label, this.value);

  final AppIcon icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
            Align(alignment: AlignmentDirectional.centerStart, child: AppIconView(icon, size: 20)),
            Text(label, style: AppText.caption),
            Text(value, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      );
}

class _Movements extends StatelessWidget {
  const _Movements(this.movements);

  final List<Movement> movements;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          const Text('حركة السيارة', style: AppText.section),
          for (final movement in movements)
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(movement.typeName, style: AppText.label),
                  Text([movement.route, if (movement.driverName case final driver?) 'السائق $driver'].join(' · '), style: AppText.caption),
                ]),
              ),
              Text(dayOf(movement.occurredAt), style: AppText.caption),
            ]),
        ]),
      );
}

/// The photos taken of this car at release, refusal or return.
class CarPhotosPage extends ConsumerWidget {
  const CarPhotosPage(this.carId, {super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
        title: 'صور السيارة',
        body: AsyncView(
          ref.watch(carProvider(carId)),
          onRetry: () => ref.invalidate(carProvider(carId)),
          builder: (details) => PhotoGrid([for (final photo in details.photos) (photo.fileId, '${photo.kind.label} · ${dayOf(photo.takenAt)}')]),
        ),
      );
}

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
