import 'package:material_ui/material_ui.dart';

import '../../models/dealer.dart';
import '../notifications/notifications_page.dart';

class WarehouseNotificationsPage extends StatelessWidget {
  const WarehouseNotificationsPage({super.key});

  static String? routeOf(AppNotification item) => switch ((item.entityType, item.entityId)) {
        ('Shipment', final id?) => '/warehouse/shipments/$id',
        ('ReturnRequest', final id?) => '/warehouse/returns/$id',
        ('TransferDocument', final id?) => '/warehouse/documents/$id',
        _ => null,
      };

  @override
  Widget build(BuildContext context) => const NotificationsPage(routeOf: routeOf);
}
