import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/media/scan_page.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/step_bar.dart';
import '../../../models/car.dart';
import '../../../providers.dart';
import 'release_draft.dart';

class PickCarsStep extends ConsumerStatefulWidget {
  const PickCarsStep(this.draft, {super.key, required this.onNext});

  final ReleaseDraft draft;
  final VoidCallback onNext;

  @override
  ConsumerState<PickCarsStep> createState() => _PickCarsStepState();
}

class _PickCarsStepState extends ConsumerState<PickCarsStep> {
  String _search = '';

  /// A scanned car is picked at once.
  Future<void> _scan() async {
    final chassis = await scanChassis(context);
    if (chassis == null || !mounted) return;
    final draft = widget.draft;
    await attempt(context, () async {
      final car = (await ref.read(warehouseApiProvider).stock(search: chassis)).items.where((car) => car.chassisNumber == chassis).firstOrNull;
      if (!mounted) return;
      if (car == null) return showMessage(context, 'السيارة $chassis ليست في مخزنك', tone: Tone.danger);
      if (!draft.has(car.id)) draft.toggle(car);
      showMessage(context, 'اختيرت ${car.title} · ${car.color}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final count = draft.cars.length;
    return AppPage(
      title: 'إخراج سيارة',
      subtitle: 'الخطوة 2 من 3 · السيارات',
      bottom: [
        AppButton(count == 0 ? 'التالي' : 'التالي (${carCount(count)})', onPressed: count == 0 ? null : () async => widget.onNext()),
      ],
      body: PagedList<Car>(
        key: ValueKey(_search),
        load: (page) => ref.read(warehouseApiProvider).stock(search: _search, page: page),
        header: [
          const StepBar(step: 2),
          SearchField(initial: _search, onSearch: (text) => setState(() => _search = text)),
        ],
        below: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AppButton('امسح الشاصي بالكاميرا', kind: ButtonKind.ghost, icon: AppIcon.scan, height: 40, onPressed: _scan),
        ),
        itemBuilder: (car) => CarRow(
          model: car.model,
          title: '${car.title} · ${car.color}',
          caption: shortChassis(car.chassisNumber),
          selected: draft.has(car.id),
          severalAllowed: true,
          onTap: () => draft.toggle(car),
        ),
        empty: CenteredMessage(
            icon: AppIcon.warehouse,
            title: _search.isEmpty ? 'لا توجد سيارات في المخزن' : 'لا توجد نتيجة',
            body: _search.isEmpty ? null : 'السيارة ليست في مخزنك، أو خرجت منه'),
      ),
    );
  }
}
