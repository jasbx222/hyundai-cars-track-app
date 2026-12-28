import 'package:camera/camera.dart' show XFile;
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
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/photo_grid.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/car_return.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../warehouse_providers.dart';

/// A car comes back from a dealer. Only this receipt puts it in stock and lowers what the dealer owes.
class ReceiveReturnPage extends ConsumerStatefulWidget {
  const ReceiveReturnPage(this.returnId, {super.key});

  final String returnId;

  @override
  ConsumerState<ReceiveReturnPage> createState() => _ReceiveReturnPageState();
}

class _ReceiveReturnPageState extends ConsumerState<ReceiveReturnPage> {
  static const _shots = [
    (PhotoKind.front, 'الأمام'), (PhotoKind.back, 'الخلف'), (PhotoKind.side, 'الجانب'), (PhotoKind.odometer, 'العداد'), //
  ];

  final _form = GlobalKey<FormState>();
  final _odometer = TextEditingController();
  final _damage = TextEditingController();
  final _photos = <PhotoKind, XFile>{};
  final _uploaded = <XFile, String>{};

  @override
  void dispose() {
    _odometer.dispose();
    _damage.dispose();
    super.dispose();
  }

  Future<void> _receive() async {
    if (!_form.currentState!.validate()) return showMessage(context, 'اكتب قراءة العداد', tone: Tone.danger);
    final done = await attempt(context, () async {
      final files = ref.read(filesApiProvider);
      final photos = await Future.wait([
        for (final MapEntry(key: kind, value: photo) in _photos.entries)
          Future(() async => (fileId: _uploaded[photo] ??= await files.upload(photo, FileCategory.returnPhoto), kind: kind)),
      ]);
      await ref
          .read(warehouseApiProvider)
          .receiveReturn(widget.returnId, odometerKm: DinarsInput.parse(_odometer.text)!, damage: _damage.text, photos: photos);
    });
    if (!done || !mounted) return;
    ref.read(dataVersionProvider.notifier).changed();
    showMessage(context, 'دخلت السيارة إلى المخزن');
    context.go('/warehouse');
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(warehouseReturnProvider(widget.returnId));
    final open = item.value?.status == ReturnStatus.approved;
    return Form(
      key: _form,
      child: AppPage(
        title: open ? 'استلام سيارة مرتجعة' : 'سيارة مرتجعة',
        subtitle: item.value?.number,
        bottom: [if (open) AppButton('تأكيد استلام السيارة', icon: AppIcon.checkmark, onPressed: _receive)],
        body: AsyncView(
          item,
          onRetry: () => ref.invalidate(warehouseReturnProvider(widget.returnId)),
          builder: (item) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: _content(item)),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(CarReturn item) => [
        CarRow(model: item.model, title: '${item.title} · ${item.color}', caption: item.chassisNumber),
        FactCard(facts: [
          if (item.dealerName case final dealer?) Fact('التاجر', dealer),
          Fact('سبب الإرجاع', item.reason),
          Fact('المخزن المستلم', [item.warehouseName, ?item.branchName].join(' · ')),
          if (item.odometerKm case final km?) Fact('العداد', '${dinars(km)} كم'),
          if (item.damage case final damage?) Fact('الضرر', damage),
          if (item.receivedAt case final at?) Fact('استُلمت', dayAndTime(at)),
          if (item.returnInvoiceNumber case final number?) Fact('فاتورة الإرجاع', number, ltr: true),
        ]),
        if (item.photoFileIds.isNotEmpty) ...[
          const Text('صور التاجر', style: AppText.section),
          PhotoGrid([for (final (index, id) in item.photoFileIds.indexed) (id, 'صورة ${index + 1}')], shrinkWrap: true),
        ],
        if (item.status == ReturnStatus.approved) ...[
          const Text('حالة السيارة عند الاستلام', style: AppText.section),
          Row(spacing: 8, children: [
            for (final (kind, label) in _shots)
              Expanded(child: PhotoTile(label: label, photo: _photos[kind], onTaken: (photo) => setState(() => _photos[kind] = photo))),
          ]),
          const SizedBox(height: 0),
          AppField(
              label: 'قراءة العداد (كم) *',
              controller: _odometer,
              keyboard: TextInputType.number,
              formatters: const [DinarsInput()],
              maxLength: 9,
              validator: (value) => DinarsInput.parse(value) == null ? 'اكتب قراءة العداد' : null),
          AppField(label: 'وصف الضرر', controller: _damage, hint: 'اختياري', maxLength: 1000, action: TextInputAction.done),
          const Notice('بعد التأكيد تصدر فاتورة الإرجاع', body: 'ينزل المبلغ المتفق عليه من حساب التاجر', tone: Tone.info, icon: AppIcon.infoCircle),
        ],
      ];
}
