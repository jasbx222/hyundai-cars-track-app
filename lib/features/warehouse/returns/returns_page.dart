import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/navigation/navigation.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/car_return.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';

/// Cars that dealers send back to this warehouse, after the company agreed.
class WarehouseReturnsPage extends ConsumerStatefulWidget {
  const WarehouseReturnsPage({super.key});

  @override
  ConsumerState<WarehouseReturnsPage> createState() => _WarehouseReturnsPageState();
}

class _WarehouseReturnsPageState extends ConsumerState<WarehouseReturnsPage> {
  ReturnStatus _status = ReturnStatus.approved;

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'المرتجعات',
        body: PagedList<CarReturn>(
          key: ValueKey((_status, ref.watch(dataVersionProvider))),
          load: (page) => ref.read(warehouseApiProvider).returns(status: _status, page: page),
          header: [
            SegmentedTabs(
              items: const [(value: ReturnStatus.approved, label: 'بانتظار الاستلام', count: null), (value: ReturnStatus.received, label: 'مستلمة', count: null)],
              selected: _status,
              onSelected: (status) => setState(() => _status = status),
            ),
          ],
          itemBuilder: (item) => CarRow(
            model: item.model,
            title: '${item.title} · ${item.color}',
            caption: [?item.dealerName, shortChassis(item.chassisNumber)].join(' · '),
            end: item.status == ReturnStatus.received
                ? const AppBadge('مستلمة', tone: Tone.success)
                : const AppBadge('قادمة', tone: Tone.warn),
            onTap: () => context.open('/warehouse/returns/${item.id}'),
          ),
          empty: CenteredMessage(
              icon: AppIcon.swap, title: _status == ReturnStatus.approved ? 'لا توجد مرتجعات بانتظارك' : 'لم تستلم أي مرتجع بعد'),
        ),
      );
}
