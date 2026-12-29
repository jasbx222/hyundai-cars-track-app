import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/format/format.dart';
import '../../core/navigation/navigation.dart';
import '../../core/refresh.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/loading.dart';
import '../../core/widgets/surfaces.dart';
import '../../models/dealer.dart';
import '../../providers.dart';

/// Used by both account types. [routeOf] says which page a notification opens, and [header] and [bottom] add what one type needs.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key, required this.routeOf, this.header = const [], this.bottom = const []});

  final String? Function(String? entityType, String? entityId) routeOf;
  final List<Widget> header;
  final List<Widget> bottom;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    _readAll();
  }

  /// Opening the page is reading it: the red dot on the bell goes away.
  Future<void> _readAll() async {
    try {
      final api = ref.read(notificationsApiProvider);
      if (await api.unreadCount() == 0) return;
      await api.markAllRead();
      if (mounted) ref.read(dataVersionProvider.notifier).changed();
    } on ApiException {
      // The list on this page shows the problem. The dot stays until the next visit.
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'الإشعارات',
        bottom: widget.bottom,
        body: PagedList<AppNotification>.grouped(
          load: (page) => ref.read(notificationsApiProvider).list(page: page),
          header: widget.header,
          groupOf: (item) => dayOf(item.createdAt),
          groupBuilder: _day,
          empty: const CenteredMessage(icon: AppIcon.notification, title: 'لا توجد إشعارات'),
        ),
      );

  Widget _day(List<AppNotification> items) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
          Text(_dayName(items.first.createdAt), style: AppText.section),
          for (final (index, item) in items.indexed)
            _NotificationRow(
              item,
              last: index == items.length - 1,
              onTap: switch (widget.routeOf(item.entityType, item.entityId)) { final route? => () => context.open(route), null => null },
            ),
        ]),
      );

  static String _dayName(DateTime at) => switch (daysUntil(baghdad(at))) { 0 => 'اليوم', -1 => 'أمس', _ => dayOf(at) };
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.item, {required this.last, required this.onTap});

  final AppNotification item;
  final bool last;
  final VoidCallback? onTap;

  static (AppIcon, Tone) _look(String type) => switch (type) {
        'invoice.due' => (AppIcon.timeCircle, Tone.danger),
        'payment.recorded' => (AppIcon.walletIncome, Tone.success),
        'sale.approved' || 'shipment.delivered' || 'return.approved' || 'return.received' => (AppIcon.checkCircle, Tone.success),
        'sale.rejected' || 'return.rejected' || 'inventory.rejected' => (AppIcon.closeX, Tone.danger),
        'sale.changes_requested' => (AppIcon.edit, Tone.warn),
        'document.sent' => (AppIcon.document, Tone.info),
        _ when type.startsWith('shipment.') => (AppIcon.warehouse, Tone.info),
        _ when type.startsWith('inventory.') => (AppIcon.clipboardTasks, Tone.warn),
        _ when type.startsWith('return.') => (AppIcon.swap, Tone.info),
        _ => (AppIcon.notification, Tone.info),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _look(item.type);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
        child: Row(spacing: 12, children: [
          IconTile(icon, tone: tone, size: 36, iconSize: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, style: AppText.label),
              Text(item.body, style: AppText.caption),
            ]),
          ),
        ]),
      ),
    );
  }
}
