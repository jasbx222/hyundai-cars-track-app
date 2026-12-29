import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/media/scan_page.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/status_tones.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';

/// The cars of the keeper's warehouse. A search looks at every car that came out of it, wherever it is now.
class StockPage extends ConsumerStatefulWidget {
  const StockPage({super.key});

  @override
  ConsumerState<StockPage> createState() => _StockPageState();
}

class _StockPageState extends ConsumerState<StockPage> {
  CarStatus _tab = CarStatus.inWarehouse;
  String _search = '';

  Future<void> _scan() async {
    final chassis = await scanChassis(context);
    if (chassis != null && mounted) setState(() => _search = chassis);
  }

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(stockCountsProvider).value;
    final warehouse = ref.watch(keeperProvider)?.warehouseName ?? '';
    final searching = _search.isNotEmpty;
    return AppPage(
      title: 'المخزن',
      actions: [HeaderButton(AppIcon.scan, label: 'مسح الشاصي بالكاميرا', onPressed: _scan)],
      body: PagedList<Car>(
        key: ValueKey((_tab, _search, ref.watch(dataVersionProvider))),
        load: (page) => ref.read(warehouseApiProvider).cars(status: searching ? null : _tab, search: _search, page: page),
        onRefresh: () => ref.invalidate(stockCountsProvider),
        header: [
          SearchField(hint: 'الشاصي أو آخر 7 خانات', initial: _search, onSearch: (text) => setState(() => _search = text)),
          if (searching)
            Text([_search.length == 7 ? 'بحث بآخر 7 خانات' : 'نتائج البحث', warehouse].join(' · '), style: AppText.caption)
          else
            SegmentedTabs(
              items: [
                (value: CarStatus.inWarehouse, label: 'في المخزن', count: counts?[CarStatus.inWarehouse]),
                (value: CarStatus.inTransit, label: 'في الطريق', count: counts?[CarStatus.inTransit]),
              ],
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
        ],
        itemBuilder: (car) => CarRow(
          model: car.model,
          title: searching ? '${car.title} · ${car.color}' : car.title,
          caption: searching ? car.chassisNumber : shortChassis(car.chassisNumber),
          end: AppBadge(car.status == CarStatus.inTransit ? 'في الطريق' : car.status.label, tone: car.status.tone),
          onTap: () => context.open('/warehouse/cars/${car.id}'),
        ),
        empty: CenteredMessage(
            icon: AppIcon.warehouse,
            title: searching ? 'لا توجد نتيجة' : (_tab == CarStatus.inWarehouse ? 'لا توجد سيارات في المخزن' : 'لا توجد سيارات في الطريق'),
            body: searching ? 'السيارة ليست من سيارات مخزنك' : null),
      ),
    );
  }
}
