import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../media/camera_page.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_field.dart';
import 'app_icon.dart';
import 'app_page.dart';
import 'photo_strip.dart';

/// A field that opens a list to pick from.
class PickerField<T> extends StatefulWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.options,
    required this.labelOf,
    required this.onPicked,
    this.value,
    this.hint = 'اختر',
    this.requiredMessage,
  });

  final String label;

  /// Read when the list opens, so it is always current.
  final Future<List<T>> Function()? options;
  final String Function(T option) labelOf;
  final ValueChanged<T> onPicked;
  final T? value;
  final String hint;

  /// Set when something has to be picked.
  final String? requiredMessage;

  @override
  State<PickerField<T>> createState() => _PickerFieldState<T>();
}

class _PickerFieldState<T> extends State<PickerField<T>> {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(PickerField<T> old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _show() : null);
  }

  void _show() => _text.text = switch (widget.value) { final value? => widget.labelOf(value), null => '' };

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _Options(title: widget.label, options: widget.options!(), labelOf: widget.labelOf, selected: widget.value),
    );
    if (picked != null) widget.onPicked(picked);
  }

  @override
  Widget build(BuildContext context) => AppField(
        label: widget.requiredMessage == null ? widget.label : '${widget.label} *',
        controller: _text,
        hint: widget.hint,
        icon: AppIcon.chevronDown,
        readOnly: widget.options == null,
        onTap: widget.options == null ? null : _open,
        validator: widget.requiredMessage == null ? null : (value) => value.isEmpty ? widget.requiredMessage : null,
      );
}

class _Options<T> extends StatelessWidget {
  const _Options({required this.title, required this.options, required this.labelOf, required this.selected});

  final String title;
  final Future<List<T>> options;
  final String Function(T option) labelOf;
  final T? selected;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(children: [
                Expanded(child: Text(title, style: AppText.title)),
                HeaderButton(AppIcon.closeX, label: 'إغلاق', onPressed: () => Navigator.pop(context)),
              ]),
            ),
            Flexible(
              child: FutureBuilder(
                future: options,
                builder: (context, snapshot) {
                  if (snapshot.error case final error?) return Padding(padding: const EdgeInsets.all(24), child: Text(messageOf(error), style: AppText.sm.on(AppColors.danger)));
                  final items = snapshot.data;
                  if (items == null) return const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator());
                  if (items.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: Text('لا توجد خيارات', style: AppText.sm.on(AppColors.muted)));
                  return ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 12),
                    children: [
                      for (final item in items)
                        ListTile(
                          title: Text(labelOf(item), style: item == selected ? AppText.label : AppText.sm),
                          trailing: item == selected ? const AppIconView(AppIcon.checkmark) : null,
                          onTap: () => Navigator.pop(context, item),
                        ),
                    ],
                  );
                },
              ),
            ),
          ]),
        ),
      );
}

/// A square that opens the camera and turns green when its photo is taken.
class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    required this.label,
    required this.photo,
    required this.onTaken,
    this.hint,
    this.height = 80,
    this.icon = AppIcon.image,
    this.cardFrame = false,
    this.showPhoto = false,
    bool? done,
  }) : done = done ?? photo != null;

  final String label;
  final XFile? photo;
  final ValueChanged<XFile> onTaken;

  /// Shown over the camera picture.
  final String? hint;
  final double height;
  final AppIcon icon;
  final bool cardFrame;

  /// Shows the photo itself in the tile, not only that it was taken.
  final bool showPhoto;

  /// Also true for a photo that the server already has.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final preview = showPhoto ? photo : null;
    // The four small photos in a row have smaller corners and icons.
    final large = cardFrame || showPhoto;
    return Semantics(
      button: true,
      label: done ? '$label، تم التصوير' : 'تصوير $label',
      excludeSemantics: true,
      child: Material(
        color: preview != null ? AppColors.inset : (done ? Tone.success.fill : (cardFrame ? AppColors.bg : AppColors.card)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(large ? AppRadius.card : AppRadius.control),
          side: BorderSide(color: preview != null ? AppColors.inset : (done ? Tone.success.rim : Tone.info.rim)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final taken = await takePhoto(context, title: label, hint: hint, cardFrame: cardFrame);
            if (taken != null) onTaken(taken);
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: showPhoto && preview == null ? 8 : 4, children: [
              if (preview != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(height: height - 36, width: 148, child: TakenPhoto(preview, key: ObjectKey(preview))),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
                  AppIconView(AppIcon.checkCircle, size: 14, color: Tone.success.text),
                  Text(label, style: AppText.caption.on(AppColors.fg)),
                ]),
              ] else ...[
                AppIconView(done ? AppIcon.checkCircle : icon, size: large ? 28 : 22, color: done ? Tone.success.text : AppColors.highlight),
                Text(showPhoto ? 'صوّر $label' : label, textAlign: TextAlign.center, style: AppText.caption.on(AppColors.fg)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// The numbered instructions of the sale and the stocktaking pages.
class NumberedSteps extends StatelessWidget {
  const NumberedSteps(this.steps, {super.key});

  final List<String> steps;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: AppColors.card, border: Border.all(color: AppColors.rim), borderRadius: const BorderRadius.all(AppRadius.card)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(children: [
            for (final (index, step) in steps.indexed)
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(border: index == steps.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.rim))),
                child: Row(spacing: 12, children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.soft, shape: BoxShape.circle),
                    child: Text('${index + 1}', style: AppText.caption.on(AppColors.highlight)),
                  ),
                  Expanded(child: Text(step, style: AppText.sm)),
                ]),
              ),
          ]),
        ),
      );
}
