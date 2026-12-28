import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/enums.dart';
import '../../places/branch_field.dart';
import '../warehouse_providers.dart';
import 'release_draft.dart';

/// The state of one car before it leaves.
class PhotosStep extends ConsumerStatefulWidget {
  const PhotosStep(this.draft, {super.key, required this.index, required this.onNext});

  final ReleaseDraft draft;
  final int index;
  final Future<void> Function() onNext;

  @override
  ConsumerState<PhotosStep> createState() => _PhotosStepState();
}

class _PhotosStepState extends ConsumerState<PhotosStep> {
  static const _names = {
    PhotoKind.front: 'الأمام',
    PhotoKind.back: 'الخلف',
    PhotoKind.side: 'الجانب',
    PhotoKind.interior: 'الداخلية',
  };

  final _form = GlobalKey<FormState>();

  Future<void> _next() async {
    if (_form.currentState!.validate()) return widget.onNext();
    showMessage(context, 'أكمل البيانات المؤشرة بالأحمر', tone: Tone.danger);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final item = draft.cars[widget.index];
    final me = ref.watch(keeperProvider);
    final count = draft.cars.length;
    final last = widget.index == count - 1;
    Widget tile(PhotoKind kind) => Expanded(
          child: PhotoTile(
            label: _names[kind]!,
            photo: item.photos[kind],
            height: 122,
            showPhoto: true,
            onTaken: (photo) {
              item.photos[kind] = photo;
              draft.changed();
            },
          ),
        );
    return Form(
      key: _form,
      child: AppPage(
        title: count == 1 ? 'صور السيارة' : 'صور السيارة ${widget.index + 1} من $count',
        subtitle: '${item.car.title} · …${tail(item.car.chassisNumber)}',
        bottom: [
          AppButton(last ? (count == 1 ? 'إخراج السيارة' : 'إخراج السيارات') : 'التالي — السيارة ${widget.index + 2}',
              icon: last ? AppIcon.checkmark : AppIcon.image, onPressed: _next),
        ],
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            const Notice('الصور مربوطة بالسيارة',
                body: 'تنحفظ مع المخزن والفرع والتاجر وتظهر للتاجر عند الاستلام', tone: Tone.info, icon: AppIcon.infoCircle),
            Row(spacing: 8, children: [tile(PhotoKind.front), tile(PhotoKind.back)]),
            Row(spacing: 8, children: [tile(PhotoKind.side), tile(PhotoKind.interior)]),
            const SizedBox(height: 0),
            AppField(label: 'المخزن', initialValue: me?.warehouseName, readOnly: true),
            BranchField(warehouseId: me?.warehouseId, value: draft.branch, onPicked: (branch) => draft.branch = branch),
            AppField(label: 'التاجر', initialValue: '${draft.dealer!.name} · ${draft.dealer!.number}', readOnly: true),
            AppField(
                label: 'العداد (كم)',
                controller: item.odometer,
                hint: 'اختياري',
                keyboard: TextInputType.number,
                formatters: const [DinarsInput()],
                maxLength: 9,
                action: TextInputAction.done),
          ]),
        ),
      ),
    );
  }
}
