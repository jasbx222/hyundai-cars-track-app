import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/step_bar.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/enums.dart';
import '../../../models/warehouse.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';
import 'release_draft.dart';

class InvoiceStep extends ConsumerStatefulWidget {
  const InvoiceStep(this.draft, {super.key, required this.onNext});

  final ReleaseDraft draft;
  final VoidCallback onNext;

  @override
  ConsumerState<InvoiceStep> createState() => _InvoiceStepState();
}

class _InvoiceStepState extends ConsumerState<InvoiceStep> {
  final _form = GlobalKey<FormState>();

  Future<void> _next() async {
    if (_form.currentState!.validate()) return widget.onNext();
    showMessage(context, 'أكمل البيانات المؤشرة بالأحمر', tone: Tone.danger);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final me = ref.watch(keeperProvider);
    final noCarriers = ref.watch(carriersProvider).value?.isEmpty ?? false;
    final trucks = draft.carrier?.trucks ?? const <Truck>[];
    final heading = AppText.sm.on(AppColors.muted);
    return Form(
      key: _form,
      child: AppPage(
        title: 'إخراج سيارة',
        subtitle: 'الخطوة 3 من 3 · الفاتورة',
        bottom: [AppButton('التالي — صور السيارات', icon: AppIcon.image, onPressed: _next)],
        // Not a lazy list: the form checks every field, also those out of sight.
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            const StepBar(step: 3),
            Text('نوع التسليم', style: heading),
            SegmentedTabs(
              items: const [(value: InvoiceKind.sales, label: 'فاتورة', count: null), (value: InvoiceKind.consignment, label: 'أمانة', count: null)],
              selected: draft.kind,
              onSelected: (kind) => draft.kind = kind,
            ),
            if (draft.kind == InvoiceKind.sales) ...[
              Text('طريقة البيع', style: heading),
              SegmentedTabs(
                items: const [(value: PaymentTerms.credit, label: 'آجل', count: null), (value: PaymentTerms.cash, label: 'نقدي', count: null)],
                selected: draft.terms,
                onSelected: (terms) => draft.terms = terms,
              ),
            ],
            const SizedBox(height: 0),
            AppField(
                label: 'رقم الفاتورة *',
                controller: draft.invoiceNumber,
                ltr: true,
                maxLength: 50,
                validator: (value) => value.isEmpty ? 'اكتب رقم الفاتورة' : null),
            AppField(label: 'تاريخ البيع · تلقائي', initialValue: day(todayInBaghdad()), readOnly: true),
            for (final item in draft.cars)
              AppField(
                  key: ValueKey(item.car.id),
                  label: '${item.car.title} …${tail(item.car.chassisNumber)} (د.ع) *',
                  controller: item.price,
                  keyboard: TextInputType.number,
                  formatters: const [DinarsInput()],
                  onChanged: (_) => draft.changed(),
                  validator: (_) => item.amount <= 0 ? 'اكتب سعر السيارة' : null),
            PickerField<Carrier>(
              label: 'شركة النقل',
              value: draft.carrier,
              hint: noCarriers ? 'لا توجد شركات نقل مسجلة' : 'اختر',
              options: noCarriers ? null : ref.read(warehouseApiProvider).carriers,
              labelOf: (carrier) => carrier.name,
              requiredMessage: noCarriers ? null : 'اختر شركة النقل',
              onPicked: (carrier) => draft.carrier = carrier,
            ),
            if (trucks.length > 1)
              FilterChips<String>(
                items: [
                  for (final truck in trucks) (value: truck.plateNumber, label: [?truck.driverName, truck.plateNumber].join(' · ')),
                ],
                selected: draft.truckPlate.text,
                onSelected: (plate) => draft.useTruck(trucks.firstWhere((truck) => truck.plateNumber == plate)),
              ),
            AppField(label: 'اسم السائق *', controller: draft.driverName, maxLength: 200, validator: (value) => value.isEmpty ? 'اكتب اسم السائق' : null),
            AppField(label: 'رقم الشاحنة', controller: draft.truckPlate, hint: 'اختياري', maxLength: 30, action: TextInputAction.done),
            AppField(label: 'المخزن المصدر · تلقائي', initialValue: me?.warehouseName, readOnly: true),
            AppField(label: 'أمين المخزن · تلقائي', initialValue: me?.fullName, readOnly: true),
            MergeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(AppRadius.card)),
                child: Row(spacing: 12, children: [
                  Text('المجموع', style: AppText.sm.on(AppColors.onPrimary)),
                  Expanded(
                    child: Text(dinarsWithUnit(draft.total),
                        textAlign: TextAlign.end, style: AppText.figure.on(AppColors.onPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
