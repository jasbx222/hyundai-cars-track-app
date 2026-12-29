import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/warehouse.dart';
import 'release_draft.dart';

/// The driver and the truck on one line. It opens a sheet, because they are two separate values.
class DriverField extends StatefulWidget {
  const DriverField(this.draft, {super.key});

  final ReleaseDraft draft;

  @override
  State<DriverField> createState() => _DriverFieldState();
}

class _DriverFieldState extends State<DriverField> {
  final _text = TextEditingController();
  late final _source = Listenable.merge([widget.draft.driverName, widget.draft.truckPlate]);

  @override
  void initState() {
    super.initState();
    _source.addListener(_show);
    _show();
  }

  @override
  void dispose() {
    _source.removeListener(_show);
    _text.dispose();
    super.dispose();
  }

  void _show() => _text.text = [widget.draft.driverName.text.trim(), widget.draft.truckPlate.text.trim()].where((part) => part.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) => AppField(
        label: 'السائق / رقم الشاحنة *',
        controller: _text,
        hint: 'اسم السائق ورقم الشاحنة',
        onTap: () => showModalBottomSheet<void>(
            context: context, useRootNavigator: true, isScrollControlled: true, builder: (_) => _DriverSheet(widget.draft)),
        validator: (_) => widget.draft.driverName.text.trim().isEmpty ? 'اكتب اسم السائق' : null,
      );
}

class _DriverSheet extends StatefulWidget {
  const _DriverSheet(this.draft);

  final ReleaseDraft draft;

  @override
  State<_DriverSheet> createState() => _DriverSheetState();
}

class _DriverSheetState extends State<_DriverSheet> {
  final _form = GlobalKey<FormState>();

  void _useTruck(Truck truck) {
    widget.draft.useTruck(truck);
    // The keeper writes the name when the truck has none.
    if (truck.driverName != null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final trucks = draft.carrier?.trucks ?? const <Truck>[];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              const Text('السائق والشاحنة', style: AppText.title, textAlign: TextAlign.center),
              for (final truck in trucks)
                OptionCard(
                  title: truck.driverName ?? 'شاحنة ${truck.plateNumber}',
                  hint: truck.driverName == null ? null : truck.plateNumber,
                  selected: draft.truckPlate.text == truck.plateNumber,
                  onTap: () => setState(() => _useTruck(truck)),
                ),
              AppField(
                  label: 'اسم السائق *',
                  controller: draft.driverName,
                  maxLength: 200,
                  validator: (value) => value.isEmpty ? 'اكتب اسم السائق' : null),
              AppField(label: 'رقم الشاحنة', controller: draft.truckPlate, hint: 'اختياري', maxLength: 30, action: TextInputAction.done),
              AppButton('تم', onPressed: () async => _form.currentState!.validate() ? Navigator.pop(context) : null),
            ]),
          ),
        ),
      ),
    );
  }
}
