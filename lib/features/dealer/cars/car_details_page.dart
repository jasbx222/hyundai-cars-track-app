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
import '../../../core/widgets/surfaces.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../dealer_providers.dart';
import '../../../core/widgets/movements_card.dart';
import '../../../core/widgets/photo_grid.dart';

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
        if (details.hasValue && !_all)
          HeaderButton(AppIcon.image, label: 'صور السيارة ومستنداتها', onPressed: () => context.open('/cars/${widget.carId}/photos')),
      ],
      onRefresh: () => reload(context, ref, carProvider(widget.carId).future),
      bottom: [
        if (car?.status == CarStatus.atDealer)
          Row(spacing: 8, children: [
            Expanded(child: AppButton('تسجيل بيع', icon: AppIcon.walletIncome, onPressed: () async => context.open('/cars/${widget.carId}/sell'))),
            Expanded(
              child: AppButton('إرجاع للمخزن',
                  kind: ButtonKind.secondary, icon: AppIcon.swap, onPressed: () async => context.open('/returns/new?car=${widget.carId}')),
            ),
          ]),
        if (details.value?.ownershipDocument case final document?)
          AppButton('عرض مستند النقل', icon: AppIcon.document, onPressed: () async => context.open('/documents/${document.id}')),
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
        child: Center(child: CarPicture(car.model, width: _all ? 240 : 324, height: _all ? 158 : 214, radius: 0)),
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
          _Spec(AppIcon.infoCircle, 'المحرك', car.engineSize == null ? '—' : engineText(car.engineSize!)),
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
          Fact('نوع السيارة', car.model),
          if (car.modelYear case final year?) Fact('الموديل', '$year'),
          Fact('اللون', car.color),
          if (car.engineSize case final engine?) Fact('حجم المحرك', engineText(engine)),
        ]),
        if (invoice != null) ...[
          gap,
          FactCard(title: 'البيع', facts: [
            Fact('السعر', dinarsWithUnit(invoice.amount)),
            Fact('رقم الفاتورة', invoice.number, ltr: true),
            Fact('تاريخ البيع', day(invoice.issueDate)),
            Fact('طريقة البيع', car.onConsignment ? 'أمانة' : invoice.terms?.label ?? invoice.kind.label),
            if (invoice.dueDate case final due?) Fact('الاستحقاق', day(due)),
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

/// The documents of this car, its way until now, and the photos taken at release, refusal or return.
class CarPhotosPage extends ConsumerWidget {
  const CarPhotosPage(this.carId, {super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppPage(
        title: 'صور السيارة ومستنداتها',
        body: AsyncView(
          ref.watch(carProvider(carId)),
          onRetry: () => ref.invalidate(carProvider(carId)),
          builder: (details) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            for (final document in details.documents) ...[
              AppButton('${document.kind.label} ${isolated(document.number)}',
                  kind: ButtonKind.secondary, icon: AppIcon.document, onPressed: () async => context.open('/documents/${document.id}')),
              const SizedBox(height: 12),
            ],
            if (details.movements.isNotEmpty) ...[MovementsCard(details.movements), const SizedBox(height: 12)],
            if (details.photos.isEmpty)
              Text('لا توجد صور لهذه السيارة', style: AppText.sm.on(AppColors.muted), textAlign: TextAlign.center)
            else
              PhotoGrid([for (final photo in details.photos) (photo.fileId, '${photo.kind.label} · ${dayOf(photo.takenAt)}')], shrinkWrap: true),
          ]),
        ),
      );
}

