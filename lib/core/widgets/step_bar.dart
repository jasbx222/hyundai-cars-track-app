import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// How far the person is in a form of several steps.
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step, this.steps = 3});

  /// Counted from 1.
  final int step;
  final int steps;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'الخطوة $step من $steps',
        child: Row(spacing: 4, children: [
          for (var i = 1; i <= steps; i++)
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(color: i <= step ? AppColors.primary : AppColors.rim, borderRadius: BorderRadius.circular(2)),
              ),
            ),
        ]),
      );
}
