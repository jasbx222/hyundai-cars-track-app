import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format/format.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// The text field of the design: the label sits on the border.
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.icon,
    this.onIcon,
    this.iconLabel,
    this.error,
    this.validator,
    this.readOnly = false,
    this.obscure = false,
    this.ltr = false,
    this.lines = 1,
    this.keyboard,
    this.action = TextInputAction.next,
    this.formatters = const [],
    this.autofill,
    this.maxLength,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
  });

  /// Without a label, give a [hint] that says what to write.
  final String? label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final AppIcon? icon;
  final VoidCallback? onIcon;
  final String? iconLabel;

  /// A message from the server for this field.
  final String? error;
  final String? Function(String value)? validator;
  final bool readOnly;
  final bool obscure;
  final bool ltr;
  final int lines;
  final TextInputType? keyboard;
  final TextInputAction action;
  final List<TextInputFormatter> formatters;
  final Iterable<String>? autofill;
  final int? maxLength;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  static OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(borderRadius: const BorderRadius.all(AppRadius.card), borderSide: BorderSide(color: color, width: width), gapPadding: 0);

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    // The label stands above the box, so the box starts lower.
    final label = this.label;
    final field = TextFormField(
      controller: controller,
      initialValue: initialValue,
      readOnly: readOnly || onTap != null,
      onTap: onTap,
      obscureText: obscure,
      maxLines: lines,
      minLines: lines,
      keyboardType: keyboard,
      textInputAction: lines > 1 ? TextInputAction.newline : action,
      autofillHints: autofill,
      inputFormatters: [const LatinDigits(), ...formatters, if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
      validator: validator == null ? null : (value) => validator!((value ?? '').trim()),
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      textDirection: ltr ? TextDirection.ltr : null,
      textAlign: ltr ? TextAlign.right : TextAlign.start,
      style: AppText.sm,
      decoration: InputDecoration(
        // A label on the border is drawn at three quarters of its size.
        label: label == null
            ? null
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 4 / 0.75),
                color: AppColors.card,
                child: Text(label, style: AppText.caption.copyWith(fontSize: 12 / 0.75)),
              ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hint: hint == null ? null : FieldHint(hint!),
        errorText: error,
        errorMaxLines: 3,
        errorStyle: AppText.caption.on(AppColors.danger),
        filled: true,
        fillColor: readOnly ? AppColors.inset : AppColors.card,
        isDense: true,
        contentPadding: lines > 1
            ? EdgeInsetsDirectional.fromSTEB(13 - FieldHint.caret, 13, 13, lines == 2 ? 17 : 20)
            : const EdgeInsetsDirectional.fromSTEB(13 - FieldHint.caret, 11.5, 13, 11.5),
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        suffixIcon: icon == null
            ? null
            : onIcon == null
                ? Center(widthFactor: 1, heightFactor: 1, child: AppIconView(icon))
                : IconButton(onPressed: onIcon, tooltip: iconLabel, icon: AppIconView(icon)),
        enabledBorder: _border(readOnly ? AppColors.rim : AppColors.input),
        focusedBorder: _border(readOnly ? AppColors.rim : AppColors.highlight, readOnly ? 1 : 1.5),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, 1.5),
      ),
    );
    return label == null ? field : Padding(padding: const EdgeInsets.only(top: 8), child: field);
  }
}

/// The hint of a field, at the place where the text will be.
class FieldHint extends StatelessWidget {
  const FieldHint(this.text, {super.key});

  /// A field keeps this much free for its cursor, which moves Arabic text away from the edge.
  static const caret = 3.0;

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: caret),
        child: Text(text, style: AppText.sm.on(AppColors.faint), maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

/// Turns ٠-٩ into 0-9 while typing.
class LatinDigits extends TextInputFormatter {
  const LatinDigits();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) => newValue.copyWith(text: latinDigits(newValue.text));
}

/// Groups an amount while typing: 31000000 → 31,000,000.
class DinarsInput extends TextInputFormatter {
  const DinarsInput();

  static int? parse(String text) => int.tryParse(text.replaceAll(RegExp('[^0-9]'), ''));

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = latinDigits(newValue.text).replaceAll(RegExp('[^0-9]'), '');
    if (digits.length > 12) return oldValue;
    final text = digits.isEmpty ? '' : dinars(int.parse(digits));
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
