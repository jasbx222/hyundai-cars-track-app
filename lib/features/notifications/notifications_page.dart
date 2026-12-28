import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/format.dart';
import '../../core/navigation/navigation.dart';
import '../../core/refresh.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/loading.dart';
import '../../core/widgets/surfaces.dart';
import '../../models/dealer.dart';
import '../../providers.dart';

/// Used by both account types. [routeOf] says which page a notification opens, and [header] and [bottom] add what one type needs.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key, required this.routeOf, this.header = const [], this.bottom = const []});

  final String? Function(AppNotification item) routeOf;
  final List<Widget> header;
  final List<Widget> bottom;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  /// Read here, so the list does not have to be loaded again.
  final _read = <String>{};
  int _generation = 0;

  Future<void> _open(AppNotification item) async {
    if (!item.isRead && _read.add(item.id)) {
      setState(() {});
      try {
        await ref.read(notificationsApiProvider).markRead(item.id);
        ref.read(dataVersionProvider.notifier).changed();
      } on Exception {
        _read.remove(item.id);
      }
    }
    if (mounted) if (widget.routeOf(item) case final route?) context.open(route);
  }

  Future<void> _readAll() async {
    if (!await attempt(context, ref.read(notificationsApiProvider).markAllRead) || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    setState(() => _generation++);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'الإشعارات',
        actions: [HeaderButton(AppIcon.checkmark, label: 'تعليم الكل كمقروء', onPressed: _readAll)],
        bottom: widget.bottom,
        body: PagedList<AppNotification>.grouped(
          key: ValueKey(_generation),
          load: (page) => ref.read(notificationsApiProvider).list(page: page),
          header: widget.header,
          groupOf: (item) => dayOf(item.createdAt),
          groupBuilder: _day,
          empty: const CenteredMessage(icon: AppIcon.notification, title: 'لا توجد إشعارات'),
        ),
      );

  Widget _day(List<AppNotification> items) => AppCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
          Text(_dayName(items.first.createdAt), style: AppText.section),
          for (final (index, item) in items.indexed)
            _NotificationRow(item, isNew: !item.isRead && !_read.contains(item.id), last: index == items.length - 1, onTap: () => _open(item)),
        ]),
      );

  static String _dayName(DateTime at) => switch (daysUntil(baghdad(at))) { 0 => 'اليوم', -1 => 'أمس', _ => dayOf(at) };
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.item, {required this.isNew, required this.last, required this.onTap});

  final AppNotification item;
  final bool isNew;
  final bool last;
  final VoidCallback onTap;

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
          if (isNew)
            Semantics(
              label: 'غير مقروء',
              child: const SizedBox.square(dimension: 8, child: DecoratedBox(decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle))),
            ),
        ]),
      ),
    );
  }
}
