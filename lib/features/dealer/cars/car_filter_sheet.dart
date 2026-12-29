import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/tabs.dart';
import '../dealer_api.dart';
import '../dealer_providers.dart';

/// Lets the dealer narrow the list to a model and a colour. Null when the sheet was closed without a choice.
Future<CarFilter?> showCarFilter(BuildContext context, CarFilter current) =>
    showModalBottomSheet<CarFilter>(context: context, useRootNavigator: true, isScrollControlled: true, builder: (_) => _CarFilterSheet(current));

class _CarFilterSheet extends ConsumerStatefulWidget {
  const _CarFilterSheet(this.current);

  final CarFilter current;

  @override
  ConsumerState<_CarFilterSheet> createState() => _CarFilterSheetState();
}

class _CarFilterSheetState extends ConsumerState<_CarFilterSheet> {
  late String? _model = widget.current.model;
  late String? _color = widget.current.color;

  @override
  Widget build(BuildContext context) => SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          const Text('تصفية السيارات', style: AppText.title, textAlign: TextAlign.center),
          Flexible(
            child: AsyncView(
              ref.watch(carOptionsProvider),
              onRetry: () => ref.invalidate(carOptionsProvider),
              builder: (options) => SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                  const Text('نوع السيارة', style: AppText.label),
                  _chips(options.models, _model, (value) => _model = value),
                  const Text('اللون', style: AppText.label),
                  _chips(options.colors, _color, (value) => _color = value),
                ]),
              ),
            ),
          ),
          AppButton('عرض السيارات', onPressed: () async => Navigator.pop(context, CarFilter(model: _model, color: _color))),
          AppButton('إلغاء التصفية', kind: ButtonKind.secondary, onPressed: () async => Navigator.pop(context, const CarFilter())),
        ]),
      );

  Widget _chips(List<String> names, String? selected, void Function(String?) pick) => FilterChips<String?>(
        items: [(value: null, label: 'الكل'), for (final name in names) (value: name, label: name)],
        selected: selected,
        onSelected: (value) => setState(() => pick(value)),
      );
}
