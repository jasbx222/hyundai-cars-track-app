import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/files/pdf_actions.dart';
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
import '../../../core/widgets/tabs.dart';
import '../../../models/enums.dart';
import '../../../models/money.dart';
import '../../../providers.dart';
import '../dealer_providers.dart';
import 'balance_card.dart';

enum StatementTab {
  movements('الحركات'),
  invoices('الفواتير'),
  consignments('الأمانات');

  const StatementTab(this.label);
  final String label;
}

class StatementPage extends ConsumerStatefulWidget {
  const StatementPage({super.key, this.tab = StatementTab.movements});

  final StatementTab tab;

  @override
  ConsumerState<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends ConsumerState<StatementPage> {
  late StatementTab _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final api = ref.read(dealerApiProvider);
    final name = 'كشف-حساب-${day(todayInBaghdad()).replaceAll('/', '-')}';
    final tabs = SegmentedTabs(
      items: [for (final tab in StatementTab.values) (value: tab, label: tab.label, count: null)],
      selected: _tab,
      onSelected: (tab) => setState(() => _tab = tab),
    );
    return AppPage(
      title: 'كشف الحساب',
      // Part of the account tab, whose button in the bar leads back.
      showBack: false,
      actions: [
        HeaderButton(AppIcon.download, label: 'حفظ PDF', onPressed: () => savePdf(context, name, api.statementPdf)),
        HeaderButton(AppIcon.share, label: 'مشاركة PDF', onPressed: () => sharePdf(context, name, api.statementPdf)),
      ],
      body: _tab == StatementTab.invoices
          ? PagedList<Invoice>(
              key: ValueKey(ref.watch(dataVersionProvider)),
              load: (page) => api.invoices(page: page),
              header: [tabs],
              itemBuilder: (invoice) => InvoiceCard(invoice, onTap: () => context.open('/invoices/${invoice.id}')),
              empty: const CenteredMessage(icon: AppIcon.receipt, title: 'لا توجد فواتير'),
            )
          : RefreshIndicator(
              onRefresh: () => reload(context, ref, statementProvider.future),
              child: AsyncView(
                ref.watch(statementProvider),
                onRetry: () => ref.invalidate(statementProvider),
                builder: (statement) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: _tab == StatementTab.movements ? _movements(statement, tabs) : _consignments(statement, tabs),
                ),
              ),
            ),
    );
  }

  List<Widget> _movements(Statement statement, Widget tabs) => [
        BalanceCard(
          balance: statement.current,
          note: statement.overdue > 0
              ? 'متأخر أكثر من 3 أشهر: ${dinarsWithUnit(statement.overdue)}'
              : statement.current.isAdvance
                  ? 'يُخصم من فواتيرك القادمة'
                  : 'لا توجد مبالغ متأخرة',
        ),
        const SizedBox(height: 12),
        Row(spacing: 8, children: [
          _Total('ما سددته وأرجعته', statement.totalCredit, AppColors.success),
          _Total('مجموع ما عليك', statement.totalDebit, AppColors.fg),
        ]),
        const SizedBox(height: 12),
        tabs,
        const SizedBox(height: 12),
        if (statement.entries.isEmpty)
          const CenteredMessage(icon: AppIcon.cashWallet, title: 'لا توجد حركات بعد')
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(children: [
              for (final (index, entry) in statement.entries.reversed.indexed) _EntryRow(entry, last: index == statement.entries.length - 1),
            ]),
          ),
      ];

  List<Widget> _consignments(Statement statement, Widget tabs) => [
        tabs,
        const SizedBox(height: 12),
        if (statement.consignments.isEmpty)
          const CenteredMessage(icon: AppIcon.store, title: 'لا توجد سيارات أمانة')
        else ...[
          Notice(_consignmentCount(statement.consignments.length), body: 'لا يُحسب مبلغها عليك حتى تُباع', tone: Tone.info, icon: AppIcon.infoCircle),
          for (final car in statement.consignments) ...[
            const SizedBox(height: 12),
            CarRow(
              model: car.model,
              title: car.title,
              caption: '${isolated(car.invoiceNumber)} · ${daysAgo(car.days)}',
              end: const AppBadge('أمانة', tone: Tone.warn),
              onTap: () => context.open('/cars/${car.carId}'),
            ),
          ],
        ],
      ];
}

String _consignmentCount(int count) => switch (count) {
      1 => 'سيارة أمانة واحدة',
      _ when count % 100 >= 2 && count % 100 <= 10 => '$count سيارات أمانة',
      _ => '$count سيارة أمانة',
    };

class _Total extends StatelessWidget {
  const _Total(this.label, this.amount, this.color);

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 2, children: [
            Text(label, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(dinars(amount), style: AppText.strong.on(color)),
          ]),
        ),
      );
}

class _EntryRow extends StatelessWidget {
  const _EntryRow(this.entry, {required this.last});

  final StatementEntry entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (icon, tone, source) = switch (entry.kind) {
      LedgerEntryKind.carDebit => (AppIcon.store, Tone.info, 'فاتورة ${isolated(shortNumber(entry.reference))}'),
      LedgerEntryKind.payment => (AppIcon.walletIncome, Tone.success, 'سند ${isolated(entry.reference)}'),
      LedgerEntryKind.returnCredit => (AppIcon.swap, Tone.warn, 'حسب الاتفاق'),
    };
    final credit = entry.credit > 0;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
      child: Row(spacing: 12, children: [
        IconTile(icon, tone: tone, size: 36, iconSize: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.title, style: AppText.label, maxLines: 2, overflow: TextOverflow.ellipsis),
            Text('$source · ${dayInYear(entry.date)}', style: AppText.caption),
          ]),
        ),
        Text('${credit ? '−' : '+'}${dinars(credit ? entry.credit : entry.debit)}',
            textDirection: TextDirection.ltr, style: AppText.label.on(credit ? AppColors.success : AppColors.fg)),
      ]),
    );
  }
}

/// The badge of an invoice: how it stands against its due date.
(String, Tone) invoiceBadge(Invoice invoice) {
  if (invoice.isOverdue) return ('متأخرة', Tone.danger);
  if (invoice.kind == InvoiceKind.$return) return ('مرحّلة', Tone.neutral);
  if (invoice.status == InvoiceStatus.open && invoice.outstanding > 0) {
    if (invoice.nextDueDate case final due?) {
      final days = daysUntil(due);
      return (days == 0 ? 'تستحق اليوم' : 'تستحق بعد ${dayCount(days)}', days <= 14 ? Tone.warn : Tone.neutral);
    }
  }
  return switch (invoice.status) {
    InvoiceStatus.settled => (invoice.status.label, Tone.success),
    InvoiceStatus.awaitingDelivery => (invoice.status.label, Tone.warn),
    _ => (invoice.status.label, Tone.neutral),
  };
}

(String, Tone) invoiceKindBadge(InvoiceKind kind) => switch (kind) {
      InvoiceKind.sales => ('فاتورة', Tone.info),
      InvoiceKind.consignment => ('أمانة', Tone.warn),
      InvoiceKind.$return => ('إرجاع', Tone.danger),
    };

class InvoiceCard extends StatelessWidget {
  const InvoiceCard(this.invoice, {super.key, this.onTap});

  final Invoice invoice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = invoiceBadge(invoice);
    final (kind, kindTone) = invoiceKindBadge(invoice.kind);
    // Before the delivery nothing is owed yet, and a consignment is owed only when it is sold.
    final waiting = invoice.status == InvoiceStatus.awaitingDelivery;
    final debt = invoice.kind == InvoiceKind.sales && !waiting;
    return AppCard(
      onTap: onTap,
      rim: invoice.isOverdue ? Tone.danger.rim : AppColors.rim,
      child: Column(spacing: 8, children: [
        Row(spacing: 8, children: [
          Expanded(
            child: Row(spacing: 8, children: [
              Flexible(child: Text(invoice.number, textDirection: TextDirection.ltr, style: AppText.section, maxLines: 1, overflow: TextOverflow.ellipsis)),
              AppBadge(kind, tone: kindTone),
            ]),
          ),
          AppBadge(label, tone: tone),
        ]),
        FactRows(compact: true, [
          Fact('التاريخ', day(invoice.issueDate)),
          Fact('الإجمالي', invoice.total == 0 ? '—' : dinars(invoice.total)),
          Fact('المتبقي', debt ? dinars(invoice.outstanding) : '—'),
          Fact('الاستحقاق', invoice.nextDueDate == null ? '—' : day(invoice.nextDueDate!), color: invoice.isOverdue ? AppColors.danger : null),
        ]),
      ]),
    );
  }
}
