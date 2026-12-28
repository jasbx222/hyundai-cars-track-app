import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The round mark of a dealer or a person.
class NameMark extends StatelessWidget {
  const NameMark(this.name, {super.key, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.soft,
        child: Text(initialOf(name), style: (radius > 24 ? AppText.section : AppText.label).on(AppColors.highlight)),
      );
}

/// The first letter of a name, without the word that every showroom starts with.
String initialOf(String name) {
  final words = name.split(' ').where((word) => word.isNotEmpty && word != 'معرض').toList();
  final word = (words.isEmpty ? name : words.first).replaceFirst(RegExp('^ال(?=.)'), '');
  return word.isEmpty ? '؟' : word.characters.first;
}

class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.title, required this.caption, required this.onTap, this.last = false});

  final AppIcon icon;
  final String title;
  final String caption;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
            child: Row(spacing: 12, children: [
              IconTile(icon, size: 36, iconSize: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: AppText.label),
                  Text(caption, style: AppText.caption),
                ]),
              ),
              const AppIconView(AppIcon.chevronLeft, size: 16, color: AppColors.muted),
            ]),
          ),
        ),
      );
}
