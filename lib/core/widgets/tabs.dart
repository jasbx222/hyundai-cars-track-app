import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The switch between the parts of one page, each with an optional number.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({super.key, required this.items, required this.selected, required this.onSelected});

  final List<({T value, String label, int? count})> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(color: AppColors.inset, borderRadius: BorderRadius.all(AppRadius.card)),
        child: Row(spacing: 4, children: [
          for (final item in items)
            Expanded(
              child: Semantics(
                button: true,
                selected: item.value == selected,
                child: Material(
                  color: item.value == selected ? AppColors.card : Colors.transparent,
                  borderRadius: const BorderRadius.all(AppRadius.control),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelected(item.value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 36),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 6, children: [
                        Flexible(
                          child: Text(item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: item.value == selected ? AppText.label.on(AppColors.primary) : AppText.sm.on(AppColors.muted)),
                        ),
                        if (item.count case final count?) Text('$count', style: AppText.caption),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// The round filters above a list.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({super.key, required this.items, required this.selected, required this.onSelected});

  final List<({T value, String label})> items;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final item in items)
          Semantics(
            button: true,
            selected: item.value == selected,
            child: Material(
              color: item.value == selected ? AppColors.primary : AppColors.card,
              shape: StadiumBorder(side: BorderSide(color: item.value == selected ? AppColors.primary : AppColors.rim)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onSelected(item.value),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: item.value == selected ? 14 : 15, vertical: 7),
                  child: Text(item.label, style: AppText.caption.on(item.value == selected ? AppColors.onPrimary : AppColors.muted)),
                ),
              ),
            ),
          ),
      ]);
}

/// The floating bar at the bottom of the main pages.
class BottomTabs extends StatelessWidget {
  const BottomTabs({super.key, required this.items, required this.index, required this.onSelected});

  final List<({AppIcon icon, String label})> items;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Container(
            // 64 high with the border.
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.rim),
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [BoxShadow(color: Color(0x240A213D), offset: Offset(0, 12), blurRadius: 32, spreadRadius: -4)],
            ),
            child: Row(spacing: 4, children: [
              for (final (i, item) in items.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    child: Material(
                      color: i == index ? AppColors.primary : Colors.transparent,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onSelected(i),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: [
                            AppIconView(item.icon, size: 20, color: i == index ? AppColors.onPrimary : AppColors.highlight),
                            Flexible(
                              child: Text(item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: i == index ? AppText.label.on(AppColors.onPrimary) : AppText.caption),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}
