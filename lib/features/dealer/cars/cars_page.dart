import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_api.dart';
import '../dealer_providers.dart';

class CarsPage extends ConsumerStatefulWidget {
  const CarsPage({super.key});

  @override
  ConsumerState<CarsPage> createState() => _CarsPageState();
}

class _CarsPageState extends ConsumerState<CarsPage> {
  CarTab _tab = CarTab.held;
  bool _searching = false;
  String _search = '';

  static const _held = {CarTab.held, CarTab.invoice, CarTab.consignment};

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(carCountsProvider).value;
    final version = ref.watch(dataVersionProvider);
    return AppPage(
      title: 'سياراتي',
      actions: [
        HeaderButton(_searching ? AppIcon.closeX : AppIcon.search,
            label: _searching ? 'إغلاق البحث' : 'بحث',
            onPressed: () => setState(() {
                  _searching = !_searching;
                  _search = '';
                })),
      ],
      body: PagedList<DealerCar>(
        key: ValueKey((_tab, _search, version)),
        load: (page) => ref.read(dealerApiProvider).cars(_tab, page: page, search: _search),
        onRefresh: () => ref.invalidate(carCountsProvider),
        header: [
          if (_searching) ChassisSearch(key: const ValueKey('search'), initial: _search, onSearch: (text) => setState(() => _search = text)),
          SegmentedTabs(
            items: [
              (value: CarTab.held, label: 'لديّ', count: counts?.held),
              (value: CarTab.inTransit, label: 'في الطريق', count: counts?.inTransit),
              (value: CarTab.sold, label: 'مباعة', count: counts?.sold),
            ],
            selected: _held.contains(_tab) ? CarTab.held : _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
          if (_held.contains(_tab))
            FilterChips(
              items: [
                (value: CarTab.held, label: 'الكل'),
                (value: CarTab.invoice, label: 'فاتورة${counts == null ? '' : ' (${counts.invoice})'}'),
                (value: CarTab.consignment, label: 'أمانة${counts == null ? '' : ' (${counts.consignment})'}'),
              ],
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          if (_tab == CarTab.consignment) const ConsignmentNotice(),
        ],
        itemBuilder: (car) => CarCard(car),
        empty: CenteredMessage(
          icon: AppIcon.category,
          title: _search.isEmpty ? 'لا توجد سيارات هنا' : 'لا توجد نتيجة',
          body: _search.isEmpty ? null : 'تأكد من رقم الشاصي أو آخر 7 خانات منه',
        ),
      ),
    );
  }
}

class ConsignmentNotice extends StatelessWidget {
  const ConsignmentNotice({super.key});

  @override
  Widget build(BuildContext context) =>
      const Notice('سيارات الأمانة', body: 'تبقى ملك الشركة وتُحاسَب عند البيع فقط', tone: Tone.info, icon: AppIcon.infoCircle);
}

class ChassisSearch extends StatefulWidget {
  const ChassisSearch({super.key, required this.onSearch, this.initial = ''});

  final ValueChanged<String> onSearch;
  final String initial;

  @override
  State<ChassisSearch> createState() => _ChassisSearchState();
}

class _ChassisSearchState extends State<ChassisSearch> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppField(
        label: 'بحث',
        hint: 'رقم الشاصي أو آخر 7 خانات',
        controller: _text,
        icon: AppIcon.search,
        iconLabel: 'بحث',
        onIcon: () => widget.onSearch(_text.text.trim()),
        action: TextInputAction.search,
        maxLength: 50,
        onSubmitted: (text) => widget.onSearch(text.trim()),
      );
}

/// A car of the dealer with its picture and the three facts that matter in its tab.
class CarCard extends StatelessWidget {
  const CarCard(this.car, {super.key});

  final DealerCar car;

  @override
  Widget build(BuildContext context) {
    final sold = car.saleId != null && (car.status == CarStatus.sold || car.status == CarStatus.salePending);
    final (badge, tone) = switch (car) {
      DealerCar(saleStatus: SaleStatus.approved) => ('تم نقل الملكية', Tone.success),
      DealerCar(saleStatus: SaleStatus.changesRequested) => ('مطلوب تعديل', Tone.danger),
      DealerCar(status: CarStatus.salePending) => ('بانتظار المبيعات', Tone.warn),
      DealerCar(status: CarStatus.inTransit) => ('في الطريق', Tone.warn),
      DealerCar(status: CarStatus.returnPending) => ('طلب إرجاع', Tone.info),
      DealerCar(onConsignment: true) => ('أمانة', Tone.warn),
      _ => ('فاتورة', Tone.neutral),
    };
    final facts = sold
        ? [
            if (car.soldAt ?? car.saleSubmittedAt case final at?) dayOf(at),
            car.onConsignment ? 'أمانة' : car.terms?.label ?? 'فاتورة',
            if (car.salePrice case final price?) dinars(price) else 'بدون سعر',
          ]
        : [
            if (car.days case final days?) days == 0 ? 'اليوم' : dayCount(days) else car.color,
            car.engineSize ?? car.type,
            if (car.invoiceAmount case final amount?) dinars(amount),
          ];

    return AppCard(
      onTap: () => context.push(sold && car.saleStatus != SaleStatus.approved ? '/sales/${car.saleId}' : '/cars/${car.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(car.title, style: AppText.section),
              Text(car.chassisNumber, style: AppText.caption, textDirection: TextDirection.ltr),
            ]),
          ),
          AppBadge(badge, tone: tone),
        ]),
        CarPictureBox(car.model, width: double.infinity, height: 132, pictureWidth: 211, pictureHeight: 132),
        Row(spacing: 8, children: [
          for (final fact in facts)
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 32),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.inset, borderRadius: BorderRadius.all(AppRadius.control)),
                child: Text(fact, style: AppText.caption.on(AppColors.fg), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
        ]),
      ]),
    );
  }
}
