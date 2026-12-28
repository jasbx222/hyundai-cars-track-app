import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/form_parts.dart';
import '../../models/place.dart';
import '../../providers.dart';

final branchesProvider = FutureProvider.autoDispose.family<List<Place>, String>((ref, warehouseId) => ref.watch(placesApiProvider).branches(warehouseId));

/// The branch of a warehouse. It has to be picked, unless the warehouse has no branches.
class BranchField extends ConsumerWidget {
  const BranchField({super.key, required this.warehouseId, required this.value, required this.onPicked});

  final String? warehouseId;
  final Place? value;
  final ValueChanged<Place> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = warehouseId;
    final branches = id == null ? null : ref.watch(branchesProvider(id)).value;
    final none = branches != null && branches.isEmpty;
    return PickerField<Place>(
      label: 'الفرع',
      value: value,
      hint: id == null ? 'اختر المخزن أولاً' : (none ? 'لا توجد فروع لهذا المخزن' : 'اختر'),
      options: id == null || none ? null : () => ref.read(placesApiProvider).branches(id),
      labelOf: (place) => place.name,
      requiredMessage: branches == null || none ? null : 'اختر الفرع',
      onPicked: onPicked,
    );
  }
}
