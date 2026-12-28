import 'package:material_ui/material_ui.dart' hide StepState;

import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'surfaces.dart';

enum StepState { done, current, next }

/// The steps of a request from top to bottom, with a line between their marks.
class Timeline extends StatelessWidget {
  const Timeline(this.steps, {super.key});

  final List<({String title, String caption, StepState state})> steps;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(children: [
          for (final (index, step) in steps.indexed)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                Column(spacing: 4, children: [
                  _Mark(step.state),
                  if (index < steps.length - 1) const Expanded(child: SizedBox(width: 2, child: ColoredBox(color: AppColors.rim))),
                ]),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
                      Text(step.title, style: AppText.label.on(step.state == StepState.next ? AppColors.muted : AppColors.fg)),
                      Text(step.caption, style: AppText.caption),
                    ]),
                  ),
                ),
              ]),
            ),
        ]),
      );
}

class _Mark extends StatelessWidget {
  const _Mark(this.state);

  final StepState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) { StepState.done => AppColors.success, StepState.current => Tone.warn.text, StepState.next => null };
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color ?? AppColors.card, shape: BoxShape.circle, border: color == null ? Border.all(color: AppColors.input) : null),
      child: color == null
          ? null
          : AppIconView(state == StepState.done ? AppIcon.checkmark : AppIcon.timeCircle, size: 14, color: AppColors.onPrimary),
    );
  }
}
