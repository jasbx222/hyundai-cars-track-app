import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/refresh.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/tabs.dart';
import '../../../models/enums.dart';
import '../../../models/shipment.dart';
import '../../../providers.dart';
import '../warehouse_widgets.dart';

/// Every shipment of the warehouse, by its status.
class ShipmentsPage extends ConsumerStatefulWidget {
  const ShipmentsPage({super.key});

  @override
  ConsumerState<ShipmentsPage> createState() => _ShipmentsPageState();
}

class _ShipmentsPageState extends ConsumerState<ShipmentsPage> {
  ShipmentStatus? _status;
  String _search = '';

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'التسليمات',
        body: PagedList<Shipment>(
          key: ValueKey((_status, _search, ref.watch(dataVersionProvider))),
          load: (page) => ref.read(warehouseApiProvider).shipments(status: _status, search: _search, page: page),
          header: [
            SearchField(hint: 'الشاصي أو رقم الرحلة أو السائق', initial: _search, onSearch: (text) => setState(() => _search = text)),
            FilterChips<ShipmentStatus?>(
              items: [
                (value: null, label: 'الكل'),
                for (final status in ShipmentStatus.values) (value: status, label: status.label),
              ],
              selected: _status,
              onSelected: (status) => setState(() => _status = status),
            ),
          ],
          itemBuilder: ShipmentRow.new,
          empty: const CenteredMessage(icon: AppIcon.upload, title: 'لا توجد تسليمات'),
        ),
      );
}
