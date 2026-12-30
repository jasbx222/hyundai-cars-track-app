import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The white card. Its border takes one pixel on each side, as in the design.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(12), this.onTap, this.rim = AppColors.rim, this.fill = AppColors.card});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color rim;
  final Color fill;

  @override
  Widget build(BuildContext context) => Material(
        color: fill,
        shape: RoundedRectangleBorder(borderRadius: const BorderRadius.all(AppRadius.card), side: BorderSide(color: rim)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding.add(const EdgeInsets.all(1)), child: child)),
      );
}

/// The small status pill.
class AppBadge extends StatelessWidget {
  const AppBadge(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(color: tone.fill, border: Border.all(color: tone.rim), borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: AppText.caption.on(tone.text)),
      );
}

/// A tinted note with a title and an explanation.
class Notice extends StatelessWidget {
  const Notice(this.title, {super.key, this.body, this.tone = Tone.warn, this.icon = AppIcon.danger});

  final String title;
  final String? body;
  final Tone tone;
  final AppIcon icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: tone.fill, border: Border.all(color: tone.rim), borderRadius: const BorderRadius.all(AppRadius.card)),
        child: Row(spacing: 12, children: [
          AppIconView(icon, size: 22, color: tone.text),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.label),
              if (body case final body?) Text(body, style: AppText.sm.on(AppColors.muted)),
            ]),
          ),
        ]),
      );
}

/// Two things at the ends of a row. On a small phone, or with large letters, the second goes to its own line instead of
/// squeezing the first.
class Ends extends StatelessWidget {
  const Ends(this.first, this.second, {super.key, this.spacing = 12});

  final Widget first;
  final Widget second;
  final double spacing;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: spacing,
          runSpacing: 4,
          children: [first, second],
        ),
      );
}

/// A label with its value at the other end of the row. Put them in a [FactCard].
class Fact extends StatelessWidget {
  const Fact(this.label, this.value, {super.key, this.color, this.ltr = false});

  final String label;
  final String value;
  final Color? color;

  /// For chassis numbers and phone numbers, which read left to right.
  final bool ltr;

  /// Amounts, numbers and dates. They have to stay in one piece, while a longer text may take several lines beside its label.
  static const _short = 24;

  @override
  Widget build(BuildContext context) {
    final label = Text(this.label, style: AppText.sm.on(AppColors.muted));
    final value = Text(this.value, textAlign: TextAlign.left, textDirection: ltr ? TextDirection.ltr : null, style: AppText.label.on(color ?? AppColors.fg));
    return MergeSemantics(
      child: this.value.length <= _short
          ? Ends(label, value)
          : Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [label, Expanded(child: value)]),
    );
  }
}

/// Facts with a line between them.
class FactCard extends StatelessWidget {
  const FactCard({super.key, this.title, required this.facts, this.compact = false});

  final String? title;
  final List<Fact> facts;

  /// Rows of 32 instead of 40.
  final bool compact;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: title == null ? 4 : 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: [
          if (title case final title?) Text(title, style: AppText.section),
          FactRows(facts, compact: compact),
        ]),
      );
}

class FactRows extends StatelessWidget {
  const FactRows(this.facts, {super.key, this.compact = false});

  final List<Fact> facts;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (index, fact) in facts.indexed)
          Container(
            constraints: BoxConstraints(minHeight: compact ? 32 : 40),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(vertical: compact ? 5 : 9),
            decoration: BoxDecoration(border: index == facts.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
            child: fact,
          ),
      ]);
}

/// One choice out of a few, with a round mark.
class OptionCard extends StatelessWidget {
  const OptionCard({super.key, required this.title, this.hint, required this.selected, required this.onTap});

  final String title;
  final String? hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: AppCard(
          onTap: onTap,
          fill: selected ? AppColors.soft : AppColors.card,
          rim: selected ? AppColors.primary : AppColors.input,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(spacing: 12, children: [
            RadioMark(selected: selected),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.label),
                if (hint case final hint?) Text(hint, style: AppText.caption),
              ]),
            ),
          ]),
        ),
      );
}

class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.primary : AppColors.input, width: selected ? 6 : 1),
        ),
      );
}
