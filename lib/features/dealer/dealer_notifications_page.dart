import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/format.dart';
import '../../core/navigation/navigation.dart';
import '../../core/refresh.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/surfaces.dart';
import '../../models/dealer.dart';
import '../../models/money.dart';
import '../../providers.dart';
import '../notifications/notifications_page.dart';
import 'dealer_api.dart';

final _overdueInvoiceProvider = FutureProvider.autoDispose<Invoice?>((ref) async {
  ref.watch(dataVersionProvider);
  return (await ref.watch(dealerApiProvider).invoices(view: InvoiceView.overdue)).items.firstOrNull;
});

class DealerNotificationsPage extends ConsumerWidget {
  const DealerNotificationsPage({super.key});

  static String? routeOf(AppNotification item) => switch ((item.entityType, item.entityId)) {
        ('Shipment', final id?) => '/shipments/$id',
        ('Sale', final id?) => '/sales/$id',
        ('ReturnRequest', final id?) => '/returns/$id',
        ('InventoryRequest', final id?) => '/inventory/$id',
        ('Invoice', final id?) => '/invoices/$id',
        ('TransferDocument', final id?) => '/documents/$id',
        ('Payment', _) => '/account/statement',
        _ => null,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overdue = ref.watch(_overdueInvoiceProvider).value;
    return NotificationsPage(
      routeOf: routeOf,
      header: [
        if (overdue != null)
          Notice('فاتورة تجاوزت 3 أشهر', body: '${overdue.number} والمتبقي منها ${dinarsWithUnit(overdue.outstanding)}، يرجى التسديد', tone: Tone.danger),
      ],
      bottom: [
        if (overdue != null) AppButton('عرض الفاتورة المتأخرة', icon: AppIcon.receipt, onPressed: () async => context.open('/invoices/${overdue.id}')),
      ],
    );
  }
}
